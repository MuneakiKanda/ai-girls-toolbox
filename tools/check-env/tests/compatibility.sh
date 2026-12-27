#!/bin/sh
# リポジトリ直下から実行。実際の診断本体は呼び出さない。
set -eu
umask 077
unset CDPATH

parent=$(cd -P -- "${TMPDIR:-/tmp}" && pwd -P)
case $parent in
  /*) ;;
  *) exit 1 ;;
esac
root="$parent/check-env compatibility.$$"
cleanup() {
  result=$?
  trap - 0
  # 削除中は再度 exit せず、中断を失敗として記録する。
  trap 'result=1' HUP INT TERM
  rm -rf "$root" || exit 1
  trap 'exit 1' HUP INT TERM
  if [ "$result" -eq 0 ]; then
    printf 'PASS\n'
  fi
  exit "$result"
}

# 同名のディレクトリが存在したら、再利用も削除もせずに終了する。
mkdir "$root" || exit 1
trap cleanup 0
trap 'exit 1' HUP INT TERM

cp ./check-env.sh "$root/check-env.sh"
mkdir "$root/tools" "$root/tools/check-env"

fail() {
  printf '%s: unexpected %s\n' "$label" "$1" >&2
  exit 1
}

# 末尾の改行も含めて比較するため、両出力を別々のファイルに保存する。
check_call() {
  label=$1
  directory=$2
  expected=$3
  shift 3
  status=0
  (
    cd "$directory" || exit 125
    sh "$@"
  ) >"$root/$label.out" 2>"$root/$label.err" || status=$?
  [ "$status" -eq "$expected" ] || fail "exit $status (expected $expected)"
  cmp -s "$root/expected.out" "$root/$label.out" || fail stdout
  cmp -s "$root/expected.err" "$root/$label.err" || fail stderr
}

# 合成本体を作成する前に、本体欠落時の挙動を検査する。
: >"$root/expected.out"
printf '%s\n' '単体で使う場合は tools/check-env/check-env.sh を取得してください。' >"$root/expected.err"
check_call missing "$root" 1 check-env.sh

cat >"$root/tools/check-env/check-env.sh" <<'BODY'
#!/bin/sh
printf 'argc=%s\n' "$#"
for arg in "$@"; do
  printf '<%s>\n' "$arg"
done
printf 'diagnostic\n' >&2
if [ "$#" -gt 0 ]; then
  exit 37
fi
exit 0
BODY

printf 'argc=0\n' >"$root/expected.out"
printf 'diagnostic\n' >"$root/expected.err"
check_call legacy "$root" 0 check-env.sh
check_call relative "$root/tools" 0 ../check-env.sh
check_call absolute "$root/tools" 0 "$root/check-env.sh"

printf '%s\n' 'argc=3' '<>' '<two words>' '<*?[x] $HOME ;&|\>' >"$root/expected.out"
check_call arguments "$root" 37 check-env.sh '' 'two words' '*?[x] $HOME ;&|\'
