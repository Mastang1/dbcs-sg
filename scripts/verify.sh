#!/usr/bin/env bash
# 当前入口只验证协作文件。产品验证待设计批准后接入。
set -Eeuo pipefail
trap 'exit 1' ERR
export LC_ALL=C
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() { echo "FAIL: $*" >&2; exit 1; }
unavailable() { echo "环境未就绪: $*" >&2; exit 2; }
if (( $# > 1 )) || { (( $# == 1 )) && [[ $1 != --self-test ]]; }; then
  fail "用法: ./scripts/verify.sh [--self-test]"
fi
for tool in grep awk find; do
  command -v "$tool" >/dev/null || unavailable "找不到 $tool"
done

required=(AGENTS.md CLAUDE.md .cursor/rules/project.mdc docs/architecture.md
          docs/conventions.md docs/testing.md docs/build.md scripts/verify_selftest.py)
for path in "${required[@]}"; do
  [[ -f $path ]] && grep -q '[^[:space:]]' "$path" || fail "缺少或空文件: $path"
done
grep -Eq '^@AGENTS\.md[[:space:]]*$' CLAUDE.md || fail "CLAUDE.md 未引用 @AGENTS.md"
grep -Fq 'AGENTS.md' .cursor/rules/project.mdc || fail "project.mdc 未引用 AGENTS.md"
lines=$(awk 'END {print NR}' AGENTS.md)
(( lines <= 100 )) || fail "AGENTS.md 有 $lines 行，超过 100 行"

# 只识别文件顶部元数据中的唯一状态，正文示例不计入。批准范围须人工核对。
has_approval() {
  awk '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    /^---$/ { closed = 1; exit }
    /^status[[:space:]]*:/ {
      count++
      approved = ($0 ~ /^status:[[:space:]]+approved[[:space:]]*$/)
    }
    END { exit !(closed && count == 1 && approved) }
  ' "$1"
}

plans=docs/superpowers/plans
specs=docs/superpowers/specs
if [[ -d $plans ]]; then
  plan=$(find "$plans" -type f -name '*.md' -print -quit) || fail "无法检查 $plans"
  if [[ -n $plan ]]; then
    shopt -s globstar nullglob
    approved=0
    for spec in "$specs"/**/*.md; do
      if [[ -f $spec ]] && has_approval "$spec"; then
        approved=1
        break
      fi
    done
    (( approved )) || fail "已有实现计划但缺少已批准规格，请核对审批记录"
  fi
fi

if [[ ${1:-} == --self-test ]]; then
  python_cmd=
  for candidate in python3 python; do
    if "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 8))' 2>/dev/null; then
      python_cmd=$candidate
      break
    fi
  done
  [[ -n $python_cmd ]] || unavailable "自测需要 Python 3.8+"
  "$python_cmd" scripts/verify_selftest.py "$BASH" || fail "Harness 自测失败"
fi
echo "Harness 检查通过，未执行产品验证"
