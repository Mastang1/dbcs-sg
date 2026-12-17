#!/usr/bin/env bash
# infer_link 的唯一验证入口。
# 0：结构与 Linux x86_64 构建通过
# 1：结构或构建失败
# 2：结构通过，但主机或交叉工具链未就绪
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

mode="host"
if [[ "${1:-}" == "--cross" ]]; then
  mode="cross"
elif [[ $# -gt 0 ]]; then
  echo "用法: ./scripts/verify.sh [--cross]" >&2
  exit 1
fi

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

[[ -f AGENTS.md ]] || fail "缺少 AGENTS.md"
[[ -f CLAUDE.md ]] || fail "缺少 CLAUDE.md"
grep -q "AGENTS.md" CLAUDE.md || fail "CLAUDE.md 未引用 AGENTS.md"

line_count="$(wc -l < AGENTS.md | tr -d '[:space:]')"
if [[ "$line_count" -gt 100 ]]; then
  fail "AGENTS.md 有 ${line_count} 行，超过 100 行"
fi

required=(
  docs/architecture.md
  docs/conventions.md
  docs/testing.md
  docs/build.md
  CMakeLists.txt
  cmake/toolchain-aarch64.cmake
  .clang-format
)
for path in "${required[@]}"; do
  [[ -f "$path" ]] || fail "缺少 ${path}"
done

grep -q "CMAKE_CXX_STANDARD 17" CMakeLists.txt || fail "CMake 未把 C++ 标准固定为 17"

need_tests=0
if find src include tests -type f \( -name '*.cpp' -o -name '*.cc' -o -name '*.cxx' \) -print -quit 2>/dev/null | grep -q .; then
  need_tests=1
fi

echo "结构检查通过"

run_cmake_build() {
  local build_dir="$1"
  shift
  cmake -S . -B "$build_dir" "$@"
  cmake --build "$build_dir"
  if [[ "$need_tests" -eq 1 ]]; then
    local listed
    listed="$(cd "$build_dir" && ctest -N)"
    if ! grep -q "Total Tests: [1-9]" <<<"$listed"; then
      fail "已有 C++ 源文件，但 ${build_dir} 中没有 CTest 测试"
    fi
  fi
  (cd "$build_dir" && ctest --output-on-failure)
}

require_host_tools() {
  local missing=0
  if ! command -v cmake >/dev/null 2>&1; then
    echo "未找到 cmake"
    missing=1
  fi
  if ! command -v make >/dev/null 2>&1; then
    echo "未找到 make"
    missing=1
  fi
  if ! command -v c++ >/dev/null 2>&1 && ! command -v g++ >/dev/null 2>&1; then
    echo "未找到 C++ 编译器"
    missing=1
  fi
  if [[ "$missing" -ne 0 ]]; then
    exit 2
  fi
}

if [[ "$mode" == "cross" ]]; then
  if [[ -z "${INFER_LINK_AARCH64_CC:-}" || -z "${INFER_LINK_AARCH64_CXX:-}" ]]; then
    echo "ARM64 编译器待确认。请设置 INFER_LINK_AARCH64_CC 和 INFER_LINK_AARCH64_CXX。见 docs/build.md"
    exit 2
  fi
  require_host_tools
  run_cmake_build build/aarch64 -G "Unix Makefiles" \
    -DCMAKE_TOOLCHAIN_FILE="${root}/cmake/toolchain-aarch64.cmake" \
    -DCMAKE_BUILD_TYPE=Release
  echo "交叉编译验证通过"
  exit 0
fi

os="$(uname -s)"
mach="$(uname -m)"
if [[ "$os" != "Linux" || "$mach" != "x86_64" ]]; then
  echo "结构检查已通过。主机编译需要 Linux x86_64，当前是 ${os} ${mach}。这次跳过不是产品测试通过。"
  exit 2
fi

require_host_tools
run_cmake_build build/host -G "Unix Makefiles" \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
echo "主机验证通过"
