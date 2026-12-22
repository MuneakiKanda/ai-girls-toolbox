#!/bin/sh
# 旧パスからの呼び出しに対応する。
case $0 in
  */*) root=${0%/*} ;;
  *)   root=. ;;
esac
script="$root/tools/check-env/check-env.sh"
if [ ! -r "$script" ]; then
  echo '単体で使う場合は tools/check-env/check-env.sh を取得してください。' >&2
  exit 1
fi
exec sh "$script" "$@"
