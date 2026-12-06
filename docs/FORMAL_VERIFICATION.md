# MoonSeal ML-DSA-65 verifier: formal verification report

| Field | Value |
|---|---|
| Subject | `tools/mldsa-onchain` (MoonSeal on-chain ML-DSA-65 / FIPS 204 verifier for Solana) |
| Repository and commit | `Galmanus/moonseal`, `main` at `250e4da9a1339229fce9e07d79d8fd5833ce3c20` |
| Tool | Harmonic Aristotle, `aristotlelib 3.5.0` (CLI), run on 2026-12-06 |
| Aristotle project | `6c4f7983-e5c9-4055-85c3-94ed5e2d9080` (`moonseal-mldsa65-bounds`) |
| Aristotle task | `da10a422-ea48-4b47-a452-2bd87f283548` |
| Final task status | `OUT_OF_BUDGET` (`OUT_OF_CREDITS`) |
| Outcome | 3 properties proved (all three "unchecked", see section 6), 1 unresolved, 0 refuted |
| Report written | 2026-12-06 (America/Sao_Paulo, UTC-3) |

**Read this first.** Aristotle ended the run because the credit balance reached zero, before it finished and before it checked its own results. The three "proved" results are therefore reported by Aristotle as `PROVED (unchecked)`. The files delivered by Aristotle contain the specifications (the exact statements) but not the proofs. This report states what Aristotle reports and what the delivered files contain. It does not claim more. Nothing here has been independently re-checked in Lean.

## 1. What we did with Aristotle

All times are 2026-12-06. UTC is the time the Aristotle API reports. America/Sao_Paulo (BRT) is UTC-3.

| UTC | BRT | Event | Source |
|---|---|---|---|
| 12:18:38 | 09:18 | Project created and 3 files uploaded (`Cargo.toml`, `src/lib.rs`, `src/mldsa65.rs`). Prompt: properties P1 to P4 (see below). | `run/run.log`, `cli-snapshots/project-show.txt`, `prompts/P1-P4-submitted.md` |
| 12:23:37 | 09:23 | Aristotle asked a scope question: verify only the supplied code, or also the third-party libraries (sha3, sha2, solana-account-info, solana-msg, solana-sha256-hasher)? | `cli-snapshots/questions.json` |
| 12:24:16 | 09:24 | Question answered: "Supplied code only (faster and cheaper)". | `cli-snapshots/questions.json` |
| 12:38 | 09:38 | Aristotle created the four properties P1 to P4 in its property table. | `cli-snapshots/properties.json` (`created_at`) |
| 14:16:12 to 14:16:17 | 11:16 | P1 (`decode_z_spec`), P2 (`hint_unpack_spec`) and P3 (`decoding_no_overflow_spec`) recorded as proved. | `cli-snapshots/properties.json` (`last_updated`) |
| 14:53:43 | 11:53 | Task ended `OUT_OF_BUDGET`: "This run stopped because your organization does not have enough Credits left." P4 left unresolved. | `cli-snapshots/project-show.txt` |

Elapsed time of the task (start 12:18:42 UTC, end 14:53:43 UTC): 2 hours 35 minutes. It ran while the Vineland run (a separate project) was also running.

**Code submitted.** Three files: `Cargo.toml`, `src/lib.rs` (on-chain wrapper) and `src/mldsa65.rs` (verifier). They are byte-identical to `tools/mldsa-onchain/Cargo.toml`, `src/lib.rs` and `src/mldsa65.rs` in `Galmanus/moonseal` at commit `250e4da` (verified by `diff`). SHA-256 of the submitted files:

```
29fdcc102b06619a2ee3b183ea07dd9a1a5d1d3f9f982d31e410bead9b9f1ec5  src/lib.rs
89234177fe4699baadb757058b39e6aef5c1702a63cc1c91d55475543c813d69  src/mldsa65.rs
```

**Properties requested** (full text in `docs/formal/prompts/P1-P4-submitted.md`). Constants given: Q = 8380417, N = 256, K = 6, L = 5, GAMMA1 = 2^19, BETA = 196, OMEGA = 55, CT_LEN = 48, SIG_LEN = 3309.

- P1: `decode_z` returns true if and only if every one of the 256 unpacked 20-bit values `v` satisfies `BETA < v < 2*GAMMA1 - BETA` (equivalently the decoded `z = GAMMA1 - v` has infinity norm below `GAMMA1 - BETA`), and on true each output coefficient equals `(GAMMA1 - v) mod Q` and lies in `[0, Q)`.
- P2: `hint_unpack` returns true if and only if the encoding is well formed per FIPS 204 Algorithm 21, and on true at most `OMEGA = 55` hint bits are set.
- P3: no arithmetic overflow, wraparound or out-of-bounds index in `unpack`, `decode_z`, `hint_unpack` and `use_hint` for their documented inputs.
- P4: the staged `IX_PREP` instruction in `src/lib.rs` rejects exactly when `decode_z` fails for some `i` in `0..L` or `hint_unpack` fails, the same conditions under which the monolithic `mldsa65::verify` returns false before computing the hash.

