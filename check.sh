#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
checker=${ANTT:-../antt/target/release/antt}
case ${1:-} in
    ""|--mathlib) ;;
    *) echo "usage: ./check.sh [--mathlib]" >&2; exit 2 ;;
esac

"$checker" check --no-cache src
"$checker" check --no-cache examples/src

# Check a complete external client before asking the checker to reject
# plausible mistakes. Keep the relative mounts identical to those in examples.
work=$(mktemp -d .negative.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
cp -R examples/src examples/antt-project.json "$work/"
"$checker" check "$work/src"
reject() {
    local file=$1 edit=$2 goal=$3 status=0
    sed "$edit" "examples/src/$file.antt" > "$work/src/$file.antt"
    if cmp -s "examples/src/$file.antt" "$work/src/$file.antt"; then
        echo "mutation did not apply for $goal" >&2
        exit 1
    fi
    "$checker" check "$work/src" > "$work/log" 2>&1 || status=$?
    if (( status == 0 )); then
        echo "unexpected success for $goal" >&2
        exit 1
    fi
    if (( status != 1 )) || ! grep -F "TypeMismatch: in \`$goal\`:" "$work/log" > /dev/null; then
        cat "$work/log" >&2
        exit 1
    fi
    echo "Rejected $goal as expected"
    cp "examples/src/$file.antt" "$work/src/$file.antt"
}
reject Coin 's/≡ 3$/≡ 4/' first_heads
reject Walk 's/entry false true = 1/entry false true = 2/' transition_count
reject Shards 's/j ≡ 2 + i/j ≡ 5 + i/' local_to_global
reject Shards 's/≃ Fin 0$/≃ Fin 1/' masked
reject Coupling 's/≡ 49$/≡ 52/' same_history
reject Schedule 's/(attempt 1) (attempt 1) t 2 2 true true/(attempt 1) (λ b x. attempt 1 b 0) t 2 2 true true/' scheduled_count
reject Schedule 's/repeat local_step n b/repeat local_step m b/' same_seeds
"$checker" check --no-cache "$work/src"

if [[ ${1:-} == --mathlib ]]; then
    "$checker" check -j 4 mathlib/src
fi
