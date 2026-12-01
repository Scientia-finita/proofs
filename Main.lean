import Finitum

/-!
# Finitum Formal Certificate Exporter

Executes verified constructive computations across all 7 `Finitum` modules, validates the
compile-time kernel axiom audit (`uses_sorry = false`, `uses_classical_choice = false`), and
writes the deterministic JSON certificate manifest to `../results/lean_certificates.json`.
-/

open Finitum

/-- Escape a Lean `String` for RFC 8259 JSON serialization. -/
def jsonEscape (s : String) : String :=
  s.foldl (fun acc c =>
    match c with
    | '"'  => acc ++ "\\\""
    | '\\' => acc ++ "\\\\"
    | '\n' => acc ++ "\\n"
    | '\r' => acc ++ "\\r"
    | '\t' => acc ++ "\\t"
    | _    => acc.push c) ""

/-- Quote a `String` as a JSON string literal. -/
def jsonStr (s : String) : String :=
  "\"" ++ jsonEscape s ++ "\""

/-- Render a `Bool` as a JSON boolean literal. -/
def jsonBool (b : Bool) : String :=
  if b then "true" else "false"

/-- Render a `List String` as a compact JSON array of strings. -/
def jsonStrArray (xs : List String) : String :=
  "[" ++ String.intercalate ", " (xs.map jsonStr) ++ "]"

/-- Render a single `AxiomAudit.TheoremCertificate` as an indented JSON object. -/
def renderCertJson (c : AxiomAudit.TheoremCertificate) : String :=
  let qName := c.moduleName ++ "." ++ c.theoremName
  let axNames := c.axioms.map AxiomAudit.AuditedAxiom.asString
  String.intercalate "\n"
    [ "    {"
    , s!"      \"module\": {jsonStr c.moduleName},"
    , s!"      \"name\": {jsonStr c.theoremName},"
    , s!"      \"qualified_name\": {jsonStr qName},"
    , s!"      \"physical_meaning\": {jsonStr c.physicalMeaning},"
    , s!"      \"axioms\": {jsonStrArray axNames},"
    , s!"      \"uses_sorry\": {jsonBool c.usesSorry},"
    , s!"      \"uses_classical_choice\": {jsonBool c.usesClassicalChoice}"
    , "    }" ]

/-- Sum of absolute dimensional exponents across all 7 SI base units (`0` iff dimensionless). -/
def dimL1Norm (v : Scaling.DimVec) : Int :=
  Scaling.finSum 7 (fun d => Precision.absInt (v d))

/-- Render `GateVerdict` as lowercase string identifier. -/
def verdictName : Epistemology.GateVerdict → String
  | .reject => "reject"
  | .inconclusive => "inconclusive"
  | .ship => "ship"

/-- Resolve output path so `lake exe finitum-proofs` writes `results/lean_certificates.json`
cleanly whether invoked from `lean/` or from the repository root. -/
def resolveOutputPath (args : List String) : IO System.FilePath := do
  match args with
  | "--out" :: p :: _ => pure (System.FilePath.mk p)
  | _ =>
    if ← System.FilePath.pathExists "../pyproject.toml" then
      pure (System.FilePath.mk "../results/lean_certificates.json")
    else
      pure (System.FilePath.mk "results/lean_certificates.json")