**What Aristotle produced.** Lean 4 specification files (statements, not proofs) listed in section 9, a table of four properties with statuses, and a free-text description for each property. No counterexample was produced for any property.

**Outcome counts** (from `aristotle show` and `aristotle properties`): proved 0 and unchecked 3 (the three proved properties count as "unchecked"), unresolved 1, refuted 0, in progress 0.

**Credits.** The run stopped with `OUT_OF_CREDITS`. At the time of writing `aristotle balance` reports 0 available credits (free 0, purchased 0) and a granted total of 1,500 credits. The 1,500-credit grant was consumed by this run and the Vineland run together. The CLI does not report a per-project split, so this report does not state one.

**What was not submitted.** A second request about the soundness of splitting one verification across several Solana transactions (called P5 in our notes) was drafted (`docs/formal/prompts/P5-draft-not-evidenced-as-submitted.md`). The Aristotle project has exactly one task, no property named after it, and no event in the CLI output that shows it was received. P5 is therefore not part of any result in this report and should be treated as not verified.

## 2. Summary table

Rust locations are in `tools/mldsa-onchain/src/` at commit `250e4da`, which is the code that was submitted.

| Property | Plain-English meaning | Status (Aristotle) | Lean name | Rust source |
|---|---|---|---|---|
| P1 | `decode_z` accepts a z polynomial exactly when all coefficients have absolute value below `GAMMA1 - BETA`, and writes `(GAMMA1 - v) mod Q` | PROVED (unchecked) | `Spec.decode_z_spec` | `mldsa65.rs:152` (`decode_z`), uses `mldsa65.rs:115` (`unpack`) |
| P2 | `hint_unpack` accepts exactly the well-formed FIPS 204 hint encodings, and an accepted hint has at most 55 ones | PROVED (unchecked) | `Spec.hint_unpack_spec` | `mldsa65.rs:131` |
| P3 | No panic, out-of-bounds index or integer wraparound in `unpack`, `decode_z`, `hint_unpack`, `use_hint` for their documented inputs; `use_hint` returns a value below 16 | PROVED (unchecked) | `Spec.decoding_no_overflow_spec` (conjunction of `unpack_spec`, `decode_z_spec`, `hint_unpack_spec`, `use_hint_spec`) | `mldsa65.rs:115`, `:152`, `:131`, `:212` |
| P4 | `IX_PREP` rejects exactly when `decode_z` or `hint_unpack` rejects, which are the early-reject conditions of `verify` | UNRESOLVED (out of budget) | none (no Lean statement was produced); property id `process.ix_prep_rejection_matches_verify` | `lib.rs:327` (`IX_PREP` arm of `process`) |
| Refuted | Any property with a counterexample | none | | |

## 3. Scope and method

**Tool.** Harmonic Aristotle, CLI `aristotlelib 3.5.0`. Aristotle reads the Rust crate, translates the functions it needs to its own Lean representation of Rust (the delivered contracts name the compiled function, for example `Mir.Core.Fn.«mldsa_onchain::mldsa65::decode_z»`), writes the contract, and attempts a proof. The Lean toolchain named in the delivered `Spec/BUILD.md` is `leanprover/lean4:v4.34.0` with Mathlib revision `5ed2965256430c3649e86755f9576b54eca72435` and Iris-Lean revision `391b22c69f63169c3b1c9dbb0ff736ebeef6514f`.

**What is code and what is model.**

- The code under verification is the real Rust in `src/mldsa65.rs`, referred to through Aristotle's generated function handles (`Spec/Rust/Core.lean`). The delivered files contain only the names and identifiers of these handles. The translated function bodies are not part of the delivery.
- The mathematical specification is in `Spec/Model.lean`. Its header says it is an "independent mathematical model ... written from FIPS 204 and the Rust source comments, independently of any generated code". It was written by Aristotle, not by us. A reviewer should read it against FIPS 204; we did not have it reviewed by a cryptographer.
- The contracts (`Spec/Decoding.lean`, `Spec/UseHint.lean`) state: for the real function, under stated preconditions, the call does not unwind and its result equals the model.

**Assumptions common to all three proved contracts** (taken from the statements):

- `S.globalsPlaced`: the program's global constants are placed in memory, which Aristotle describes as a startup fact.
- Slice lengths are at most `isize::MAX`, which is true of every Rust slice.
- Length preconditions on the inputs, stated per property in section 4.
- Memory is described with Aristotle's separation-logic vocabulary (`SepLogic/Public.lean`). Its header states: "Naming a function or writing a contract does not establish that the function satisfies that contract" and "A contract is proved privately against the client program". The proofs are private to Aristotle and are not delivered.

**Third-party code.** For P4, Aristotle asked whether to verify library code and was told "Supplied code only". The behaviour of `hashv`, `msg!`, `AccountInfo::try_borrow_mut_data` and the SHAKE functions would have been stated as explicit assumptions. P4 did not finish, so no such assumptions were delivered. P1 to P3 only involve `src/mldsa65.rs` code that does not call third-party crates.

**Files checked for `sorry` and axioms.** The delivered Lean files contain no `sorry`, no `axiom` declaration, no `admit` and no `native_decide`. They also contain no `theorem` or `lemma`: they are statements only.

