# Building the public specifications

These files state the verified contracts of the MoonSeal ML-DSA-65 decoding functions
(`src/mldsa65.rs`):

- `Spec/Model.lean`: the independent mathematical model (FIPS 204 constants, `unpackModel`,
  `zCoeffOk`, `decodeZAccepts`, `decodeZOut`, `hintUnpackModel`, `hintWellFormed`, `useHintModel`).
- `Spec/UseHint.lean`: contract of `use_hint`.
- `Spec/Decoding.lean`: contracts of `unpack`, `decode_z` (P1), `hint_unpack` (P2) and the
  combined no-overflow contract (P3).
- `Spec/Rust/Core.lean`: the named handles of the Rust functions the contracts refer to.
- `SepLogic/Public.lean`, `SepLogic/Pure.lean`: the public specification vocabulary.

Building them checks that the public specifications are well-formed Lean. It does **not** re-run
the implementation proofs.

## Steps

1. Install `elan` (the Lean toolchain manager):

   ```sh
   curl https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -sSf | sh
   ```

2. In a fresh directory, place the delivered `Spec/` and `SepLogic/` folders, and create a file
   `lean-toolchain` containing

   ```
   leanprover/lean4:v4.34.0
   ```

3. Create `lakefile.toml`:

   ```toml
   name = "moonseal_specs"
   defaultTargets = ["Spec", "SepLogic"]

   [[require]]
   name = "mathlib"
   git = "https://github.com/leanprover-community/mathlib4.git"
   rev = "5ed2965256430c3649e86755f9576b54eca72435"

   [[require]]
   name = "iris"
   git.url = "https://github.com/leanprover-community/iris-lean"
   git.subDir = "Iris"
   rev = "391b22c69f63169c3b1c9dbb0ff736ebeef6514f"

   [[lean_lib]]
   name = "Spec"
   globs = ["Spec.+"]

   [[lean_lib]]
   name = "SepLogic"
   globs = ["SepLogic.+"]
   ```

4. From that directory run:

   ```sh
   lake update
   lake exe cache get   # optional: downloads prebuilt Mathlib
   lake build
   ```
