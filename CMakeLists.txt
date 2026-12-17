cmake_minimum_required(VERSION 3.16)

project(infer_link LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU" OR CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
  add_compile_options(-Wall -Wextra -Wpedantic -Werror)
endif()

# 声明目标平台不会改变编译器实际生成的指令集。
if(CMAKE_CROSSCOMPILING AND CMAKE_SYSTEM_PROCESSOR STREQUAL "aarch64")
  include(CheckCXXSourceCompiles)
  unset(INFER_LINK_TARGET_AARCH64 CACHE)
  check_cxx_source_compiles("
    #ifndef __aarch64__
    #error Expected AArch64
    #endif
    int main() { return 0; }
  " INFER_LINK_TARGET_AARCH64)
  if(NOT INFER_LINK_TARGET_AARCH64)
    message(FATAL_ERROR "ARM64 编译探测失败，请检查交叉编译器和 sysroot")
  endif()
endif()

option(BUILD_TESTING "Build host tests" ON)
if(BUILD_TESTING AND NOT CMAKE_CROSSCOMPILING)
  enable_testing()
  # 以后在此接入 GoogleTest 和测试发现，避免交叉编译时运行目标程序。
endif()

# libzmq 与 GoogleTest 的获取方式待确认。
# 产品目标出现之前不调用 find_package，避免把未确认的集成方式写成既定事实。