## 4. Proved properties

All three have status `PROVED (unchecked)` in Aristotle. "Unchecked" is defined in section 6.

### 4.1 P1: `decode_z` (norm check)

Rust, `mldsa65.rs:152`:

```rust
pub fn decode_z(sig: &[u8], i: usize, out: &mut Poly) -> bool {
    unpack(&sig[CT_LEN + 640 * i..CT_LEN + 640 * (i + 1)], 20, out);
    for v in out.iter_mut() {
        let x = *v as u64;
        if x <= BETA || x >= 2 * GAMMA1 - BETA {
            return false;
        }
        *v = ((GAMMA1 + Q - x) % Q) as u32;
    }
    true
}
```

Lean statement (`Spec/Decoding.lean`, `decode_z_spec`):

```lean
def decode_z_spec : Property := fun S =>
  -- For any signature slice, polynomial index i and output array,
  ∀ (sig : S.Ptr) (q : Iris.Qp) (bytes : List UInt8) (i : Nat)
    (out : S.Ptr) (outv : List S.Value),
    -- PRECONDITIONS
    -- if every program global is placed (a startup fact),
    S.globalsPlaced →
    -- the slice is long enough for the i-th z polynomial,
    CT_LEN + 640 * (i + 1) ≤ bytes.length →
    -- its length is at most isize::MAX (true of every slice),
    bytes.length < 2 ^ 63 →
    -- and out has 256 entries,
    outv.length = 256 →
    -- given share q of the signature bytes
    (byteSlice S sig q bytes ∗
      -- and full ownership of out,
      S.pointsTo out (polyTy S) (S.tupleVal outv)) ⊢
    -- decode_z(sig, i, out) does not unwind; on normal return,
    S.call Mir.Core.Fn.«mldsa_onchain::mldsa65::decode_z»
      [(S.slicePtrVal sig bytes.length,
          S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::decode_z» 0),
       (S.intVal i, S.intTy false 8),
       (S.ptrVal out, S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::decode_z» 2)]
      (S.returns fun v => iprop(
        -- POSTCONDITIONS
        -- there is a boolean b such that
        ∃ b : Bool,
          -- the call returns b,
          ⌜v = S.boolVal b⌝ ∗
          -- b is true exactly when every unpacked value v
          -- satisfies BETA < v < 2*GAMMA1 - BETA,
          ⌜b = true ↔ ∀ w ∈ zPacked (bytesNat bytes) i, zCoeffOk w⌝ ∗
          -- equivalently |GAMMA1 - v| < GAMMA1 - BETA,
          ⌜b = true ↔ ∀ w ∈ zPacked (bytesNat bytes) i,
              |(GAMMA1 : Int) - w| < (GAMMA1 : Int) - BETA⌝ ∗
          -- the signature share comes back unchanged,
          byteSlice S sig q bytes ∗
          -- and if b, out holds (GAMMA1 + Q - v) % Q for
          -- each unpacked v, each value below Q;
          (if b then
            iprop(poly S out ((zPacked (bytesNat bytes) i).map decodeZOut) ∗
              ⌜∀ w ∈ (zPacked (bytesNat bytes) i).map decodeZOut, w < Q⌝)
          -- otherwise out holds some u32 values.
          else
            iprop(∃ ws : List Nat,
              ⌜ws.length = 256 ∧ ∀ w ∈ ws, w < 2 ^ 32⌝ ∗ poly S out ws))))
```

Definitions it relies on (`Spec/Model.lean`):

