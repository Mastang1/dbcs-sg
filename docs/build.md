# 构建与验证

更新于 2026-12-17。所有模式都由 `scripts/verify.sh` 进入，只能选一种。

| 命令 | 验证范围 |
| --- | --- |
| `./scripts/verify.sh` | Linux x86_64 主机配置、Debug 构建、CTest |
| `./scripts/verify.sh --self-test` | 在 Linux x86_64 临时目录回归测试验证脚本自身 |
| `./scripts/verify.sh --cross` | ARM64 Release 配置和编译，不运行板卡程序 |

脚本先检查必需文件、`CLAUDE.md` 的独立引用行和 `AGENTS.md` 的 100 行上限。根 CMakeLists.txt 使用单行 `set` 各设置一次 C++17、标准必需及禁用扩展。这里是文本检查，具体目标的编译选项仍需在加入目标时核对。

## 主机

需要 Bash、CMake 和 CTest 3.16 或更新版本、GNU Make、支持 C++17 的 GCC 或 Clang。自测还使用 Python 3.8+ 和 `cc`、`c++` 命令。当前没有产品目标，无需安装 libzmq 和 GoogleTest。

在 Linux 工程根目录运行上表命令。Windows 下可从同一目录通过 PowerShell 调用 WSL，例如 `wsl.exe -d Ubuntu-22.04 --exec ./scripts/verify.sh`。直接用 Git Bash 执行主机模式只能检查结构，会返回 2。

主机构建目录为 `build/host`，启用 `BUILD_TESTING`。CTest 日志保存在 `build/host/verify-ctest.log`。测试判定见 `docs/testing.md`。生成目录不提交。

## 退出码

| 码 | 含义 |
| --- | --- |
| 0 | 所选模式通过。无产品目标时只说明骨架可配置和构建 |
| 1 | 参数、结构、配置、编译、测试或自测失败，子命令错误码归一为 1 |
| 2 | 结构通过，但主机平台不符、必要命令缺失或交叉编译器未设置 |

## ARM64 交叉编译

工具链仍待批准。确认后设置 `INFER_LINK_AARCH64_CC` 和 `INFER_LINK_AARCH64_CXX` 为可执行的编译器路径或命令，按需设置 `INFER_LINK_AARCH64_SYSROOT`。不在仓库写死路径。更换工具链时须使用干净的交叉构建目录，避免复用 CMake 缓存。

`--cross` 使用 `cmake/toolchain-aarch64.cmake` 和 `build/aarch64`，通过 C++ 编译探测检查 AArch64 目标。关闭 `BUILD_TESTING`，不执行 GoogleTest 测试发现和 CTest。实机测试方案仍待确认。

不要另建并行验证入口。产品目标加入现有 CMake 工程。
