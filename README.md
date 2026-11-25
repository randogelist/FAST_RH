# FAST_RH

**Goal:** Execute and independently verify the accelerated Lean Riemann Hypothesis proof candidate on authorized Netcup infrastructure.

Status: **PINNED_SOURCE / SETUP_PREPARED**. No Lean execution, authenticated Netcup receipt, successful runtime measurement, or verified RH theorem is claimed by this repository.

## Direct reproduction exception

User-authorized project-specific exception: reproduce an existing shortened candidate directly, rather than deriving a new B-tier Spine and allocating a bridge per Leaner. The exact provider is retained for execution/evidence safeguards; this exception is not permission for assistant-local Lean/Lake, GitHub-job compilation, implicit execution, or a weaker theorem audit. No worker reservation has been made.

Provider: [v1.4.1 @ 14c47a5967d75a67a14bf2d62ef1179f064c5136](https://github.com/randogelist/workflows-paradise/commit/14c47a5967d75a67a14bf2d62ef1179f064c5136).
Live patch notes observed at that revision: none.

## Exact upstream

The `upstream/RiemannGaussian` Git submodule pins [bbcc0615a14ece5e6dcc8f80714e7a1e1cdd77b6](https://github.com/dbsanfte/RiemannGaussian/tree/bbcc0615a14ece5e6dcc8f80714e7a1e1cdd77b6). The upstream project is Apache-2.0; original files and attribution remain in its checkout. This is a dependency reference, not a fork or a claim of authorship. The separate Alpöge archive and compiled artifact are downloaded directly from their respective sources; redistribution rights are not assumed.

Upstream reports 165,070 archive source modules and 31 local modules with an unconditional-looking RH endpoint. These counts and its successful audit are upstream reports, not FAST_RH receipts.

- Lean toolchain: `leanprover/lean4:v4.33.1`
- Compiled cache: Hugging Face dataset, immutable revision `9036e64326acf4acfae159b96664e9708445c1d1`
- Compressed archive SHA-256: `953bab5386a7849527a11960f80a2fab427c49c637d6e94cc75788dd8f40196b`
- Exact endpoint: `RiemannGaussian.AlpogeWindow.rh_of_principal_archived_geometry : RiemannHypothesis`
- Allowed transitive axioms: `propext`, `Classical.choice`, `Quot.sound`

See [UPSTREAM_LOCK.json](UPSTREAM_LOCK.json), [NETCUP.md](NETCUP.md), and [INDEX-WORTHY.txt](INDEX-WORTHY.txt).

## Benchmark

Separate cold downloads/extraction/dependency preparation from the warm proof verification. The target of <=300 seconds is experimental, not established. Record the complete warm verification wall time, including closure selection, local elaboration and upstream standalone kernel replay. Record peak memory, host resources, toolchain and exact hashes.

The upstream verifier deletes its temporary local .olean outputs on exit. First reproduce its unmodified behavior; a separately prepared retention-only variant can preserve local candidate outputs, but has not been tested on Netcup or certified as importable. A successful benchmark alone is not a final pass or a published binary.

CI templates are pinned transport/publication only and are not deployed or dispatched by this setup. Provider main has advanced to v1.5.0 with centralized CI; this project retains v1.4.1 until an explicit Sync Workflow. Do not dispatch the legacy local workflows while migration is pending. The independent Netcup manager, restricted execution adapter and runner access must be independently verified. Do not run the upstream GitHub workflow in FAST_RH.