```lean

/-- `Q` : the prime modulus q = 8380417. -/
def Q : Nat := 8380417
/-- `N` : number of coefficients of a polynomial. -/
def N : Nat := 256
/-- `K` : number of rows of the matrix A (length of `h`, `w1`, `t1`). -/
def K : Nat := 6
/-- `L` : number of columns of the matrix A (length of `z`). -/
def L : Nat := 5
/-- `GAMMA1` = 2^19 : range of the coefficients of `z`. -/
def GAMMA1 : Nat := 2 ^ 19
/-- `GAMMA2` = (q-1)/32 = 261888 : low-order rounding range. -/
def GAMMA2 : Nat := (Q - 1) / 32
/-- `BETA` = tau * eta = 196. -/
def BETA : Nat := 196
/-- `OMEGA` = 55 : maximal number of ones in the hint `h`. -/
def OMEGA : Nat := 55
/-- `CT_LEN` = lambda/4 = 48 : byte length of the commitment hash c~. -/
def CT_LEN : Nat := 48

/-- The natural number whose little-endian base-256 digits are the given bytes:
`bytesToNat [b₀, b₁, …] = b₀ + 256 * b₁ + 256² * b₂ + …`. -/
def bytesToNat : List Nat → Nat
  | [] => 0
  | b :: bs => b + 256 * bytesToNat bs

/-- Model of Rust `unpack(src, bits, out)` (FIPS 204 SimpleBitUnpack): the 256 coefficients,
coefficient `j` being bits `[j*bits, (j+1)*bits)` of the little-endian bit string of `src`. -/
def unpackModel (src : List Nat) (bits : Nat) : List Nat :=
  (List.range N).map fun j => bytesToNat src / 2 ^ (j * bits) % 2 ^ bits

/-! ## `decode_z` -/

/-- Acceptance condition of `decode_z` on one packed 20-bit value `v`:
`BETA < v < 2*GAMMA1 - BETA` (equivalently `|GAMMA1 - v| < GAMMA1 - BETA`). -/
def zCoeffOk (v : Nat) : Prop := BETA < v ∧ v < 2 * GAMMA1 - BETA

instance : DecidablePred zCoeffOk := fun v =>
  inferInstanceAs (Decidable (BETA < v ∧ v < 2 * GAMMA1 - BETA))

/-- The 640-byte chunk `sig[CT_LEN + 640*i .. CT_LEN + 640*(i+1)]` holding the packed `z_i`. -/
def zChunk (sig : List Nat) (i : Nat) : List Nat :=
  (sig.drop (CT_LEN + 640 * i)).take 640

/-- The 256 packed 20-bit values of `z_i` in `sig`. -/
def zPacked (sig : List Nat) (i : Nat) : List Nat :=
  unpackModel (zChunk sig i) 20

/-- `decode_z(sig, i, out)` returns `true` exactly when all 256 unpacked 20-bit values of the
chunk of `z_i` satisfy `zCoeffOk`. -/
def decodeZAccepts (sig : List Nat) (i : Nat) : Bool :=
  (zPacked sig i).all fun v => decide (zCoeffOk v)

/-- Output coefficient written by `decode_z` for a packed value `v`: `z = GAMMA1 - v` mod q,
represented in `[0, q)` as `(GAMMA1 + Q - v) % Q`. -/
def decodeZOut (v : Nat) : Nat := (GAMMA1 + Q - v) % Q

/-- Full model of `decode_z`: `some out` (the 256 output coefficients) on acceptance,
`none` on rejection. -/
def decodeZModel (sig : List Nat) (i : Nat) : Option (List Nat) :=
  if decodeZAccepts sig i then some ((zPacked sig i).map decodeZOut) else none
```

Plain English. For any signature slice `sig` that is long enough for polynomial `i` (`CT_LEN + 640*(i+1) <= sig.len()`), calling `decode_z`:

1. does not panic;
2. returns true exactly when all 256 packed 20-bit values `v` in `sig[48 + 640*i .. 48 + 640*(i+1)]` satisfy `196 < v < 2^20 - 196`, which is the same as `|2^19 - v| < 2^19 - 196`, the FIPS 204 requirement `||z||_inf < gamma1 - beta`;
3. when it returns true, writes `(GAMMA1 + Q - v) % Q` into each output slot, and every output is below `Q`;
4. leaves `sig` unchanged.

Limits. The statement is about one polynomial at a time. It does not state that `decode_z` is called for every `i < L` on the verification path (that was P4). When it returns false, the contents of `out` are only constrained to be 256 values below 2^32. The model `unpackModel` assumes the slice has at least 640 bytes for `bits = 20`, which follows from the length precondition.

### 4.2 P2: `hint_unpack` (FIPS 204 Algorithm 21)

Rust, `mldsa65.rs:131`:

```rust
pub fn hint_unpack(y: &[u8], h: &mut [u8]) -> bool {
    let mut index = 0usize;
    for i in 0..K {
        let end = y[OMEGA + i] as usize;
        if end < index || end > OMEGA {
            return false;
        }
        let first = index;
        while index < end {
            if index > first && y[index - 1] >= y[index] {
                return false;
            }
            h[i * N + y[index] as usize] = 1;
            index += 1;
        }
    }
    y[index..OMEGA].iter().all(|&b| b == 0)
}
```

Lean statement (`Spec/Decoding.lean`, `hint_unpack_spec`):

```lean
def hint_unpack_spec : Property := fun S =>
  -- For any hint slice y and output slice h,
  ∀ (y : S.Ptr) (q : Iris.Qp) (ys : List UInt8) (h : S.Ptr) (h0 : List UInt8),
    -- PRECONDITIONS
    -- if every program global is placed (a startup fact),
    S.globalsPlaced →
    -- y holds at least OMEGA + K bytes,
    OMEGA + K ≤ ys.length →
    -- h holds at least K*N bytes,
    K * N ≤ h0.length →
    -- and both lengths are at most isize::MAX (true of every
    -- slice),
    ys.length < 2 ^ 63 → h0.length < 2 ^ 63 →
    -- given share q of the bytes of y
    (byteSlice S y q ys ∗
      -- and full ownership of the bytes of h,
      byteSlice S h 1 h0) ⊢
    -- hint_unpack(y, h) does not unwind; on normal return,
    S.call Mir.Core.Fn.«mldsa_onchain::mldsa65::hint_unpack»
      [(S.slicePtrVal y ys.length,
          S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::hint_unpack» 0),
       (S.slicePtrVal h h0.length,
          S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::hint_unpack» 1)]
      (S.returns fun v => iprop(
        -- POSTCONDITIONS
        -- there is a boolean b such that
        ∃ b : Bool,
          -- the call returns b,
          ⌜v = S.boolVal b⌝ ∗
          -- b is true exactly when the FIPS 204 decoding succeeds,
          ⌜b = (hintUnpackModel (bytesNat (ys.take (OMEGA + K)))).isSome⌝ ∗
          -- i.e. exactly when the encoding is well formed,
          ⌜b = true ↔ hintWellFormed (bytesNat (ys.take (OMEGA + K)))⌝ ∗
          -- the share of y comes back unchanged,
          byteSlice S y q ys ∗
          -- and h holds bytes h1 of the same length,
          ∃ h1 : List UInt8,
            ⌜h1.length = h0.length⌝ ∗
            -- such that, on success with hint vector hv, every
            -- byte of h is one where hv is one and unchanged
            -- elsewhere, and an all-zero h now has at most
            -- OMEGA ones.
            ⌜∀ hv, hintUnpackModel (bytesNat (ys.take (OMEGA + K))) = some hv →
              (∀ k < h0.length,
                (bytesNat h1).getD k 0 =
                  if hv.getD k 0 = 1 then 1 else (bytesNat h0).getD k 0) ∧
              ((∀ x ∈ h0, x = 0) → (bytesNat h1).count 1 ≤ OMEGA)⌝ ∗
            byteSlice S h 1 h1))
```

