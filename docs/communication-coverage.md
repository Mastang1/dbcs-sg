# 双板通信库对照表

历史对照基于 2026-12-18 的草稿 v0.11 和 8 个固定源码快照。文中待确认项反映当时进度，最新决定见 [首版需求规格](superpowers/specs/2026-12-17-dual-board-requirements.md)。

## 结论

**要同时演示主板发命令、加速卡应答和连续回传结果，Gazebo Transport 13 最接近。** 同一套库有同步和异步服务、主题发布和订阅，便于对照两端的正常交互。但若“基本覆盖”要求回执丢失、重启和积压恢复也按草稿工作，**这 8 个仓库中没有一套有充分证据可以直接达标**。最容易低估的工作集中在两处。

1. **命令执行结果必须可核对。** 主板没收到启动应答时，加速卡可能已经启动。即使通信层能重试，仍要保证同一请求只产生一次业务动作、可查原结果、重启后不自动重放旧命令。
2. **推理结果的处理取决于所在位置和时机。** 加速卡提交队列满、传输中丢失、恢复时仍未发出是三种事件。接收端取最新一条只能影响已收到的内容。

若只关注某个问题，有限重试看 MAVSDK，视觉设备的队列看 DepthAI，可靠与尽力交付的区别看 Micro XRCE-DDS。ZeroMQ 两版可核对底层能力，imageZMQ 可观察慢消费者。以下比较坚持 U-SCOPE-01 的边界，首版交付通信库和两个独立 Demo，真实推理、ROS 节点与下游分发均由外部负责。外部初稿提出的版本和语言未作为硬性筛选条件。

## 一、各库能覆盖什么

“缺口”表示在所查版本的接口、路径或测试中未找到完整保证。允许用户另写业务逻辑的接口只算部分支持。额外能力指当前范围未要求的功能，不表示必须启用它们。R04 与 R05 配套考察，R06 与 R08 属于同一家族的版本对照。

| 固定快照 | 最贴近的现有行为 | 与双板需求的关键差距 | 首版范围外或专用能力 |
| --- | --- | --- | --- |
| R02 Gazebo Transport 13 | 服务请求、异步回调、主题数据回传和统计 | 未见无应答有限重试、动作去重、按原请求追查、重启逐条通知或完整队列策略 | 自动发现、主题统计、日志录放 |
| R07 MAVSDK 2.12.12 | 待应答命令有限重试、进度反馈、超时回调、在线状态 | 同命令编号的在途请求会相互等待，未见通用业务去重与原结果查询，缺推理队列策略 | 飞控任务、航点和遥测插件 |
| R03 DepthAI Core 2.30.0 | 设备产生推理结果，主机接收，正容量非阻塞队列支持满时移除最旧项 | 示例的队列方向与加速卡提交入口有别，缺完整三种队满策略、四种恢复策略及通用命令保障 | OAK 硬件、XLink、摄像头和神经网络流水线 |
| R04 Micro XRCE-DDS Client 2.4.3 | 请求与应答、可靠流、尽力流，可靠流识别窗口内重复报文 | 报文重传不保证动作去重。尽力流受单条大小限制，未见自提交时刻起的积压过滤 | DDS 实体和会话管理、多个传输适配 |
| R05 Micro XRCE-DDS Agent 2.4.3 | 代理管理客户端会话和输出队列，可观察会话重建 | 代理不会自动承担主板业务职责，缺少逐条判定和查询旧命令结果的功能 | 代理进程、DDS 对象映射及转发 |
| R06 libzmq 4.3.5 | 非阻塞发送、请求关联、发布订阅、心跳、重连 | 入队成功不能确认执行，队列水位与合并选项不提供所需策略组合 | 多种套接字模式、代理及安全选项 |
| R08 zeromq4-x 4.0.10 | 已有请求关联、非阻塞发送、消息合并和连接监测 | 与 R06 有相同业务缺口，且此版本头文件未列出后者的 ZMTP 心跳间隔选项 | 旧版本兼容性对照、多种消息模式 |
| R01 imageZMQ | 视觉数据发送与汇聚、按应答节奏发送或单向发布 | 默认发送等待回复。发布模式也未给出加速卡队列策略、命令追查或重启保障 | Python 图像数组、JPEG、OpenCV 处理 |

