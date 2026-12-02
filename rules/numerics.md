---
paths:
  - "**/*.py"
  - "**/*.pyi"
  - "**/*.rs"
  - "**/*.jl"
  - "**/*.cpp"
  - "**/*.hpp"
  - "**/*.c"
  - "**/*.h"
---

# Numerical and scientific code

- **Randomness is seeded and explicit**: random generators are passed in or seeded from a parameter, never global
  state. A test or an experiment that draws random numbers records its seed; a property test prints the seed of a
  failing case.
- **Determinism**: say whether a result is bit-for-bit reproducible, and keep it so where it is claimed (iteration
  order of hash maps, parallel reductions, platform maths, extra random draws all break it).
- **Floating-point comparisons** use a tolerance chosen for the computation (absolute, relative or in ULPs), written
  next to its reason; never `==` on computed floats, never a tolerance loosened to make a test pass.
- **Units and conventions**: physical quantities carry their unit in the name or the type (`duration_s`,
  `distance_m`), and angles, time zones and index bases are stated where they enter.
- **Oracles**: a test checks a result against something independent of the implementation (a closed form, a
  reference implementation, an invariant, a published value), not the same algorithm written twice.
- **Edge cases first**: empty inputs, single elements, ties, zero-length intervals, NaN and infinities, extreme
  magnitudes; state what the code does with each.
- **Claims** about complexity, accuracy or convergence are backed by a test, a benchmark or a reference.
