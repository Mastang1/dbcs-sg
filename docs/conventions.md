# 编码规范

状态：2026-12-17。格式以根目录 `.clang-format` 为准。本文件只记录 Agent 必须遵守、且格式化工具覆盖不了的规则。

## 语言

- 只使用 C++17。不使用 concepts、ranges、coroutines、`std::format`、modules 以及其他 C++20 及更新的特性。
- 使用 RAII。不写裸 `new` / `delete`。资源放在标准库容器或具有明确所有权的对象里。
- 头文件使用 `#pragma once`。
- 头文件不写 `using namespace`。
- 公开类型放在命名空间 `infer_link` 内。更细的命名空间待确认，不要按猜想再套一层。

## 命名

- 类型：`PascalCase`
- 函数和方法：`snake_case`
- 局部变量：`snake_case`
- 私有数据成员：`snake_case_`
- 常量：`kPascalCase`

## 编译

GCC 和 Clang 打开 `-Wall -Wextra -Wpedantic -Werror`，由 `CMakeLists.txt` 加上。不关闭警告，也不把警告降级。某条警告确实无法消除时，在引入该编译单元的同一次改动里说明原因。

## 错误处理

异常还是错误码尚未确认，见 `docs/architecture.md`。在该决定写入文档之前，不要在产品代码里自选一种并扩散。

## 注释

注释写意图、约束和不变量。不翻译下一行代码在做什么。与板卡行为、线协议有关的注释使用中文。

## 范围

业务代码还没有开始。不要为了“先占个位置”添加空的类、空的源文件或未使用的抽象。
