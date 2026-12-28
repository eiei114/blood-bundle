# AGENTS.md

`blood-bundle` is a Blood package that packages Blood desktop apps.

- Read `README.md` for the CLI, `bundle.toml`, and platform behaviour.
- Blood toolchain is pinned in `workspace.blood` (`0.0.25`).
- Run `blood pkg fetch`, `blood check`, `blood test`, and `blood lint` after edits.
- Run `BLOOD=/path/to/blood bash tests/integration.sh` for end-to-end packaging checks.
- The CLI entry is `blood_bundle.main`; package sources live at the repository root.
- `runtime/appbundle` is a separate Blood package for locating bundled resources.
- `examples/hello` is a workspace member; `examples/counter` is a standalone UI example using the first-party `ui` package.
