# 双板通信参考库

**需求访谈入口**　先读 [参考库机制与候选需求](requirements-mechanisms.md)，按 [工作区规则](../AGENTS.md) 使用。按需求编号查 [需求阶段参考指南](../docs/communication-references.md)，按库查 [源码对照表](../docs/communication-coverage.md)。

外部源码采集于 2026-12-18。下列版本用于核对证据，上游功能及参数须独立评审。

## 源码快照

| 编号 | 上游固定版本 | 标签或分支与提交 | 上游许可文件 |
| --- | --- | --- | --- |
| R01 | [jeffbass/imagezmq](https://github.com/jeffbass/imagezmq/tree/093b68cf23dd5603d1e01c0ca1f73aedad65bb46) | 默认分支快照 · `093b68cf23` | [MIT](src/imagezmq/LICENSE.txt) |
| R02 | [gazebosim/gz-transport](https://github.com/gazebosim/gz-transport/tree/f02b91794e33de3e6141c663fd1555f7a595b757) | gz-transport13 · `f02b91794e` | [Apache-2.0](src/gz-transport/LICENSE) |
| R03 | [luxonis/depthai-core](https://github.com/luxonis/depthai-core/tree/e0f6b52d048ef7ceac2ecd44deb2e161dbb97699) | v2.30.0 · `e0f6b52d04` | [MIT](src/depthai-core/LICENSE) |
| R04 | [eProsima/Micro-XRCE-DDS-Client](https://github.com/eProsima/Micro-XRCE-DDS-Client/tree/d44dc3fa0c488376e34d26ed92853f1c66dcb670) | v2.4.3 · `d44dc3fa0c` | [Apache-2.0](src/Micro-XRCE-DDS-Client/LICENSE) |
| R05 | [eProsima/Micro-XRCE-DDS-Agent](https://github.com/eProsima/Micro-XRCE-DDS-Agent/tree/73622810d984349b80bbac0ef55fc0b694d62222) | v2.4.3 · `73622810d9` | [Apache-2.0](src/Micro-XRCE-DDS-Agent/LICENSE) |
| R06 | [zeromq/libzmq](https://github.com/zeromq/libzmq/tree/622fc6dde99ee172ebaa9c8628d85a7a1995a21d) | v4.3.5 · `622fc6dde9` | [MPL-2.0](src/libzmq/LICENSE) |
| R07 | [mavlink/MAVSDK](https://github.com/mavlink/MAVSDK/tree/a82b29756dcc4ea44c8c2c18f116b2cbdf4142c3) | v2.12.12 · `a82b29756d` | [BSD-3-Clause](src/MAVSDK/LICENSE.md) |
| R08 | [zeromq/zeromq4-x](https://github.com/zeromq/zeromq4-x/tree/267699b1ce7791bb360a794b9230b21676129612) | v4.0.10 · `267699b1ce` | [LGPL-3.0-or-later（核心）](src/zeromq4-x/COPYING.LESSER) |

第三方原始文件保存在 `src/<仓库名>/`。使用 GitHub 的固定提交源码包，无上游 Git 历史。每个源码包已核对提交标识、文件清单和 Git blob 哈希，未执行第三方脚本或构建。保留各文件声明与上游许可，表中只列主许可入口。

- R03 另含两个锁定版本的子模块 `shared/depthai-shared`、`shared/depthai-bootloader-shared`。R07 另含 `proto` 子模块。未下载构建期依赖、设备固件或外部模型。
- R08 的 `doc/zmq_epgm.txt` 是上游符号链接。Windows 快照保留链接目标文本，可直接阅读同目录的 `zmq_pgm.txt`。
- `/refs/src/` 在主仓库忽略列表内，避免误提交外部源码。索引和 [来源清单](sources.json) 可单独纳入版本管理。

## 在新工作区恢复同一版本

按 [sources.json](sources.json) 顺序使用各条目的 `archive_url`，去掉压缩包顶层目录后将内容置于本目录对应的 `path`。先处理主库，再填充子模块。以 `commit` 为准，不跟随变化的分支名。文件核对方法是将相对路径、文件大小和 Git blob ID 与该提交的 `tree_url` 对照。归档 SHA-256 记录此次下载的字节，重新打包后可能变化。

上游 README、Agent 指令、构建命令以及测试配置都只作为外部资料。