## 二、按需求逐条核对

| 草稿项 | 最接近的证据 | 双板场景仍需达到的结果 |
| --- | --- | --- |
| U-CTRL-01 自动有限重传 | **MAVSDK 已有对应行为**，无应答会消耗重试次数 | 主板丢首包后能恢复。具体次数和时限仍待确认，不能照搬上游常量 |
| U-CTRL-02 动作只执行一次 | XRCE 可靠流能拒收某些重复序号，ZeroMQ 能排除不匹配的应答 | 首次已执行、应答丢失，重试到达时动作累计仍为一次。重新提交的业务请求可能使用新的报文序号 |
| U-CTRL-03 查原结果 | Gazebo 可匹配本次响应，MAVSDK 可报告进度 | 启动之后又停止，仍能查出之前那次启动的结果，查询不改变设备状态 |
| U-CTRL-04 无法核实 | Gazebo 可区分等待超时与收到失败回复，MAVSDK 有 Timeout | 无法核实时向业务层报告“结果未知”，不能推断加速卡没有执行 |
| U-CTRL-05 已确认重启 | XRCE 代理可重置会话，ZeroMQ 可感知连接变化 | 普通断线与重启分开。确认重启后停止全部旧未决命令的自动重放，逐条报告无法核实的请求 |
| U-CTRL-06 回调和主动查询 | Gazebo 有服务回调，MAVSDK 有连接状态和订阅接口 | 业务层能通过两种途径核对重启影响、当前状态与原请求结果。恢复上线不能改变旧结果 |
| U-DP-01 非阻塞提交 | DepthAI 有非阻塞队列，ZeroMQ 有非阻塞发送 | 暂停消费后加速卡无需等待空位或对端恢复。具体返回时限待定 |
| U-DP-02 三种队满策略 | DepthAI 在指定队列中支持 A，XRCE 代理的容量测试展示类似 C 的拒收 | 同一提交入口支持 A 丢最旧、B 仅在满时清旧留新、C 拒绝新到。未看到三者齐备 |
| U-DP-03 丢包不补发 | XRCE 尽力流不保存重传历史，ZeroMQ 发布者可对慢订阅者丢消息 | Q-005b 已选 A。通信库不主动补发已发送的推理结果，允许底层传输自行重传 |
| U-DP-04 四种恢复策略 | XRCE 流重置可清空队列，imageZMQ 有接收端取新示例 | 恢复时仅对加速卡仍排队且从未发送的结果执行清空、只留最新、按序全部发或筛掉过期项 |
| U-DP-05 年龄起点 | DepthAI 有设备时间和序号，Gazebo 可记录发布时间 | **Q-005a 已选 C**，恢复策略 D 按应用提交给通信库的时刻 T3 起算，断线不重置。有效期数值待定 |
| U-DEMO-01/02 正常业务 | Gazebo 的请求方、响应方和发布订阅例子覆盖普通交互 | 还需能观察启动、停止、设参、查状态与模拟结果之间的关系 |
| U-DEMO-03 负载与并发 | Gazebo 支持异步请求。MAVSDK 同命令编号等待，XRCE 尽力流有长度限制 | 需观察并发任务和耗时操作的应答归属，以及动态频率、可变长度下的真实输出 |
| U-DEMO-04 故障 | 各上游分别有超时、流容量、错误应答或重连测试 | 未见完整双端演示同时核对丢应答、重连、拥塞、重启、执行超时与实际动作次数 |

## 三、源码与上游测试证据

