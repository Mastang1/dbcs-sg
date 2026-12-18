三条里，双通道和数据面队满策略与现稿一致。控制面的「接收应答、超时重传、收端去重」也一致。现稿另外要求多条命令同时在途、应答可以乱序，这和你认为不必做多命令异步应答不一致。

## 1. 两种通道

现稿把控制命令和推理结果分开，并要求控制面失联与数据面无结果分别报告。对应 REQ-FR-011，以及阅读稿里「控制面和数据面分开观察」。这和你要的数据面、控制面两类通道一致。现稿没有规定报文格式或库接口名称。

## 2. 控制面

现稿已经要求这三件可观察的事：

- 命令要有应答，应答必须归属原请求。无应答时发送方自动有限重试，默认从受理起每 200 ms 重试，最多 3 次（REQ-FR-004、REQ-NFR-001）。
- 重试不能让同一逻辑请求再执行一次。已执行的动作只执行一次（REQ-FR-005、REQ-VR-002）。
- 超时只表示等待预算用完，不能据此断定命令没执行（REQ-FR-007）。

你补充的「应答表示收端已经收到」比现稿更窄。现稿在收到「已受理」或「执行中」后就停止重投，之后只查进度或结果；成功或业务失败要另有明确执行结果（REQ-FR-012、REQ-FR-007）。现稿没有把去重写成「已处理命令序号」，验收只要求同一动作不重复执行。序号去重可以作为这个验收的做法，现稿还没有把它写成必须对外可见的规则。

参考库里确实有异步接口，证据如下。

- Gazebo Transport（R02）同时提供非阻塞请求和阻塞请求。非阻塞请求在应答到达时走回调，函数返回只表示请求已发出；阻塞请求等待应答或超时。

```682:691:refs/src/gz-transport/include/gz/transport/Node.hh
    /// \param[in] _callback Pointer to the callback function executed when
    /// the response arrives. The callback has the following parameters:
    ///   * _reply Protobuf message containing the response.
    ///   * _result Result of the service call. If false, there was
    ///   a problem executing your request.
    /// \return true when the service call was successfully requested.
    public: template<typename RequestT, typename ReplyT>
    bool Request(
```

```779:787:refs/src/gz-transport/include/gz/transport/Node.hh
    /// \brief Request a new service using a blocking call.
    /// ...
    /// \return true when the request was executed or false if the timeout
    /// expired.
    public: template<typename RequestT, typename ReplyT>
    bool Request(
```

示例 `requester_async.cc` 第 45 行就是 `node.Request("/echo", req, responseCb)`，发出后不等待。

- MAVSDK（R07）有 `queue_command_async`，命令进入队列后由回调报告结果。同一命令号若已在发送，后续相同命令会等待，不同命令可以同时待在队列里。

```80:81:refs/src/MAVSDK/src/mavsdk/core/mavlink_command_sender.h
    void queue_command_async(const CommandInt& command, const CommandResultCallback& callback);
    void queue_command_async(const CommandLong& command, const CommandResultCallback& callback);
```

```381:388:refs/src/MAVSDK/src/mavsdk/core/mavlink_command_sender.cpp
            // Check if command with same command ID is already being sent.
            if (other_work->already_sent &&
                other_work->identification.command == work->identification.command) {
                ...
                already_being_sent = true;
```

- Micro XRCE-DDS（R04）把可靠流和尽力流分开，请求、应答用回调，回调参数里带 `request_id`。可靠流按 history 管理多条消息，这是传输层能力，不是业务上必须同时挂多条命令。

这些接口说明第三方库提供了异步调用方式。按你现在的命令场景，首版不必提供多命令异步应答。接收应答表示收端已收到，超时再重传，收端用已处理序号丢掉重复命令，同一时刻只保留一条尚未收到接收应答的命令就够用。下一条命令，包括查询，可以等这一条的接收应答或超时结束后再发。耗时命令只要在「已收到」时就应答，执行结果用之后的查询命令核对，也不需要多条应答同时在途。

现稿比这更强，这些条款目前仍在：

- REQ-FR-003：支持并发任务。
- REQ-FR-011：同时受理的请求允许乱序完成。
- REQ-NFR-001：最多 8 条命令在途。
- REQ-VR-001：两任务并发 8 条命令，逆序应答且不串单。

## 3. 数据面

现稿的数据面就是结果队列，提交不等待空位，队满策略可配置且不阻塞。容量为 5、已保留 1～5 再提交 6 时，A 留 2～6，B 只留 6，C 留 1～5（REQ-FR-015、REQ-FR-016）。这和「队列传输，并可配置收端满时的发送处理」一致。暂停消费再提交，就是收端不再取走数据后发送侧如何处理。

现稿在这条之外还保留着先前已经定下的规则：已发出的结果不补发、断线后四种积压恢复策略、首条结果 2 秒超时。这次你的第 3 点没有改这些规则。

若你确认控制面同一时刻只允许一条未收到接收应答的命令，我再把 REQ-FR-003、REQ-FR-011、REQ-NFR-001 和 REQ-VR-001 里的并发与乱序应答从首版范围里改掉。

---

你撤销的是上一轮「控制面不必做多命令异步应答」的意见。现稿保持原样：控制面可以同时有多条命令在途，应答可以晚到、乱序。这次不改任何需求文档。

异步的核心不是「发出去就不管」。发送调用在命令登记进本地未完成表后就返回；接收在另一条路径上按命令标识把应答放回对应的那一条。两条路径只共享这张表。

## 现稿要求表里有什么

每条命令在发送时就有自己的标识，重试不更换标识，也不算另一次执行（REQ-FR-005）。表里同时最多 8 条（REQ-NFR-001）。完成顺序可以和发送顺序不同（REQ-FR-011）。

