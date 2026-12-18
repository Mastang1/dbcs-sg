# 双板通信需求参考指南

本页配合 [首版需求规格](superpowers/specs/2026-12-17-dual-board-requirements.md) 使用。源码及固定提交见 [参考库清单](../refs/README.md)。用户答复与获批文档决定产品范围。下列观察用于澄清歧义、补充反例和候选验收场景，不改变已批准的需求。

需求工作遵循 [工作区规则](../AGENTS.md)，先查 [参考库机制与候选需求](../refs/requirements-mechanisms.md)。各库对控制命令、推理结果回传和双端 Demo 的覆盖情况，见 [双板通信库对照表](communication-coverage.md)。

## 按访谈主题查阅

| 讨论项 | 优先阅读 | 可以核对的行为 | 不能直接推定的结论 |
| --- | --- | --- | --- |
| Q-005a、U-DP-04/05 数据有效期 | R03 [Buffer 时间与序号](../refs/src/depthai-core/include/depthai/pipeline/datatype/Buffer.hpp)、[图像时间](../refs/src/depthai-core/include/depthai/pipeline/datatype/ImgFrame.hpp) | 同一结果可涉及图像曝光、设备时钟、主机时间等不同概念。讨论时先说清时间对应的业务事件和时钟 | 采集时间、推理完成时间和提交时间不可直接互换。Q-005a 已选 C，恢复策略 D 从应用提交给通信库的 T3 起算 |
| Q-001a、U-DP-01/02 非阻塞队满 | R03 [队列](../refs/src/depthai-core/include/depthai/utility/LockingQueue.hpp) 的 `push`、[检测结果示例](../refs/src/depthai-core/examples/MobileNet/rgb_mobilenet.cpp) | 在固定正容量且非阻塞时，队满可移除最旧元素腾出位置。示例中主机接收推理输出 | 主机接收队列与加速卡提交队列位置不同。该例不能证明三种策略都满足 |
| Q-005、U-DP-04 恢复后积压 | R01 [慢接收端示例](../refs/src/imagezmq/docs/fast-pub-sub.rst)、[发送和接收](../refs/src/imagezmq/imagezmq/imagezmq.py) | 即使链路仍在工作，慢消费者也可能继续处理旧结果。对比接收时刻和使用时刻 | 接收端只取最新、提交队满丢旧、连接恢复清积压是三个不同场景 |
| Q-007、U-CTRL-07 同步发送 | R02 [阻塞请求](../refs/src/gz-transport/include/gz/transport/detail/Node.hh)、[等待应答或超时](../refs/src/gz-transport/include/gz/transport/ReqHandler.hh)，R07 [同步包装](../refs/src/MAVSDK/src/mavsdk/core/mavlink_command_sender.cpp) | 同一接口上，调用线程等到匹配应答或调用方给出的等待周期结束。超时则调用返回失败，这一次不自动再发。应用再次调用才发送下一次 | 不采用 R07 忽略执行中、一直等到最终结果。不把上游的返回类型或枚举清单写成接口。异步模式的自动有限重试仍在 |
| Q-004、U-CTRL-01～04 命令可靠性 | R07 [命令发送与超时](../refs/src/MAVSDK/src/mavsdk/core/mavlink_command_sender.cpp) 的 `receive_command_ack`、`receive_timeout` 与 [计时测试](../refs/src/MAVSDK/src/mavsdk/core/timeout_handler_test.cpp) | 区分没有应答、已经报告进行中、最终应答丢失。分别观察调用方结果和远端实际执行次数 | 有重试或收到进度不证明远端只执行一次。超时也不证明未执行 |
| Q-004a/b、U-CTRL-05/06 重启和状态 | R04 [探活例子](../refs/src/Micro-XRCE-DDS-Client/examples/PingAgent/UDP/main.c)、R05 [客户端状态](../refs/src/Micro-XRCE-DDS-Agent/src/cpp/client/ProxyClient.cpp) | 将对端能响应、原业务是否执行、未决结果能否核对分开观察 | 对端重新可达不证明重启，也不证明原命令已成功。这里没有批准跨重启自动重发 |
| U-DEMO-01/04 两端交互 | R02 [请求等待](../refs/src/gz-transport/example/requester.cc)、[回调](../refs/src/gz-transport/example/requester_async.cc)、[应答](../refs/src/gz-transport/example/responser.cc)、[发布](../refs/src/gz-transport/example/publisher.cc) | 请求超时与收到失败应答可分别演示。服务调用与单向发布可分别观察 | 同步等待不等同于查询历史请求。仿真示例不能替代实板验收 |
| Q-005b、U-DP-03、U-SCOPE-01 数据回传和分发边界 | R04 [尽力发送示例](../refs/src/Micro-XRCE-DDS-Client/examples/PublishHelloWorldBestEffort/main.c)、R05 [代理端](../refs/src/Micro-XRCE-DDS-Agent/src/cpp/Agent.cpp) | Q-005b 已选 A。通信库不主动补发已发送的推理结果，允许底层传输自行重传 | 不能把底层重传计作通信库补发，也不能把从未发送的积压算作重传。ROS 节点仍由外部实现 |
| S1 §1、D1 版本与行为核对 | R08 [旧版请求关联](../refs/src/zeromq4-x/tests/test_req_correlate.cpp)、[保留最后一条](../refs/src/zeromq4-x/tests/test_conflate.cpp)，R06 [发布队列测试](../refs/src/libzmq/tests/test_hwm_pubsub.cpp)、[重连间隔测试](../refs/src/libzmq/tests/test_reconnect_ivl.cpp) | 对照 [4.0.10 头文件](../refs/src/zeromq4-x/include/zmq.h) 和 [4.3.5 头文件](../refs/src/libzmq/include/zmq.h)，后者列出 `ZMQ_HEARTBEAT_IVL`，前者未列出 | 版本只为核对外部初稿。请求关联不等同于应用去重，重连不表示旧结果仍有效 |