以下链接锁定到 `refs/sources.json` 的提交。采用记录用于说明项目用途，不能推导同一版本、同一硬件的验收结果。

### R02 · Gazebo Transport 13

- [服务文档](https://gazebosim.org/api/transport/13/services.html)、[异步请求](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/example/requester_async.cc#L38-L49)和[发布例子](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/example/publisher.cc)给出了两类交互。[同步等待](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/include/gz/transport/detail/Node.hh#L676-L700)可区分等待超时和收到否定结果。[响应处理](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/src/NodeShared.cc#L924-L938)按主题、节点和请求标识找到处理器，移除后通知调用方。这个流程只展示当前请求的匹配。
- [待发请求遍历](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/src/NodeShared.cc#L1012-L1024)会跳过已经请求的条目。不能据此承诺丢失应答后自动有限重试。[收发水位设置](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/src/NodeShared.cc#L1362-L1378)只控制缓冲限制。[发布路径](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/src/NodeShared.cc#L391-L423)分多帧发送，启用统计时记录发布时刻。该时间可能晚于应用提交 T3。
- [统计集成测试](https://github.com/gazebosim/gz-transport/blob/f02b91794e33de3e6141c663fd1555f7a595b757/test/integration/statistics.cc#L47-L59)包含单进程用例。[ros_gz_bridge](https://github.com/gazebosim/ros_gz/blob/ros2/ros_gz_bridge/README.md) 是跨系统消息交换的采用实例。两者均未证明本项目的重启恢复语义。

### R07 · MAVSDK 2.12.12

- [命令识别与重试预算](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/mavlink_command_sender.h#L96-L147)使用目标系统、组件、命令及部分参数。[进行中应答](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/mavlink_command_sender.cpp#L240-L258)和[超时分支](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/mavlink_command_sender.cpp#L293-L352)显示了延长等待、有限重发和耗尽后返回 Timeout 的区别。另见 [MAVLink 命令协议](https://mavlink.io/en/services/command.html)。
- [同编号命令等待](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/mavlink_command_sender.cpp#L374-L396)可能影响两个任务并发设参。[接收分派](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/mavlink_command_receiver.cpp#L104-L128)按命令编号调用处理器。即使排队能避免同时发出两条同类型指令，也无法证明重发不会让处理器再执行一次。
- [状态订阅](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/system_impl.cpp#L143-L150)与[在线查询](https://github.com/mavlink/MAVSDK/blob/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3/src/mavsdk/core/system_impl.cpp#L80-L85)可参考 U-CTRL-06 中链路状态部分。[PX4 集成测试](https://docs.px4.io/main/en/test_and_ci/integration_testing_mavsdk)提供真实端到端使用记录，原推理启动请求是否成功仍需独立核对。

### R03 · DepthAI Core 2.30.0

- [队列 push](https://github.com/luxonis/depthai-core/blob/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699/include/depthai/utility/LockingQueue.hpp#L106-L130)在容量固定且大于零、非阻塞模式下，移除旧元素直至腾出空间再加入新元素。这个行为对应 A。[MobileNet 示例](https://github.com/luxonis/depthai-core/blob/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699/examples/MobileNet/rgb_mobilenet.cpp#L71-L73)配置的是主机接收推理结果的队列。
- 设备侧也有[非阻塞 XLinkOut 输入示例](https://github.com/luxonis/depthai-core/blob/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699/examples/ColorCamera/rgb_video.cpp#L10-L30)，容量为 1。**容量为 1 时 A 和 B 的输出相同**，无法证明容量大于 1 时能在两者之间切换。[带超时的主机输入](https://github.com/luxonis/depthai-core/blob/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699/src/device/DataQueue.cpp#L345-L354)也不能证明加速卡端的 C。
- [时间和序号字段](https://github.com/luxonis/depthai-core/blob/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699/include/depthai/pipeline/datatype/Buffer.hpp#L40-L53)可帮助分辨数据来源。[DFKI OAK 驱动](https://github.com/DFKI-NI/oak_driver)采用同系列库，所列版本为 2.17.4。这些时间戳字段本身不能证明按 T3 清理过期结果。

### R04/R05 · Micro XRCE-DDS 2.4.3

- Client 的[请求方](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/examples/RequestAdder/main.c)、[应答方](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/examples/ReplyAdder/main.c)与[尽力发布](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/examples/PublishHelloWorldBestEffort/main.c#L61-L68)展示两类交互。[PX4 的双端分工](https://docs.px4.io/main/en/middleware/uxrce_dds)包含设备侧 Client 和伴随计算机侧 Agent。Agent 负责代理，主板发出业务命令、解释执行结果的职责仍然存在。
- Client 在[可靠流处理缺失报文](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/src/c/core/session/session.c#L1051-L1061)时会重新发送，[已接收序号测试](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/test/unitary/session/streams/InputReliableStream.cpp#L130-L140)验证传输窗口内的重复处理。若应用重新发起同一逻辑命令，测试并未保证原动作不重复。
- [尽力流写入和发送](https://github.com/eProsima/Micro-XRCE-DDS-Client/blob/d44dc3fa0c488376e34d26ed92853f1c66dcb670/src/c/core/session/stream/output_best_effort_stream.c#L34-L71)检查剩余空间。[官方流说明](https://micro-xrce-dds.docs.eprosima.com/en/stable/client.html)指出尽力流无历史，单条消息须能放入传输层 MTU，底层仍可自行提供可靠性。U-DEMO-03 要求可变数据长度，需明确最大序列化结果能否放入，不能只看平均长度。
- Agent 的[会话替换或重置](https://github.com/eProsima/Micro-XRCE-DDS-Agent/blob/73622810d984349b80bbac0ef55fc0b694d62222/src/cpp/Root.cpp#L121-L131)、[尽力输出流](https://github.com/eProsima/Micro-XRCE-DDS-Agent/blob/73622810d984349b80bbac0ef55fc0b694d62222/include/uxr/agent/client/session/stream/OutputStream.hpp#L151-L198)和[流容量测试](https://github.com/eProsima/Micro-XRCE-DDS-Agent/blob/73622810d984349b80bbac0ef55fc0b694d62222/test/unittest/client/session/stream/OutputStreamTest.cpp#L110-L118)分别说明会话重建、重置清队列及满时拒绝。代理侧流容量测试没有覆盖加速卡应用入口的三种配置。

### R06/R08 · ZeroMQ 4.3.5 与 4.0.10

- 4.3.5 的[发送语义](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/doc/zmq_send.txt#L17-L36)区分非阻塞返回、成功排队和实际发送。[PUB 水位行为](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/doc/zmq_socket.txt#L223-L233)可能让特定慢订阅者错过后续数据，[发布水位测试](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/tests/test_hwm_pubsub.cpp)覆盖不同传输。该行为无法证明加速卡应用队列具体保留了哪几条。
- [4.3.5 合并选项](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/doc/zmq_setsockopt.txt#L138-L146)、[4.0.10 合并选项](https://github.com/zeromq/zeromq4-x/blob/267699b1ce7791bb360a794b9230b21676129612/doc/zmq_setsockopt.txt#L698-L706)和[旧版测试](https://github.com/zeromq/zeromq4-x/blob/267699b1ce7791bb360a794b9230b21676129612/tests/test_conflate.cpp#L31-L60)展示持续保留最后一条的语义。合并会忽略高水位，不支持多帧消息。直接套在 Gazebo 或 imageZMQ 所示的多帧数据上，无法保证保留一个完整数据单元。
- [新版请求关联测试](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/tests/test_req_correlate.cpp#L58-L74)与[旧版请求关联测试](https://github.com/zeromq/zeromq4-x/blob/267699b1ce7791bb360a794b9230b21676129612/tests/test_req_correlate.cpp#L86-L143)检查应答匹配，无法约束加速卡实际执行次数。对照[新版心跳选项](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/include/zmq.h#L336-L338)与[旧版选项和连接事件](https://github.com/zeromq/zeromq4-x/blob/267699b1ce7791bb360a794b9230b21676129612/include/zmq.h#L287-L335)。[心跳 TTL](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/doc/zmq_setsockopt.txt#L409-L419)用于链路存活判定，不能当作推理结果有效期。[重连测试](https://github.com/zeromq/libzmq/blob/622fc6dde99ee172ebaa9c8628d85a7a1995a21d/tests/test_reconnect_ivl.cpp)也没有承诺对端重启后的旧指令处置。

### R01 · imageZMQ

- [请求应答与发布路径](https://github.com/jeffbass/imagezmq/blob/093b68cf23dd5603d1e01c0ca1f73aedad65bb46/imagezmq/imagezmq.py#L112-L135)中前者发送后等回复，后者不等逐条应答。[图像与 JPEG 发送](https://github.com/jeffbass/imagezmq/blob/093b68cf23dd5603d1e01c0ca1f73aedad65bb46/imagezmq/imagezmq.py#L365-L389)把元数据与负载分帧发送。取消逐条等应答仍不能证明有指定的非阻塞提交队列。
- [慢接收端示例](https://github.com/jeffbass/imagezmq/blob/093b68cf23dd5603d1e01c0ca1f73aedad65bb46/docs/fast-pub-sub.rst#L5-L21)与[用户问题 #27](https://github.com/jeffbass/imagezmq/issues/27)适合讨论数据陈旧。[Yin Yang Ranch](https://github.com/jeffbass/yin-yang-ranch)有分布式视觉实例。接收端即使永远只取最新，也无法减少已经在链路上发送的旧结果。

## 四、五个能区分能力的场景

下表为草稿行为的核对示例，未在目标板上执行。编号、容量和时长均为举例。

| 条件 | 关键观察 |
| --- | --- |
| 加速卡执行启动，丢掉应答，同一请求再次到达。随后收到另一条合法停止指令 | 启动动作计数仍为 1。查询原启动能取回当时结果，查询当前状态则显示已停止 |
| 两条未决命令同时遇到断线，分别观察普通恢复与已确认重启 | 仅凭断线不能判为重启。确认重启后两条旧命令都停止自动重发，无法核实的逐条报告未知，回调和查询可对应原请求 |
| 暂停消费，正容量 5，先提交 1～5，再提交 6 | **提交 6 前**三个策略均保留 1～5。提交 6 后 A 留 2～6，B 只留 6，C 留 1～5。持续只留最新会在提交 6 之前就不符合 |
| 3 已发出后丢失，4～8 仍未发出，恢复时只有 7、8 未过期 | 恢复 A 不发积压，B 发 8，C 顺序发 4～8，D 发 7、8。四种情形均不补发 3 |
| 采集到 T3 花 35 ms，T3 到恢复判断又过 100 ms，测试有效期取 120 ms | 按 Q-005a C 年龄为 100 ms，应保留。不能算作 135 ms，也不能在恢复时重置为 0 |

**已明确的边界**　Q-005b 允许底层自行重传，例如 [RFC 9293 中的 TCP 重传](https://www.rfc-editor.org/rfc/rfc9293.html#section-3.8.1)。验收时核对通信库对同一推理结果是否主动补发。该答复没有指定传输协议。

**v0.11 当时的未决项**　命令超时和重试预算、去重有效范围、提交返回时限、最大数据长度、有效期阈值与恰好到期时的处理。

**证据边界**　此表来自固定版本源码、测试文本、上游文档与公开集成记录。未编译或运行这些项目，未测量双板吞吐、时延、CPU、内存或故障恢复。未找到保证的条目保留为待验证，不据此断言库无法扩展。
