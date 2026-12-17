cmake_minimum_required(VERSION 3.16)

project(infer_link LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU" OR CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
  add_compile_options(-Wall -Wextra -Wpedantic -Werror)
endif()

enable_testing()

# libzmq 与 GoogleTest 的获取方式待确认。
# 产品目标出现之前不调用 find_package，避免把未确认的集成方式写成既定事实。
