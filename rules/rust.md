---
paths:
  - "**/*.rs"
  - "**/Cargo.toml"
---

# Rust

- **Dependencies**: `cargo add <crate>` (features with `-F`), never edit `[dependencies]` by hand. `Cargo.lock` is
  committed. A new dependency in a library crate is a decision to ask about first.
- **Toolchain**: respect `rust-toolchain.toml` and the crate's `rust-version`: no language or standard library
  feature newer than the promised one.
- **Format**: `cargo fmt` (with the crate's `rustfmt.toml` if it has one), through the component's commands.
- **Lint**: clippy with `-D warnings`: fix the warning rather than adding `#[allow]`.
- **Errors**: follow the crate's existing error style; never `unwrap()` or `expect()` on input that can fail outside
  tests and proven invariants (say which in the `expect` message).
- **Logging**: in binaries, `tracing` macros with structured fields, never `println!` outside CLI output.
- **Testability**: pure logic; I/O behind small traits with in-memory fakes for the tests. Tests that need running
  services are `#[ignore]`d or kept apart, and delete what they create.
- **Documentation**: public items have doc comments; `# Errors` and `# Panics` sections where they apply.
