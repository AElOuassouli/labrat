---
paths:
  - "**/*.py"
  - "**/*.pyi"
  - "**/pyproject.toml"
---

# Python

- **Dependencies: uv only.** `uv add <package>` / `uv add --dev <package>` / `uv remove` from the project
  directory; never edit the dependency lists of `pyproject.toml` or `uv.lock` by hand. Both files are committed
  together.
- **Ruff** formats and lints, with the configuration the project already has (`pyproject.toml` or `ruff.toml`); run
  it through the component's commands (root CLAUDE.md, Tests). Fix the warning rather than adding `# noqa`.
- **mypy** as the project configures it. Untyped third-party libraries go under `ignore_missing_imports`; never a
  blanket `# type: ignore`: an ignore names its error code. Libraries ship `py.typed`.
- **Style**: `X | None` rather than `Optional`; timezone-aware datetimes (`datetime.now(timezone.utc)`, never
  `utcnow()`); settings read in one place (a `pydantic-settings` class or one config module), never `os.environ`
  scattered in the code; pydantic v2 idioms (`ConfigDict`, `Field`, `model_validator`) where pydantic is used.
- **Tests**: pytest, files `test_<subject>.py`. External services are replaced by in-memory fakes kept with the
  tests, not mocked call by call. Tests that need running services are kept apart from the unit tests and delete
  everything they create.
- **Stubs**: where a package is implemented in a compiled extension, its `.pyi` stubs are kept in sync with the
  extension in the same change.
