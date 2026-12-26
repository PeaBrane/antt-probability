#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
checker=${ANTT:-../antt/target/release/antt}
case ${1:-} in
    ""|--mathlib) ;;
    *) echo "usage: ./check.sh [--mathlib]" >&2; exit 2 ;;
esac

"$checker" check --no-cache src
"$checker" check examples/src

# Check a complete external client before asking the checker to reject two
# plausible mistakes. Keep the relative mounts identical to those in examples.
work=$(mktemp -d .negative.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
cp -R examples/src examples/antt-project.json "$work/"
"$checker" check "$work/src"
reject() {
    local file=$1 edit=$2 goal=$3
    sed "$edit" "examples/src/$file.antt" > "$work/src/$file.antt"
    if "$checker" check "$work/src" > "$work/log" 2>&1; then
        echo "unexpected success for $goal" >&2
        exit 1
    fi
    if ! grep -F "$goal" "$work/log" > /dev/null; then
        cat "$work/log" >&2
        exit 1
    fi
    echo "Rejected $goal as expected"
    cp "examples/src/$file.antt" "$work/src/$file.antt"
}
reject Coin 's/≡ 3$/≡ 4/' first_heads
reject Walk 's/entry false true = 1/entry false true = 2/' transition_count

if [[ ${1:-} == --mathlib ]]; then
    "$checker" check -j 4 mathlib/src
fi
