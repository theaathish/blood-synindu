#!/bin/sh
# Compile Linux-emitted compiler IR with this Mac's Clang.
# Usage: scripts/bootstrap-macos-x64.sh [IR_DIR]
# IR_DIR may contain blood/bootstrap.sh (artifact layout) or bootstrap.sh (emit dir).
# Without IR_DIR, BLOOD_IR_DIR or ./ir-macos-x64 is used. If that tree has no IR,
# download a successful GitHub Actions artifact.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${BLOOD_SYNINDU_REPO:-theaathish/blood-synindu}
ir_src=${1:-${BLOOD_IR_DIR:-"$root/ir-macos-x64"}}
out_dir=${BLOOD_TOOLCHAIN_DIR:-"$root/toolchain"}

if [ "$(uname -sm)" != "Darwin x86_64" ]; then
  echo "this bootstrap is for Darwin x86_64, got $(uname -sm)" >&2
  exit 1
fi

command -v clang >/dev/null

find_ir_blood() {
  src=$1
  if [ -f "$src/blood/bootstrap.sh" ] && [ -f "$src/blood/MANIFEST.txt" ]; then
    printf '%s\n' "$src/blood"
    return 0
  fi
  if [ -f "$src/bootstrap.sh" ] && [ -f "$src/MANIFEST.txt" ]; then
    printf '%s\n' "$src"
    return 0
  fi
  return 1
}

ir_blood=
if ir_blood=$(find_ir_blood "$ir_src"); then
  :
elif [ -n "${1:-}" ]; then
  echo "local IR not found at $ir_src (need blood/bootstrap.sh or bootstrap.sh)" >&2
  exit 1
else
  command -v gh >/dev/null
  run_id=${BLOOD_IR_RUN_ID:-}
  if [ -z "$run_id" ]; then
    run_id=$(gh run list -R "$repo" --workflow emit-macos-x64-ir.yml --status success --limit 1 --json databaseId --jq '.[0].databaseId')
  fi
  if [ -z "$run_id" ] || [ "$run_id" = "null" ]; then
    echo "no local IR at $ir_src and no successful emit-macos-x64-ir run found in $repo" >&2
    exit 1
  fi
  rm -rf "$ir_src"
  mkdir -p "$ir_src"
  gh run download "$run_id" -R "$repo" -n macos-x64-compiler-ir -D "$ir_src"
  ir_blood=$(find_ir_blood "$ir_src") || {
    echo "downloaded artifact at $ir_src is missing bootstrap.sh" >&2
    exit 1
  }
fi

test -f "$ir_blood/MANIFEST.txt"
test -f "$ir_blood/bootstrap.sh"
grep -qx 'target: x86_64-apple-darwin' "$ir_blood/MANIFEST.txt"

mkdir -p "$out_dir"
export CC=${CC:-clang}
export JOBS=${JOBS:-$(sysctl -n hw.ncpu)}
(cd "$ir_blood" && sh bootstrap.sh)
test -x "$ir_blood/blood0"
cp "$ir_blood/blood0" "$out_dir/blood0"
chmod +x "$out_dir/blood0"
"$out_dir/blood0" --version
printf 'blood0: %s\n' "$out_dir/blood0"