Definitions it relies on (`Spec/Model.lean`):

```lean
/-- `c_i = y[OMEGA + i]` : the cumulative hint count after row `i`. -/
def hintEnd (y : List Nat) (i : Nat) : Nat := y.getD (OMEGA + i) 0

/-- `c_{i-1}` with `c_{-1} = 0` : the start of row `i`'s indices in `y`. -/
def hintStart (y : List Nat) : Nat → Nat
  | 0 => 0
  | i + 1 => hintEnd y i

/-- Inner `while Index < y[ω+i]` loop of Algorithm 21 for row `i`, run for `n` iterations
starting at `Index = idx`, with `First = first`:
```
if Index > First and y[Index-1] ≥ y[Index] then return ⊥
h[i]_{y[Index]} ← 1;  Index ← Index + 1
```
-/
def hintRowLoop (y : List Nat) (i first : Nat) : Nat → Nat → List Nat → Option (List Nat)
  | 0, _, h => some h
  | n + 1, idx, h =>
    if first < idx ∧ y.getD idx 0 ≤ y.getD (idx - 1) 0 then none
    else hintRowLoop y i first n (idx + 1) (h.set (i * N + y.getD idx 0) 1)

/-- The outer `for i from 0 to k-1` loop of Algorithm 21 run on rows `0 … i-1`:
returns the state `(Index, h)` or `⊥` (`none`). -/
def hintRows (y : List Nat) : Nat → Option (Nat × List Nat)
  | 0 => some (0, List.replicate (K * N) 0)
  | i + 1 =>
    match hintRows y i with
    | none => none
    | some (idx, h) =>
      let e := y.getD (OMEGA + i) 0
      if e < idx ∨ OMEGA < e then none
      else
        match hintRowLoop y i idx (e - idx) idx h with
        | none => none
        | some h' => some (e, h')

/-- Executable model of FIPS 204 Algorithm 21 `HintBitUnpack(y)` (Rust `hint_unpack`):
returns the hint vector `h` (`K*N` entries, row `i` at `h[i*N .. (i+1)*N]`) or `none` (⊥).
After the rows, `for i from Index to ω-1: if y[i] ≠ 0 then return ⊥`. -/
def hintUnpackModel (y : List Nat) : Option (List Nat) :=
  match hintRows y K with
  | none => none
  | some (idx, h) =>
    if (List.range' idx (OMEGA - idx)).all (fun j => y.getD j 0 == 0) then some h else none

/-- Declarative well-formedness of an encoded hint `y` (`OMEGA + K` bytes), with
`c_i = y[OMEGA+i]` and `c_{-1} = 0`:
* the counts are non-decreasing and at most `OMEGA`;
* within each row `i`, the indices `y[c_{i-1} .. c_i)` are strictly increasing;
* the padding `y[c_{K-1} .. OMEGA)` is all zero. -/
def hintWellFormed (y : List Nat) : Prop :=
  (∀ i < K, hintStart y i ≤ hintEnd y i ∧ hintEnd y i ≤ OMEGA) ∧
  (∀ i < K, ∀ j, hintStart y i ≤ j → j + 1 < hintEnd y i → y.getD j 0 < y.getD (j + 1) 0) ∧
  (∀ j, hintStart y K ≤ j → j < OMEGA → y.getD j 0 = 0)
```

Plain English. For `y` with at least `OMEGA + K = 61` bytes and `h` with at least `K*N = 1536` bytes, `hint_unpack` does not panic and returns true exactly when the first 61 bytes of `y` are a well-formed encoding:

- the cumulative counts `y[55 + i]` are non-decreasing and at most 55;
- indices inside each row are strictly increasing;
- all unused bytes `y[index..55]` are zero.

Equivalently it returns false when a count exceeds 55, when counts decrease, when indices inside a row are not strictly increasing, or when a padding byte is non-zero. On true, every position set in the decoded hint vector is one in `h`, all other bytes of `h` are unchanged, and if `h` started as all zeros (as documented in the Rust comment) then `h` holds at most 55 ones in total.

