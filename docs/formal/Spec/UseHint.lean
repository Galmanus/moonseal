module

public import Spec.Rust.Core
public import Spec.Model
public import SepLogic.Public

@[expose] public section

namespace Spec
open Iris Iris.BI Rust2Lean.Public

/--
Contract of `mldsa65::use_hint(hint: bool, r: u64) -> u64`
(FIPS 204 Algorithms 36 Decompose and 40 UseHint).

For every `hint` and every `r` in `[0, Q)`, the call does
not unwind and, if it returns, it returns the FIPS 204
UseHint value `useHintModel hint r` (computed with signed
integers in `Spec.Model`), which lies in `[0, 16)`. In
particular no `u64` operation of the body wraps around
(including `r - r0p`, `r1 + 1` and `r1 + M_W1 - 1`), since
a wrapped operation could not produce this value.
-/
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

end Spec
