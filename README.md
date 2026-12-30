# AnTT Probability

Exact finite probability for [AnTT](https://github.com/anthropics/rattle/tree/main/antt).
Use it to count a sampler's outcomes, prove a Markov transition preserves a
target distribution, and connect the two statements.

## Try it

Start with [two biased coins](examples/src/Coin.antt). Each comes up heads
with probability 1/3. Of the nine equally weighted outcomes, five have at
least one head. Three of those five have heads on the first coin. AnTT
checks the answer 3/5 by reduction, including the proof that the event
being conditioned on has positive mass.

The [two-state walk](examples/src/Walk.antt) takes the next step. A single
uniform draw from four values implements rows (3, 1) and (2, 2). The client
proves the sampler and matrix agree for **every input mass and output
score**, checks detailed balance at weights (2, 1), and transfers
stationarity back to the sampler. No trajectory sampling is needed.

### Build and check

With Git, Bash, a C toolchain and Rust via rustup, run in an empty directory.

```sh
git clone --depth=1 https://github.com/PeaBrane/antt-probability.git
git init upstream
git -C upstream fetch --depth=1 https://github.com/anthropics/rattle.git 3237c1496bb7566637d2bacf51c67d8c984d4e56
git -C upstream checkout --detach FETCH_HEAD
ln -s upstream/antt antt
(cd upstream/antt && cargo build --locked --release -p antt)
./antt-probability/check.sh
```

The script checks the library with a cold proof cache, checks the examples
as a separate project, then requires seven wrong claims to fail at their
named proofs and rechecks the restored client. Set `ANTT` to the absolute path of an existing checker to
reuse it. Run `./antt-probability/check.sh --mathlib` to also check the
optional [rational probability adapter](mathlib/src/Lib.antt).

### Use from another project

Place `demo/` next to `antt/` and `antt-probability/`. Save this as
`demo/antt-project.json`.

```json
{
  "name": "Demo",
  "mounts": {
    "Probability": "../antt-probability",
    "std": "../antt/lib",
    "native": "../antt/lib/native"
  },
  "native-extensions": ["nat"]
}
```

Save this as `demo/src/Lib.antt` and run `antt/target/release/antt check demo/src`.

```text
from Probability.Distribution use count
from Probability.Rand use threshold
from std.Path use refl, ◌≡◌

pub accepted : count (threshold 3 4 omega) (λ x. x) ≡ 3
accepted = refl
```

For a Rattle build, put this checkout under `rattle/pilot/probability`
in the pinned upstream tree. The [Bazel target](BUILD.bazel) exposes
`//pilot/probability:probability`. Add
`libraries = {"//pilot/probability:probability": "Probability"}` to the
client's `rattle_logic` and point the binary's `logic` at that target.
See the [Peapods CMR client](https://github.com/PeaBrane/peapods/tree/main/experiments/rattle/cmr)
for a multi-temperature cycle.

## Choosing a module

| Goal | Where to start |
| --- | --- |
| Build exact distributions | [Distribution](src/Distribution.antt) has point masses, uniform draws, weighted coins, map, bind, products, likelihood reweighting and conditioning. |
| Pick by integer weight | [Buckets](src/Buckets.antt) counts the tickets selecting each index. [Shards](examples/src/Shards.antt) connects a local lookup to a flat one. |
| Model a program consuming random words | [Rand](src/Rand.antt) counts threshold draws and finite tapes. [Draw](examples/src/Draw.antt) covers early return and a saturated cutoff. |
| Compare two approximations | [Coupling](src/Coupling.antt) counts shared words on which two decisions differ and bounds the effect of adaptive steps. |
| Interleave two independent lanes | [Schedule](src/Schedule.antt) handles private deterministic streams and a shared uniform tape. |
| Change the order of draws | [Decisions](src/Decisions.antt) relates adaptive consumption of fresh coordinates to eager draws. [Deferred](examples/src/Deferred.antt) supplies a client. |
| Connect an implementation to a matrix | [Finite](src/Finite.antt) defines sums, sampler duality, independent products and composition. [Uniform](src/Uniform.antt) counts tapes. [Boolean](src/Boolean.antt) supplies a two-state space. |
| Verify a schedule | [Markov](src/Markov.antt) derives stationarity from row totals and detailed balance, then composes stationary steps in order. |
| Prove Metropolis and exchange laws | [Metropolis](src/Metropolis.antt) handles involutions and bounded acceptance counts. See the [example](examples/src/Metropolis.antt). |

## Replay, equal laws and approximate laws

[Two replicas](examples/src/Schedule.antt) can run in either order.
With fixed quotas and private deterministic generators, interleaving
preserves both final states, including generator states. With a shared
tape of independent uniform words, a policy that sees current states
and quotas before each draw preserves the joint law. It can change the
outcome for a fixed tape. The example gives a four-word counterexample.

[Two spin tables](examples/src/Coupling.antt) differ by one ticket out of
eight. Among 64 two-step tapes, 49 agree at every decision. The two final
up counts are 40 and 48. The gap is eight even though fifteen histories
diverge at some point. For the same initial state and update, if the
**effective** cutoff gap is at most k at every state, `adaptive_event`
bounds the final event-count gap by dⁿ − max(d − k, 0)ⁿ. Divide by dⁿ for
the probability bound on fresh independent uniform draws. `clip_gap`
lets callers use a raw gap bound. These finite-horizon results imply
neither equilibrium nor a distribution for a concrete generator.

## One ticket across shards

For weights `[1, 4] ++ [2, 0, 1]`, the second shard starts at global
ticket 5 and global index 2. Global ticket 7 becomes local ticket 2.
The first cumulative weight strictly above 2 is 3, so the local index
is 2 and the global index is 4. The zero weight gets no tickets.

Prove `Selected` against the original weights. Then `exact_mass` pairs
the tickets selecting index i with the integers below its weight. With
a positive total and a uniform ticket this gives its exact probability.
`shard_agrees` proves equality of the selected indices for each ticket
in the shard, assuming preserved order, identical integer weights and
the same draw. A fresh local draw would require a different argument.

## Semantics and trust

- A `Dist A d` scores natural-valued observables with total mass `d > 0`.
  The expectation of `f` is `p.sum f / d`. A bind uses a common denominator
  for its conditional rows. Conditioning requires a proof of positive mass.
- An unnormalized Markov step carries a common row count. To read the rows
  and state weights as probabilities, prove both denominators positive.
  An ordered cycle of reversible steps preserves the common target and can
  itself be nonreversible.
- The native library uses AnTT's native natural numbers and declares no
  axioms. The optional Mathlib project permits excluded middle and choice
  under its [own manifest](mathlib/antt-project.json). Its rational
  equalities translate the native counting results.
- Uniform independent words and freshness are hypotheses about the input.
  The proofs give no guarantee about a specific generator, floating-point
  implementation, compiler, convergence rate or mixing time.

Released under the [MIT license](LICENSE).
