#!/usr/bin/env bash
# 相对导入可达性校验（沙箱内无法跑 dart analyze 时的最低保障）。
#
# 原因：本机受限环境禁止 Dart 派生 analysis_server / test 子进程，
# 只有「文件能否找到」这类错误可以离线检出（import 深度写错是最高频错误）。
#
# 用法：bash tool/check_imports.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

broken=0
total=0

while IFS= read -r file; do
  dir=$(dirname "$file")
  while IFS= read -r import; do
    [ -z "$import" ] && continue
    total=$((total + 1))
    if [ ! -f "$dir/$import" ]; then
      echo "BROKEN  $file  ->  $import"
      broken=$((broken + 1))
    fi
  done < <(grep -oE "^import '\.\.?/[^']+';" "$file" | sed -E "s/^import '(.*)';/\1/")
done < <(find lib test -name '*.dart' | sort)

echo "checked ${total} relative imports in $(find lib test -name '*.dart' | wc -l) files, broken: ${broken}"
[ "$broken" -eq 0 ]