一条记录大致经历这些状态：

1. 已登记，正在等应答。无匹配应答且对端仍可达时，按原标识重发（REQ-FR-004）。
2. 收到「已受理」或「执行中」后，停止把这个动作再次投递，只按原标识查进度或结果。查询本身不触发动作（REQ-FR-012、REQ-FR-006）。
3. 有明确执行结果才算成功或业务失败。预算用完仍无法确认，记为「结果未知」，并且不据此断定没执行（REQ-FR-007）。

收端用同一标识认出重传，已经执行过的不再执行。迟到、重复或不匹配的应答不能改写其他命令的结果（REQ-FR-005）。验收里就是两任务并发 8 条、逆序应答再混入错误和重复应答，结果不串单（REQ-VR-001）。

所以发送线程可以连续提交下一条，接收线程可以先处理后发出的那条应答。两边不必互相等待，因为归属靠标识，不靠「下一条应答一定属于上一条发送」。

## Gazebo Transport 怎么把应答送回原请求

R02 的异步 `Request` 做了这件事的前半段：为这次调用建一个 `ReqHandler`，放进 `topic → nodeUuid → handlerUuid` 的表，然后函数返回。调用方不等待执行结束。

```522:560:refs/src/gz-transport/include/gz/transport/detail/Node.hh
    std::shared_ptr<ReqHandler<RequestT, ReplyT>> reqHandlerPtr(
      new ReqHandler<RequestT, ReplyT>(this->NodeUuid()));
    reqHandlerPtr->SetMessage(&_request);
    reqHandlerPtr->SetCallback(_cb);
    // ...
      this->Shared()->requests.AddHandler(
        fullyQualifiedTopic, this->NodeUuid(), reqHandlerPtr);
      // ...
    return true;
```

接收路径 `RecvSrvResponse` 从报文里取出当初发出的 `reqUuid`，只查找这一格。找到后从表里移除，再调用该格自己的回调。另一条命令的回调不会被这次应答触发。

```897:938:refs/src/gz-transport/src/NodeShared.cc
      reqUuid = std::string(reinterpret_cast<char *>(msg.data()), msg.size());
      // ...
    hasHandler =
      this->requests.Handler(topic, nodeUuid, reqUuid, reqHandlerPtr);
    if (hasHandler)
    {
      if (!this->requests.RemoveHandler(topic, nodeUuid, reqUuid))
      // ...
    }
  if (hasHandler)
    reqHandlerPtr->NotifyResult(rep, result);
```

```263:271:refs/src/gz-transport/include/gz/transport/ReqHandler.hh
    public: void NotifyResult(const std::string &_rep, const bool _result)
    {
      if (this->cb)
      {
        auto msg = this->CreateMsg(_rep);
        this->cb(*msg, _result);
```

阻塞版 `Request` 使用同一张表，只是调用线程在条件变量上等自己的那一格。异步和同步的差别是调用方等不等，配对方式相同。示例 `requester_async.cc` 第 45 行发出后就进入 `waitForShutdown()`，应答以后由 `responseCb` 收到。

这只说明「登记、按标识投递、调用立即返回」。现稿还要求：同一标识的有限重发、收端不重复执行、收到受理后改为查询、最多 8 条、乱序仍不串单。Gazebo 收到第一次应答就删掉该格，没有这些后续步骤。R07 的 `queue_command_async` 也是一张未完成表加超时，但相同命令号会等待前一条发完；现稿允许不同命令同时在途，并以逻辑请求标识区分重试和另一次执行。

## 两条命令乱序应答

```mermaid
sequenceDiagram
    participant App as 主板业务
    participant Lib as 主板通信库
    participant Card as 加速卡

    App->>Lib: 提交命令 A
    Lib->>Lib: 表中登记 A
    Lib-->>App: 提交返回
    App->>Lib: 提交命令 B
    Lib->>Lib: 表中登记 B
    Lib-->>App: 提交返回
    Lib->>Card: 发送 A
    Lib->>Card: 发送 B
    Card-->>Lib: 应答 B
    Lib->>Lib: 按标识写入 B
    Lib-->>App: 通知 B 的结果
    Card-->>Lib: 应答 A
    Lib->>Lib: 按标识写入 A
    Lib-->>App: 通知 A 的结果
```

B 的应答先到，只更新 B。A 仍留在表里，直到自己的应答或预算结束。

## 重传和收端去重

```mermaid
sequenceDiagram
    participant Lib as 主板通信库
    participant Card as 加速卡

    Lib->>Card: 发送命令 A（标识不变）
    Note over Card: 执行一次并记住该标识
    Note over Lib: 未收到匹配应答，计时到期
    Lib->>Card: 按同一标识重发 A
    Note over Card: 标识已处理，不再执行
    Card-->>Lib: 仍对标识 A 应答
    Lib->>Lib: 应答写回 A，不产生新请求
```

## 受理之后改为查询

```mermaid
sequenceDiagram
    participant Lib as 主板通信库
    participant Card as 加速卡

    Lib->>Card: 发送命令 A
    Card-->>Lib: 已受理或执行中
    Note over Lib: 停止重投 A，只按原标识查询
    Lib->>Card: 查询 A 的进度或结果
    Note over Card: 查询不触发新动作
    Card-->>Lib: A 的执行结果
    Lib->>Lib: 有明确结果才记成功或业务失败
```

数据面仍是另一条通道：结果队列和队满策略不占用这张命令表，控制面失联和数据面无结果分别报告（REQ-FR-011、REQ-FR-015、REQ-FR-016）。

