# proofs · *Constructive Physics & Epistemology in Lean 4*

[![ci](https://github.com/Scientia-finita/proofs/actions/workflows/ci.yml/badge.svg)](https://github.com/Scientia-finita/proofs/actions/workflows/ci.yml)

**Part of [Scientia Finita](https://github.com/Scientia-finita)** · **Certificate manifest:** [`results/lean_certificates.json`](results/lean_certificates.json) · **Author:** [Zuhal Karadavut](https://zuhalsicimkaradavut.com)

### Why This Repository Exists

Paper proofs routinely assume infinite decimal precision, infinite sample limits, and non-constructive existence axioms (`Classical.choice`) while overlooking where real computers silently break the assumptions.

This repository formalizes the mathematical spine of **Scientia Finita** in **`Lean 4` (`v4.36.0`)** with:
- **`55` machine-checked theorems** across 7 physical and statistical modules,
- **`0` `sorry` / `admit` / custom `axiom` declarations**,
- **`0` uses of `Classical.choice`** (enforced at compile time via `#guard_msgs in #print axioms` inside [`Finitum/AxiomAudit.lean`](Finitum/AxiomAudit.lean)),
- **Cold compile time under `10 seconds`** (`lake build`, zero external network dependencies).

---

### Reproduce in 10 Seconds

```sh
lake build
lake exe finitum-proofs
```

---

### Seven Everyday Truths, Machine-Checked (`55` Theorems)

| Module | Plain-Language Truth Proved | Theorems |
| :--- | :--- | ---: |
| [`Finitum/Causality.lean`](Finitum/Causality.lean) | **Nothing outruns its neighbours:** in any radius-1 update rule, flipping a cell at $x_0$ cannot affect any site beyond $[x_0 - t, x_0 + t]$ after $t$ steps; Rule 30 saturates exact speed $c = 1$ on its left-sensitive edge. | **7** |
| [`Finitum/Conservation.lean`](Finitum/Conservation.lean) | **Reversible rules never lose a bit:** second-order cellular automata and 2D Toffoli-Margolus `HPP` lattice gases invert every step bijectively while conserving exact particle count and vector momentum. | **10** |
| [`Finitum/Landauer.lean`](Finitum/Landauer.lean) | **Compressing states forces collisions, and cooling stays bounded:** any map from more states to fewer states (`b1 -> b2 < b1` bits) constructively exhibits colliding inputs (Landauer erasure), and stable Robin/heat stencils obey the discrete maximum principle (`min <= T_next <= max`). | **7** |
| [`Finitum/Scaling.lean`](Finitum/Scaling.lean) | **Nature cares about ratios, not human units:** any monomial in the integer nullspace $D \cdot e = 0$ of the SI dimensional matrix (Fourier $\text{Fo}$, Biot $\text{Bi}$, Stefan $\text{Ste}$, Courant $\text{Co}$) is strictly invariant under unit rescaling. | **7** |
| [`Finitum/Precision.lean`](Finitum/Precision.lean) | **Why `float32` forgets a gentle breeze, and how defect correction heals it:** round-to-nearest-even collapses $B + \delta \mapsto B$ whenever $2|\delta| < \text{ulp}(B)$ (verified on $288\text{ K}$ Earth air and $2.725\text{ K}$ cosmic background), whereas shifted coordinates and iterative defect correction contract residuals geometrically ($|r_k| q^k \le |r_0| p^k$). | **9** |
| [`Finitum/Operators.lean`](Finitum/Operators.lean) | **Cancelling self-inverse gates across commuting wires is exact:** commutation-aware pre-synthesis gate cancellation preserves exact operator semantics and never increases circuit length. | **7** |
| [`Finitum/Epistemology.lean`](Finitum/Epistemology.lean) | **Tiny or zero-difference benchmarks cannot prove safety:** underpowered samples (`total < minSamples`) and zero-discordance runs never emit `.ship`, loss verdicts are monotone, and exact binomial tails obey Pascal symmetry without Gaussian approximations. | **8** |
