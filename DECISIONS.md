# Architecture Decisions (`Scientia-finita/proofs`)

## 1. Pure Constructive `Lean 4` (`v4.36.0`) With Zero `Classical.choice`

Every theorem in `Finitum.*` is proved constructively over exact finitary types (`Nat`, `Int`, `Fin n`, `BitVec w`). `Finitum/AxiomAudit.lean` runs `#guard_msgs in #print axioms` on all 55 exported theorems at compile time, guaranteeing that any accidental introduction of `sorryAx` or `Classical.choice` breaks `lake build` immediately.

## 2. Zero External Package Dependencies for Sub-10-Second Verification

`lakefile.toml` depends only on the Lean 4.36.0 core and standard library. A clean clone builds all 7 modules and the `finitum-proofs` certificate exporter in ~9 seconds without downloading multi-gigabyte external caches.
