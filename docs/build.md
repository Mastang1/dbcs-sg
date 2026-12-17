# 构建与验证

状态：2026-12-17。

## 唯一入口

```bash
./scripts/verify.sh
```

脚本先检查 Harness 文件是否齐全、`AGENTS.md` 是否不超过 100 行、CMake 是否把标准固定为 C++17。然后只在 Linux x86_64 上执行：

```bash
cmake -S . -B build/host -G "Unix Makefiles" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build build/host
ctest --output-on-failure
```

`build/` 是生成目录，不提交。

## 退出码

| 码 | 含义 |
| --- | --- |
| 0 | 结构检查通过，且 Linux x86_64 上的配置、编译和 CTest 通过 |
| 1 | 结构不符合约定，或配置、编译、测试失败 |
| 2 | 结构检查通过，但当前环境不是 Linux x86_64，或缺少 cmake、make、C++ 编译器；交叉编译时则是编译器环境变量尚未设置 |

在 Windows 上退出码 2 是预期结果。不要修改脚本，使缺少 Linux 工具链时变成 0。

## 主机依赖

Linux x86_64 上需要 CMake 3.16 或更新版本、GNU Make，以及支持 C++17 的 GCC 或 Clang。当前阶段不需要安装 libzmq 和 GoogleTest，因为还没有产品目标。

## ARM64 交叉编译

编译器待确认。确认后设置下面的环境变量，再运行：

```bash
export INFER_LINK_AARCH64_CC=<待确认的 C 编译器>
export INFER_LINK_AARCH64_CXX=<待确认的 C++ 编译器>
export INFER_LINK_AARCH64_SYSROOT=<如目标需要 sysroot；否则省略>
./scripts/verify.sh --cross
```

`cmake/toolchain-aarch64.cmake` 只读取这些变量。未设置编译器时，脚本以退出码 2 结束，工具链文件也会在配置阶段失败。不要把发行版里常见的编译器路径写死进仓库。

## 不另建入口

不添加第二份配置脚本、Make 包装或与本脚本平行的质量门。产品目标以后直接加进现有的 `CMakeLists.txt`，并仍由这条命令编译和测试。
