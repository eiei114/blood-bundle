# Changelog

## 0.1.0 — 2026-12-28

Initial release.

- `blood-bundle build` with `bundle.toml` configuration, host/target selection, and format selection.
- macOS `.app`, `.dmg`, `.zip` with Info.plist, icons (PNG/ICNS/.icon), resources, URL schemes, document types, ad-hoc/identity signing, hardened runtime, notarization and stapling.
- Linux AppDir, AppImage, `.tar.gz`, and `.deb` with AppRun, desktop entry, icons, shared libraries, and resources.
- Windows portable folder, `.zip`, generated `.ico`, and Inno Setup `.iss` script.
- `blood-bundle verify`, `doctor`, `init`, and `config` commands with JSON output.
- `runtime/appbundle` resource-location helper package.
- Real Blood examples (`examples/hello` CLI and `examples/counter` UI) and integration tests.
- Unit tests, Blood lint-clean source, and GitHub Actions CI.