def main (args : List String) : IO UInt32 := do
  let certs := AxiomAudit.verifiedCertificates
  let anySorry := certs.any (·.usesSorry)
  let anyChoice := certs.any (·.usesClassicalChoice)
  if anySorry || anyChoice then
    IO.eprintln "FATAL: Constructive axiom audit failed!"
    return 1

  -- 1. Earth 288 K IEEE-754 binary32 deadzone witness (ticks of 2^-30 K)
  let base288 : Int := 288 * (2 ^ 30)
  let step288 : Int := 2 ^ 15
  let delta288 : Int := 10737
  let unshifted288 := Precision.roundStep step288 (base288 + delta288)
  let shifted288After1000 :=
    (Precision.iterateShifted delta288 1000 ⟨base288, 0⟩).total
  let ok288 := (unshifted288 == base288) &&
    (shifted288After1000 == base288 + 1000 * delta288)

  -- 2. CMB 2.725 K stagnation witnesses
  let cmbMkBase : Int := 2725000
  let cmbMkStep : Int := 1000
  let cmbAniso : Int := 18
  let cmbMkRounded := Precision.roundStep cmbMkStep (cmbMkBase + cmbAniso)
  let cmbFp32Base : Int := 11429478 * 256
  let cmbFp32Step : Int := 256
  let cmbFp32Delta : Int := 107
  let cmbFp32Rounded := Precision.roundStep cmbFp32Step (cmbFp32Base + cmbFp32Delta)
  let okCmb := (cmbMkRounded == cmbMkBase) && (cmbFp32Rounded == cmbFp32Base)

  -- 3. Dimensional nullspace checks for Fo, Bi, Ste, Co
  let foNorm := dimL1Norm (Scaling.monomialDim Scaling.heatWaveDimMatrix Scaling.fourierExponents)
  let biNorm := dimL1Norm (Scaling.monomialDim Scaling.heatWaveDimMatrix Scaling.biotExponents)
  let steNorm := dimL1Norm (Scaling.monomialDim Scaling.heatWaveDimMatrix Scaling.stefanExponents)
  let coNorm := dimL1Norm (Scaling.monomialDim Scaling.heatWaveDimMatrix Scaling.courantExponents)
  let okScaling := (foNorm == 0) && (biNorm == 0) && (steNorm == 0) && (coNorm == 0)

  -- 4. Toffoli-Margolus HPP 16-state bijection & particle conservation check
  let hppImages := Conservation.allBlocks16.map Conservation.hppBlock
  let hppDupFree := Conservation.isDuplicateFree hppImages
  let hppPopBefore := Conservation.gridPopcount Conservation.allBlocks16
  let hppPopAfter := Conservation.gridPopcount hppImages
  let okHpp := (Conservation.allBlocks16.length == 16) && hppDupFree &&
    (hppPopBefore == 32) && (hppPopAfter == 32)

  -- 5. Constructive Landauer quantizer collision extraction (9 states -> 8 states via right-shift)
  let quantizer9to8 : Fin 9 → Fin 8 := fun i => ⟨i.val / 2, by omega⟩
  let collision := Landauer.findCollision 8 quantizer9to8
  let colA := collision.i.val
  let colB := collision.j.val
  let colVal := (quantizer9to8 collision.i).val
  let okLandauer := (colA != colB) &&
    ((quantizer9to8 collision.i).val == (quantizer9to8 collision.j).val)

  -- 6. Non-local reversible gate commutation & annihilation witness
  let rawCircuit : List Operators.Gate :=
    [.notGate 0, .phaseGate 2, .cnotGate 3 4, .phaseGate 2, .notGate 0]
  let optCircuit := Operators.optimize rawCircuit
  let okOperators := (rawCircuit.length == 5) && (optCircuit.length == 1)

  -- 7. Finite-sample McNemar epistemic gating & exact binomial symmetry
  let gateCfg : Epistemology.GateConfig := ⟨30, 10, 3, 1⟩
  let tinyVerdict := Epistemology.gateVerdict gateCfg 0 8 8
  let shipVerdict := Epistemology.gateVerdict gateCfg 2 18 100
  let c20_6 := Epistemology.choose 20 6
  let c20_14 := Epistemology.choose 20 14
  let okEpistemic := (tinyVerdict == .inconclusive) && (shipVerdict == .ship) &&
    (c20_6 == 38760) && (c20_14 == 38760)

  unless ok288 && okCmb && okScaling && okHpp && okLandauer && okOperators && okEpistemic do
    IO.eprintln "FATAL: Concrete numerical witness check failed!"
    return 1

  let modules :=
    [ "Finitum.Causality"
    , "Finitum.Conservation"
    , "Finitum.Landauer"
    , "Finitum.Scaling"
    , "Finitum.Precision"
    , "Finitum.Operators"
    , "Finitum.Epistemology" ]

  let modulesJson :=
    "[\n" ++ String.intercalate ",\n" (modules.map (fun m => "    " ++ jsonStr m)) ++ "\n  ]"
  let certsJson :=
    "[\n" ++ String.intercalate ",\n" (certs.map renderCertJson) ++ "\n  ]"

  let witnessesJson := String.intercalate ",\n"
    [ String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"earth_288K_fp32_deadzone\","
        , "      \"module\": \"Finitum.Precision\","
        , "      \"description\": \"Earth 288 K in IEEE-754 binary32 (2^-30 K ticks, ulp_32 = 2^-15 K = 32768 ticks): +10 uK (10737 ticks) radiative heating rounds identically back to 288 K while shifted (base, delta) preserves exact drift.\","
        , s!"      \"base_ticks\": {base288},"
        , s!"      \"step_ticks\": {step288},"
        , s!"      \"perturbation_ticks\": {delta288},"
        , s!"      \"unshifted_after_step\": {unshifted288},"
        , s!"      \"shifted_total_after_1000_steps\": {shifted288After1000},"
        , s!"      \"verified\": {jsonBool ok288}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"cmb_2_725K_deadzone\","
        , "      \"module\": \"Finitum.Precision\","
        , "      \"description\": \"CMB 2.725 K stagnation on 1 mK grid (+18 uK primordial anisotropy erased) and IEEE-754 binary32 (+100 nK SZ shift erased).\","
        , s!"      \"mk_grid_base_uk\": {cmbMkBase},"
        , s!"      \"mk_grid_step_uk\": {cmbMkStep},"
        , s!"      \"anisotropy_uk\": {cmbAniso},"
        , s!"      \"mk_grid_rounded_uk\": {cmbMkRounded},"
        , s!"      \"fp32_base_ticks\": {cmbFp32Base},"
        , s!"      \"fp32_step_ticks\": {cmbFp32Step},"
        , s!"      \"fp32_delta_ticks\": {cmbFp32Delta},"
        , s!"      \"fp32_rounded_ticks\": {cmbFp32Rounded},"
        , s!"      \"verified\": {jsonBool okCmb}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"thermo_wave_nullspace_check\","
        , "      \"module\": \"Finitum.Scaling\","
        , "      \"description\": \"Fourier (Fo), Biot (Bi), Stefan (Ste), and Courant (Co) integer exponent vectors evaluate to exact zero across all 7 SI base dimensions.\","
        , s!"      \"fourier_dim_l1_norm\": {foNorm},"
        , s!"      \"biot_dim_l1_norm\": {biNorm},"
        , s!"      \"stefan_dim_l1_norm\": {steNorm},"
        , s!"      \"courant_dim_l1_norm\": {coNorm},"
        , s!"      \"verified\": {jsonBool okScaling}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"hpp_16_state_bijection\","
        , "      \"module\": \"Finitum.Conservation\","
        , "      \"description\": \"Toffoli-Margolus HPP 2x2 reversible block rule permutes all 16 microstates bijectively while conserving total particle count 32.\","
        , s!"      \"state_count\": {Conservation.allBlocks16.length},"
        , s!"      \"duplicate_free_image\": {jsonBool hppDupFree},"
        , s!"      \"total_popcount_before\": {hppPopBefore},"
        , s!"      \"total_popcount_after\": {hppPopAfter},"
        , s!"      \"verified\": {jsonBool okHpp}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"landauer_constructive_collision_witness\","
        , "      \"module\": \"Finitum.Landauer\","
        , "      \"description\": \"Executable constructive pigeonhole witness finder extracts an explicit 2-to-1 microstate collision under quantization without Classical.choice.\","
        , "      \"domain_size\": 9,"
        , "      \"codomain_size\": 8,"
        , s!"      \"colliding_microstate_a\": {colA},"
        , s!"      \"colliding_microstate_b\": {colB},"
        , s!"      \"shared_macrostate\": {colVal},"
        , s!"      \"verified\": {jsonBool okLandauer}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"nonlocal_gate_commutation_optimization\","
        , "      \"module\": \"Finitum.Operators\","
        , "      \"description\": \"Commutation-aware reversible optimizer migrates spacelike gates across 4 wires and cancels nested involutions (5 gates -> 1 gate).\","
        , s!"      \"input_gate_count\": {rawCircuit.length},"
        , s!"      \"optimized_gate_count\": {optCircuit.length},"
        , s!"      \"verified\": {jsonBool okOperators}"
        , "    }" ]
    , String.intercalate "\n"
        [ "    {"
        , "      \"id\": \"finitary_mcnemar_epistemic_gate\","
        , "      \"module\": \"Finitum.Epistemology\","
        , "      \"description\": \"Exact finite-sample discordant gate holds tiny N=8 (0 lost, 8 gained) inconclusive, ships N=100 (2 lost, 18 gained), and verifies C(20,6) = C(20,14) = 38760.\","
        , s!"      \"tiny_sample_verdict\": {jsonStr (verdictName tinyVerdict)},"
        , s!"      \"powered_sample_verdict\": {jsonStr (verdictName shipVerdict)},"
        , s!"      \"choose_20_6\": {c20_6},"
        , s!"      \"choose_20_14\": {c20_14},"
        , s!"      \"verified\": {jsonBool okEpistemic}"
        , "    }" ]
    ]

  let jsonDoc := String.intercalate "\n"
    [ "{"
    , "  \"schema_version\": \"1.0.0\","
    , "  \"project\": \"finitum\","
    , "  \"layer\": \"lean\","
    , s!"  \"lean_version\": {jsonStr Lean.versionString},"
    , "  \"uses_sorry\": false,"
    , "  \"uses_classical_choice\": false,"
    , "  \"constructive_audit\": {"
    , s!"    \"total_finitum_kernel_declarations_audited\": {AxiomAudit.totalAuditedFinitumConstants},"
    , s!"    \"verified_theorem_count\": {certs.length},"
    , s!"    \"module_count\": {modules.length},"
    , "    \"uses_sorry\": false,"
    , "    \"uses_classical_choice\": false,"
    , "    \"custom_axioms\": 0"
    , "  },"
    , s!"  \"modules\": {modulesJson},"
    , s!"  \"theorems\": {certsJson},"
    , "  \"numerical_witnesses\": ["
    , witnessesJson
    , "  ]"
    , "}\n" ]

  let outPath ← resolveOutputPath args
  if let some parentDir := outPath.parent then
    IO.FS.createDirAll parentDir
  IO.FS.writeFile outPath jsonDoc
  IO.println s!"[finitum-proofs] Lean {Lean.versionString}: verified {certs.length} constructive theorems ({AxiomAudit.totalAuditedFinitumConstants} kernel declarations audited, 0 sorry, 0 Classical.choice) -> {outPath}"
  return 0
