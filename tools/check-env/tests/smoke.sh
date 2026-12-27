#!/bin/sh
set -eu

check_report() {
  report=$(sh "$1")
  for heading in '# 環境レポート' '## システム' '## ツール' '## 補足（自由記述）'; do
    if ! printf '%s\n' "$report" | grep -Fxq "$heading"; then
      echo "$1: missing $heading" >&2
      exit 1
    fi
  done
}

check_report tools/check-env/check-env.sh
# 呼び出し元のディレクトリに依存していないことも確認する。
cd ./tools
check_report ../check-env.sh
echo PASS
