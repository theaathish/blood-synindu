#!/bin/sh
# Download the Linux-emitted compiler IR and link blood0 with this Mac's Clang.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
repo=${BLOOD_SYNINDU_REPO:-theaathish/blood-synindu}
ir_dir=${BLOOD_IR_DIR:-"$root/ir-macos-x64"}
out_dir=${BLOOD_TOOLCHAIN_DIR:-"$root/toolchain"}

if [ "$(uname -sm)" != "Darwin x86_64" ]; then
  echo "this bootstrap is for Darwin x86_64, got $(uname -sm)" >&2
  exit 1
fi

command -v clang >/dev/null
command -v gh >/dev/null

mkdir -p "$ir_dir" "$out_dir"

if [ ! -f "$ir_dir/blood/bootstrap.sh" ]; then
  run_id=${BLOOD_IR_RUN_ID:-}
  if [ -z "$run_id" ]; then
    run_id=$(gh run list -R "$repo" --workflow emit-macos-x64-ir.yml --status success --limit 1 --json databaseId --jq '.[0].databaseId')
  fi
  if [ -z "$run_id" ] || [ "$run_id" = "null" ]; then
    echo "no successful emit-macos-x64-ir run found in $repo" >&2
    exit 1
  fi
  rm -rf "$ir_dir"
  mkdir -p "$ir_dir"
  gh run download "$run_id" -R "$repo" -n macos-x64-compiler-ir -D "$ir_dir"
fi

test -f "$ir_dir/blood/MANIFEST.txt"
test -f "$ir_dir/blood/bootstrap.sh"
grep -qx 'target: x86_64-apple-darwin' "$ir_dir/blood/MANIFEST.txt"

export CC=${CC:-clang}
export JOBS=${JOBS:-$(sysctl -n hw.ncpu)}
(cd "$ir_dir/blood" && sh bootstrap.sh)
test -x "$ir_dir/blood/blood0"
cp "$ir_dir/blood/blood0" "$out_dir/blood0"
chmod +x "$out_dir/blood0"
"$out_dir/blood0" --version
printf 'blood0: %s\n' "$out_dir/blood0"