Limits. The "at most 55 ones" conclusion is conditional on `h` being all zeros on entry. That precondition is a documented caller obligation, and P4 (unfinished) would have covered the caller in `lib.rs`, which allocates `vec![0u8; K * N]` for it. The match between `hintUnpackModel` and FIPS 204 Algorithm 21 is Aristotle's modelling; the loop in the model (`hintRowLoop`, `hintRows`) reads like the Rust, and the iff with `hintWellFormed` is part of the proved statement.

### 4.3 P3: no overflow, wraparound or out-of-bounds index

Lean statement (`Spec/Decoding.lean`, `decoding_no_overflow_spec`):

```lean
def decoding_no_overflow_spec : Property := fun S =>
  -- unpack, for 1 <= bits <= 32 and src.len() >= 32*bits;
  unpack_spec S ∧
  -- decode_z, for sig.len() >= CT_LEN + 640*(i+1);
  decode_z_spec S ∧
  -- hint_unpack, for y.len() >= OMEGA + K, h.len() >= K*N;
  hint_unpack_spec S ∧
  -- use_hint, for r < Q.
  use_hint_spec S
```

It is the conjunction of four contracts. `decode_z_spec` and `hint_unpack_spec` are shown above. The other two are:

```lean
def unpack_spec : Property := fun S =>
  -- For any source slice (pointer, share, bytes), bit width,
  -- and output array (pointer, initial values),
  ∀ (src : S.Ptr) (q : Iris.Qp) (bytes : List UInt8) (bits : Nat)
    (out : S.Ptr) (outv : List S.Value),
    -- PRECONDITIONS
    -- if every program global is placed (a startup fact),
    S.globalsPlaced →
    -- the bit width is between 1 and 32,
    1 ≤ bits → bits ≤ 32 →
    -- the slice holds at least 32*bits bytes (256 values),
    32 * bits ≤ bytes.length →
    -- the slice length is at most isize::MAX (true of every slice),
    bytes.length < 2 ^ 63 →
    -- and out has 256 entries,
    outv.length = 256 →
    -- given share q of the source bytes
    (byteSlice S src q bytes ∗
      -- and full ownership of out,
      S.pointsTo out (polyTy S) (S.tupleVal outv)) ⊢
    -- unpack(src, bits, out) does not unwind; on normal return,
    S.call Mir.Core.Fn.«mldsa_onchain::mldsa65::unpack»
      [(S.slicePtrVal src bytes.length, S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::unpack» 0),
       (S.intVal bits, S.intTy false 4),
       (S.ptrVal out, S.argTy Mir.Core.Fn.«mldsa_onchain::mldsa65::unpack» 2)]
      (S.returns fun v => iprop(
        -- POSTCONDITIONS
        -- it returns ()
        ⌜v = S.unitVal⌝ ∗
        -- the source share comes back unchanged
        byteSlice S src q bytes ∗
        -- and out holds the 256 unpacked values.
        poly S out (unpackModel (bytesNat bytes) bits)))
```

```lean
def use_hint_spec : Property := fun S =>
  -- For every hint bit and every coefficient r,
  ∀ (hint : Bool) (r : Nat),
    -- PRECONDITIONS
    -- if r is a coefficient in [0, Q),
    r < Q →
    -- then use_hint(hint, r) does not unwind;
    -- on normal return,
    ⊢ S.call Mir.Core.Fn.«mldsa_onchain::mldsa65::use_hint»
        [(S.boolVal hint, S.boolTy), (S.intVal r, S.intTy false 8)]
        (S.returns fun v => iprop(
          -- POSTCONDITIONS
          -- the returned u64 is FIPS 204 UseHint(hint, r)
          ⌜v = S.intVal (useHintModel hint r)⌝ ∗
          -- and it is below 16.
          ⌜useHintModel hint r < 16⌝))
```

with the FIPS 204 UseHint model (`Spec/Model.lean`):

```lean
/-- `r mod± α` : the unique `r'` with `-α/2 < r' ≤ α/2` and `r' ≡ r (mod α)` (α even). -/
def modPm (r : Int) (α : Nat) : Int :=
  let t := r % (α : Int)
  if (α : Int) / 2 < t then t - α else t

/-- FIPS 204 Algorithm 36 `Decompose(r)`, returning `(r1, r0)`:
```
r+ ← r mod q;  r0 ← r+ mod± (2γ2)
if r+ − r0 = q − 1 then r1 ← 0; r0 ← r0 − 1
else r1 ← (r+ − r0)/(2γ2)
```
-/
def decompose (r : Int) : Int × Int :=
  let rp := r % (Q : Int)
  let r0 := modPm rp (2 * GAMMA2)
  if rp - r0 = (Q : Int) - 1 then (0, r0 - 1)
  else ((rp - r0) / (2 * GAMMA2 : Nat), r0)

