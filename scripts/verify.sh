#!/usr/bin/env bash
# 0 仅表示所选模式成功，1 检查失败，2 环境未就绪。
set -Eeuo pipefail
trap 'exit 1' ERR
export LC_ALL=C
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root=$PWD

fail() { echo "FAIL: $*" >&2; exit 1; }
unavailable() { echo "环境未就绪: $*" >&2; exit 2; }
usage() { fail "用法: ./scripts/verify.sh [--cross|--self-test]"; }
require_tool() {
  command -v "$1" >/dev/null 2>&1 || unavailable "找不到 $1"
}

mode=host
if (( $# )); then
  (( $# == 1 )) || usage
  case "$1" in
    --cross) mode=cross ;;
    --self-test) mode=self-test ;;
    *) usage ;;
  esac
fi

required=(AGENTS.md CLAUDE.md docs/architecture.md docs/conventions.md
          docs/testing.md docs/build.md CMakeLists.txt cmake/toolchain-aarch64.cmake
          .clang-format)
for path in "${required[@]}"; do
  [[ -s "$path" ]] || fail "缺少或空文件: $path"
done
grep -Eq '^@AGENTS\.md[[:space:]]*$' CLAUDE.md || fail "CLAUDE.md 未引用 @AGENTS.md"
lines=$(awk 'END {print NR}' AGENTS.md)
(( lines <= 100 )) || fail "AGENTS.md 有 $lines 行，超过 100 行"

# 只接受工程约定的单行设定，不把注释或重复覆盖当作有效配置。
check_setting() {
  awk -v key="$1" -v value="$2" '
    { sub(/#.*/, ""); gsub(/[()]/, " ") }
    tolower($1) == "set" && $2 == key { count++; valid = (NF == 3 && $3 == value) }
    END { exit !(count == 1 && valid) }
  ' CMakeLists.txt || fail "C++17 要求唯一的 set($1 $2)"
}
check_setting CMAKE_CXX_STANDARD 17
check_setting CMAKE_CXX_STANDARD_REQUIRED ON
check_setting CMAKE_CXX_EXTENSIONS OFF

need_tests=0
for dir in src include tests; do
  [[ -e "$dir" ]] || continue
  [[ -d "$dir" && ! -L "$dir" ]] || fail "$dir 应为工程目录"
  found=$(find "$dir" -type f \( -iname '*.cpp' -o -iname '*.cc' -o -iname '*.cxx' \
    -o -name '*.C' -o -iname '*.h' -o -iname '*.hh' -o -iname '*.hpp' \
    -o -iname '*.hxx' -o -iname '*.inl' -o -iname '*.ipp' \) -print -quit) \
    || fail "扫描 $dir 失败"
  if [[ -n "$found" ]]; then need_tests=1; fi
done
echo "结构检查通过"

build() {
  local dir=$1
  shift
  cmake -S . -B "$dir" -G "Unix Makefiles" "$@" || fail "配置失败: $dir"
  cmake --build "$dir" || fail "编译失败: $dir"
}

if [[ $mode == cross ]]; then
  [[ -n ${INFER_LINK_AARCH64_CC:-} && -n ${INFER_LINK_AARCH64_CXX:-} ]] \
    || unavailable "ARM64 编译器未设置，见 docs/build.md"
  require_tool "$INFER_LINK_AARCH64_CC"
  require_tool "$INFER_LINK_AARCH64_CXX"
  require_tool cmake
  require_tool make
  build build/aarch64 -DCMAKE_TOOLCHAIN_FILE="$root/cmake/toolchain-aarch64.cmake" \
    -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
  echo "交叉构建成功，未执行板卡测试"
  exit 0
fi

[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || unavailable "主机验证需要 Linux x86_64"
for tool in cmake make ctest; do require_tool "$tool"; done
if [[ -n ${CXX:-} ]]; then
  require_tool "${CXX%% *}"
elif ! command -v c++ >/dev/null && ! command -v g++ >/dev/null && ! command -v clang++ >/dev/null; then
  unavailable "未找到 C++ 编译器"
fi

if [[ $mode == self-test ]]; then
  require_tool python3
  require_tool cc
  require_tool c++
  python3 scripts/verify_selftest.py || fail "验证脚本自测失败"
  echo "Harness 自测通过，未构建产品"
  exit 0
fi

build build/host -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTING=ON -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
# 兼容 CMake 3.16，核对本次 CTest 的实际结果，忽略禁用和跳过的测试。
log=build/host/verify-ctest.log
(cd build/host && ctest --output-on-failure) 2>&1 | tee "$log" || fail "CTest 失败"
if grep -Eq '^[[:space:]]*[0-9]+/[0-9]+ Test +#[0-9]+: .* +Passed +[0-9.]+ sec' "$log"; then
  echo "主机构建和测试通过"
elif (( need_tests )); then
  fail "已有 C++ 源文件或头文件，但本次 CTest 无通过的测试"
else
  echo "主机工程骨架验证通过，未执行产品测试"
fi
