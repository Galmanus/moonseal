module

public import Spec.Rust.Core
public import Spec.Model
public import Spec.UseHint
public import SepLogic.Public

@[expose] public section

namespace Spec
open Iris Iris.BI Rust2Lean.Public

/--
A share `q` of the bytes `bytes` of a `[u8]` slice starting at
`p` (what a `&[u8]` or, at `q = 1`, a `&mut [u8]` refers to).
-/
def byteSlice {PROP : Type} [BI PROP] (S : Vocab PROP) (p : S.Ptr) (q : Iris.Qp)
    (bytes : List UInt8) : PROP :=
  -- We hold share q of the stored bytes, 1-aligned.
  S.pointsToBytes p 1 q (bytes.map S.initByte)

/-- The storage type of a `Poly = [u32; 256]`. -/
def polyTy {PROP : Type} [BI PROP] (S : Vocab PROP) : S.Ty :=
  S.arrayTy (S.intTy false 4) 256

/-- Full ownership of a `Poly = [u32; 256]` at `p` holding the
coefficients `vals` (as unsigned integers). -/
def poly {PROP : Type} [BI PROP] (S : Vocab PROP) (p : S.Ptr) (vals : List Nat) : PROP :=
  -- We own the array cell, holding these 256 integers.
  S.pointsTo p (polyTy S) (S.tupleVal (vals.map fun v => S.intVal v))

/-- The bytes of a byte list as natural numbers. -/
def bytesNat (bytes : List UInt8) : List Nat := bytes.map UInt8.toNat

/--
Contract of `mldsa65::unpack(src: &[u8], bits: u32, out: &mut Poly)`
(SimpleBitUnpack).

For `1 <= bits <= 32` and a source slice of at least `32*bits`
bytes, the call does not unwind; on return `src` is handed back
unchanged and `out[j]` is bits `[j*bits, (j+1)*bits)` of the
little-endian bit string of `src` (`unpackModel`). This covers the
uses `bits = 20` with a 640-byte slice and `bits = 10` with a
320-byte slice. No index is out of bounds and no arithmetic wraps.
Like every contract here, it assumes the program's globals are placed
(a fact established at program start).
-/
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

/--
Contract of `mldsa65::decode_z(sig: &[u8], i: usize, out: &mut Poly)
-> bool` (P1).

For `sig.len() >= CT_LEN + 640*(i+1)`, the call does not unwind.
Let `vs` be the 256 little-endian 20-bit values unpacked from
`sig[CT_LEN + 640*i .. CT_LEN + 640*(i+1)]` (`zPacked`). It
returns `true` exactly when every `v` in `vs` satisfies
`BETA < v < 2*GAMMA1 - BETA`, equivalently
`|GAMMA1 - v| < GAMMA1 - BETA` (the decoded `z = GAMMA1 - v` has
infinity norm below `GAMMA1 - BETA`). When it returns `true`,
`out[j] = (GAMMA1 + Q - vs[j]) % Q`, which is `(GAMMA1 - vs[j])
mod Q` and lies in `[0, Q)`. When it returns `false`, `out` holds
some `[u32; 256]` value. `sig` is handed back unchanged. Assumes the
program's globals are placed (a fact established at program start).
-/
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

/--
Contract of `mldsa65::hint_unpack(y: &[u8], h: &mut [u8]) -> bool`
(P2, FIPS 204 Algorithm 21 HintBitUnpack).

For `y.len() >= OMEGA + K` and `h.len() >= K*N`, the call does not
unwind; it returns `true` exactly when `y[..OMEGA + K]` is a
well-formed FIPS 204 hint encoding (`hintWellFormed`: counts
`y[OMEGA + i]` non-decreasing and at most `OMEGA`, indices
strictly increasing inside each row, unused bytes `y[index..OMEGA]`
zero). `y` is handed back unchanged and `h` keeps its length. On
`true`, with `hv` the decoded hint vector (`hintUnpackModel`):
every position where `hv` is one is set to one in `h` and every
other byte of `h` is unchanged; in particular, if `h` was all zeros
(as documented), `h` then holds at most `OMEGA = 55` ones. Assumes the
program's globals are placed (a fact established at program start).
-/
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

/--
P3 (no overflow, wraparound or out-of-bounds index): the contracts
of `unpack`, `decode_z`, `hint_unpack` and `use_hint` together. Each
contract excludes undefined behaviour and unwinding (so every slice
or array index is in bounds) for its documented inputs, and fixes
the exact mathematical result, so no arithmetic wraps on the way:
`decode_z` writes values below `Q` (they fit in `u32`), and
`use_hint` (for `r < Q`) returns a value in `[0, 16)`.
-/
def decoding_no_overflow_spec : Property := fun S =>
  -- unpack, for 1 <= bits <= 32 and src.len() >= 32*bits;
  unpack_spec S ∧
  -- decode_z, for sig.len() >= CT_LEN + 640*(i+1);
  decode_z_spec S ∧
  -- hint_unpack, for y.len() >= OMEGA + K, h.len() >= K*N;
  hint_unpack_spec S ∧
  -- use_hint, for r < Q.
  use_hint_spec S

end Spec