/-- FIPS 204 Algorithm 40 `UseHint(h, r)` (Rust `use_hint(hint, r)`), with `m = (q-1)/(2γ2) = 16`:
```
(r1, r0) ← Decompose(r)
if h = 1 and r0 > 0 return (r1 + 1) mod m
if h = 1 and r0 ≤ 0 return (r1 − 1) mod m
return r1
```
-/
def useHintModel (hint : Bool) (r : Nat) : Nat :=
  let m : Int := ((Q - 1) / (2 * GAMMA2) : Nat)
  let d := decompose r
  if hint ∧ 0 < d.2 then ((d.1 + 1) % m).toNat
  else if hint then ((d.1 - 1) % m).toNat
  else d.1.toNat

end Spec
```

Plain English. Each contract says the call does not unwind (no panic, so no index out of range and no overflow trap) and fixes the exact mathematical result of the function. Because the Rust result equals the mathematical model for all inputs satisfying the preconditions, no intermediate `u64` or `usize` operation can have wrapped. Aristotle's description of the property lists the expressions it checked: `2*GAMMA1 - BETA`, `GAMMA1 + Q - x`, `CT_LEN + 640*(i+1)`, `index - 1`, `i*N + y[index]` and `r - r0p`. Every value written by `decode_z` is below `Q`, so it fits in `u32`. `use_hint` returns a value in `[0, 16)`.

Assumptions and limits:

- `unpack` is required to have `1 <= bits <= 32` and a source of at least `32*bits` bytes. The two uses in the code are `bits = 20` on 640 bytes (in `decode_z`) and `bits = 10` on 320 bytes.
- `use_hint` is only covered for `r < Q`. Callers must pass reduced coefficients.
- The statement covers these four functions only. `ntt`, `inv_ntt`, `row`, `mu`, `sample_in_ball`, `rej_ntt_poly` and `final_hash` are outside it. In particular the `u64` arithmetic in `ntt` and `inv_ntt` is not covered by this property.

## 5. Unresolved property

### 5.1 P4: `IX_PREP` rejection matches `verify`

Status: `UNRESOLVED (out of budget)`. Property id `p4-prep-vs-verify`, name `process.ix_prep_rejection_matches_verify`, location `src/lib.rs:327`. No Lean statement was produced (`Lean statement: -` in the CLI), so there is no formal text to quote. Aristotle's natural-language statement, verbatim from `aristotle property`:

> In `process`, an `IX_PREP` instruction that reaches the decoding stage (first two accounts are the buffer and the authority, buffer owned by the program, authority signed and equals the stored authority, buffer initialised (`H_MAGIC`, `H_VERSION`) and in `STAGE_WRITING`, account data at least `ACCOUNT_LEN` bytes and long enough for the stored message length, i.e. `DATA + PK + SIG + ml <= data.len()`, which every buffer created by `IX_INIT` satisfies since `ml <= MSG_MAX`) returns `Ok(())` and sets `H_STAGE = STAGE_DONE`, `H_RESULT = RESULT_REJECTED` exactly when `decode_z(sig, i, ..)` returns `false` for some `i` in `0..L` or `hint_unpack(&sig[CT_LEN + 640*L..], ..)` returns `false` (with `sig` the stored signature); otherwise it sets `H_STAGE = STAGE_PREPPED` and leaves `H_RESULT` unchanged. Under the same rejection condition, `mldsa65::verify(pk, msg, sig, ctx)` with `pk.len() == PK_LEN`, `sig.len() == SIG_LEN`, `ctx.len() <= 255` returns `false`.

Why it is unresolved. The task ran out of credits before Aristotle finished (`OUT_OF_CREDITS`). It was not disproved and no counterexample was found. The status is "not decided", not "false".

What the Rust shows (manual reading, not a proof). In `lib.rs` the `IX_PREP` arm (starting at line 327 of the submitted file) decodes `z` for `i` in `0..L` with `mldsa65::decode_z` and then calls `mldsa65::hint_unpack(&sig[CT_LEN + 640 * L..], &mut h)`, and on any failure sets `H_STAGE = STAGE_DONE` and `H_RESULT = RESULT_REJECTED`. The statement above is what a reviewer would expect. It has not been formally established.

What would close it. Resume the same Aristotle project with credits (`aristotle continue`, which starts a new run and spends credits). Aristotle's own scope note says that with "supplied code only" the library calls (`hashv`, `msg!`, `try_borrow_mut_data`, SHAKE) become explicit assumptions: they do not panic in ways that matter, they do not touch account data except through the returned borrow, and they return well-formed values. The `verify` side also needs to be tied to `decode_z` and `hint_unpack` through `verify_with` in `mldsa65.rs`. P1 and P2 (proved, unchecked) are the building blocks.

## 6. What "PROVED (unchecked)" means

From the CLI, for each of the three proved properties:

```
Status: PROVED (unchecked: the task that last updated it ended before Aristotle checked it)
```

The rule is implemented in `aristotlelib/results.py`, function `unchecked`. Its docstring says that Aristotle checks a task's results when it finishes, so a verdict is unchecked if the task that set it ended first: every verdict if the task ran out of budget, a proof if the task failed or was cancelled. It stays unchecked until a later task updates the property. In the counts, an unchecked proof is not counted as proved: `aristotle show` reports `proved 0, unchecked 3, unresolved 1`.

Practical meaning: the three proofs were found during the run and recorded as proved, but the run ended (out of credits) before Aristotle's final check of them. Treat them as strong but unconfirmed evidence, not as checked theorems. A further run, even one that only finishes, would be needed to move them from "unchecked" to "proved", and it spends credits.

A second, separate limit: the proofs themselves are not in the delivered files (section 9), so no one outside Aristotle can re-run them.

## 7. What this does not prove

- **The cryptographic security of ML-DSA-65.** Nothing here relates to the hardness of Module-LWE or Module-SIS, the security of FIPS 204, or the absence of forgeries.
- **That the verifier is correct as a whole.** Only the bounds and decoding helpers (`unpack`, `decode_z`, `hint_unpack`, `use_hint`) are covered. `ntt`, `inv_ntt`, `row` (matrix and polynomial arithmetic), `mu`, `sample_in_ball`, `rej_ntt_poly`, `final_hash` and `verify` are not verified here. A bug in them would not be found by these results.
- **Conformance to the FIPS 204 text and to test vectors.** The model was written by Aristotle and has not been reviewed against the standard by a cryptographer. The Rust verifier's behaviour against official or known-answer test vectors is a separate matter and is not established by these results.
- **The staged, multi-transaction path.** P4 is unresolved. The soundness of splitting one verification across several Solana transactions (state integrity of the buffer account, ordering, replay) was drafted as a further property and not verified.
- **The Solana runtime and the SBF/BPF build.** The contracts are about the Rust semantics Aristotle models, not about the compiled SBF binary, the loader, the runtime, account ownership rules or compute limits.
- **Third-party crates** (`sha3`, `sha2`, `solana-program` and others) and the correctness of the Rust compiler.
- **Checked status.** All proofs are unchecked (section 6) and the proof terms are not delivered.
- **The Lean specifications themselves are unbuilt on our side.** We did not install Lean and did not build the delivered files (`Spec/BUILD.md` says a build only confirms they are well formed and does not re-run the implementation proofs).

## 8. Refuted properties

Zero properties were refuted. Precisely: for the four properties submitted, Aristotle reported no counterexample and no disproof. For P1 to P3 the outcome is "proved (unchecked)", which is a stronger statement than "no counterexample". For P4 the outcome is "not decided", so the absence of a counterexample for P4 carries no information beyond "none was found before the run stopped". None of this is a proof that the code is correct.

## 9. Reproduce and where the artifacts live

Aristotle commands (read-only, spend no credits). The API key is not part of this report. Set your own key from your Aristotle account first (`export ARISTOTLE_API_KEY=...`).

```sh
uv tool install aristotlelib          # version used: 3.5.0
aristotle show       6c4f7983-e5c9-4055-85c3-94ed5e2d9080 --non-interactive
aristotle properties 6c4f7983-e5c9-4055-85c3-94ed5e2d9080
aristotle property   6c4f7983-e5c9-4055-85c3-94ed5e2d9080 Spec.decode_z_spec
aristotle questions  6c4f7983-e5c9-4055-85c3-94ed5e2d9080
aristotle download   6c4f7983-e5c9-4055-85c3-94ed5e2d9080 --destination moonseal-aristotle.tar.gz
```

Building the delivered specifications (checks they are well formed, does not re-run the proofs): follow `docs/formal/Spec/BUILD.md` (Lean `v4.34.0`, Mathlib and Iris-Lean at the revisions listed there, then `lake update` and `lake build`).

Confirming the submitted source is the repository source:

```sh
git checkout 250e4da
sha256sum tools/mldsa-onchain/src/lib.rs tools/mldsa-onchain/src/mldsa65.rs
# expected: the two digests in section 1
```

Artifacts in this repository:

| Path | Content |
|---|---|
| `docs/formal/Spec/Model.lean` | Aristotle's mathematical model (FIPS 204 constants, `unpackModel`, `decodeZAccepts`, `hintUnpackModel`, `hintWellFormed`, `useHintModel`) |
| `docs/formal/Spec/Decoding.lean` | Contracts `unpack_spec`, `decode_z_spec`, `hint_unpack_spec`, `decoding_no_overflow_spec` |
| `docs/formal/Spec/UseHint.lean` | Contract `use_hint_spec` |
| `docs/formal/Spec/Rust/Core.lean` | Generated handles of the Rust functions the contracts name |
| `docs/formal/Spec/BUILD.md` | Aristotle's build instructions |
| `docs/formal/SepLogic/*.lean` | Aristotle's specification vocabulary |
| `docs/formal/prompts/` | The submitted prompt (P1 to P4) and the P5 draft that is not evidenced as submitted |
| `docs/formal/cli-snapshots/` | `aristotle show`, `properties --json` and `questions --json` output, captured 2026-12-06 |

On the build machine the working copies are in `/workspace/aristotle-moonseal/` (`result-final/moonseal-final.tar.gz` is the final result as downloaded, `result-final-x/` its extraction, `proj/` the uploaded crate, `run/` the run logs).

## 10. Provenance and items that cannot be confirmed

- The proofs behind the three PROVED statuses are not in any file we hold; only Aristotle's platform status says they exist.
- Whether the P5 draft was ever delivered to Aristotle cannot be confirmed from the CLI; no P5 property exists.
- Credit consumption per project is not exposed by the CLI.