## 项目采用证据与适用范围

- **R01 imageZMQ**　[Yin Yang Ranch](https://github.com/jeffbass/yin-yang-ranch) 描述树莓派节点到汇聚端的实际图像传输。[SentinelCam](https://github.com/shumwaymark/sentinelcam) 也在分布式视觉项目中使用此库。[问题 #27](https://github.com/jeffbass/imagezmq/issues/27) 提供了慢接收端延迟累积的用户报告。原图和推理结果的负载不同。
- **R02 Gazebo Transport**　[ros_gz_bridge](https://github.com/gazebosim/ros_gz/blob/ros2/ros_gz_bridge/README.md) 处理 ROS 与 Gazebo Transport 的消息交换。所取 13 分支的 [NodeShared.cc](../refs/src/gz-transport/src/NodeShared.cc) 包含 ZeroMQ 调用。它是分布式仿真参照，不能当作目标板性能实测。
- **R03 DepthAI**　[DFKI 的 OAK 驱动](https://github.com/DFKI-NI/oak_driver) 明确依赖 depthai-core，所列版本为 2.17.4。本地选取 2.30.0 供查看同一系列的队列及时间语义，未声称该驱动验证了此提交。
- **R04/R05 Micro XRCE-DDS**　[PX4 官方双端集成说明](https://docs.px4.io/main/en/middleware/uxrce_dds) 记录飞控侧客户端、伴随计算机侧代理与 ROS 2 的实际分工。两端采用记录支持讨论设备边界，不代表本项目需要交付代理服务或 ROS 节点。
- **R07 MAVSDK**　[PX4 官方集成测试](https://docs.px4.io/main/en/test_and_ci/integration_testing_mavsdk) 使用 MAVSDK 进行端到端测试。这里仅参考通用命令超时、进度和回执行为。
- **R06/R08 ZeroMQ**　[libzmq](https://github.com/zeromq/libzmq) 和 [zeromq4-x](https://github.com/zeromq/zeromq4-x) 为底层版本对照。上游测试是行为参考，不代表两个版本已在此双板组合上互通。

## 访谈使用规则

按 [工作区规则](../AGENTS.md) 维护首版核心需求。引用外部行为时标出 R 编号和文件，区分用户答复与授权补充。没有对应证据时直接标为待验证。这里核验的是来源、文件及公开采用记录，未编译运行任何上游项目，也未验证目标硬件、端到端性能或故障恢复保证。
