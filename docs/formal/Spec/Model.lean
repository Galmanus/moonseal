module

public import Mathlib

/-!
# Independent mathematical model of the ML-DSA-65 decoding helpers

Pure specifications (over `Nat`, `Int` and `List Nat`) of the Rust functions
`unpack`, `decode_z`, `hint_unpack` and `use_hint` of `src/mldsa65.rs`, written from
FIPS 204 and the Rust source comments, independently of any generated code.

Byte strings (`&[u8]`) are modelled as `List Nat` whose entries are the byte values.
-/

@[expose] public section

namespace Spec

/-! ## Parameters (FIPS 204, ML-DSA-65) -/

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

/-! ## `unpack` : SimpleBitUnpack -/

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

/-! ## `hint_unpack` : FIPS 204 Algorithm 21 (HintBitUnpack) -/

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

/-! ## `use_hint` : FIPS 204 Algorithms 36 (Decompose) and 40 (UseHint) -/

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

end
