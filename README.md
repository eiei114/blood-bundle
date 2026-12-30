# blood-bundle

[![ci](https://github.com/eiei114/blood-bundle/actions/workflows/ci.yml/badge.svg)](https://github.com/eiei114/blood-bundle/actions/workflows/ci.yml)

Package [Blood](https://github.com/anomalyco/blood) desktop apps into ready-to-ship bundles.

`blood-bundle` is a manifest-driven app bundler written in Blood. It runs `blood build` (or packages a binary you already built), creates platform bundles, generates icons and metadata, signs and notarizes on macOS, and verifies the result.

| Target | Outputs |
| --- | --- |
| **macOS** (`macos-arm64`, `macos-x64`) | `.app`, `.dmg`, `.zip`; `Info.plist`, `.icns` icon, resources, URL schemes, document types, ad-hoc / Developer ID signing, hardened runtime, notarization and stapling |
| **Linux** (`linux-x64`, `linux-arm64`) | AppDir, AppImage, `.tar.gz`, `.deb`; AppRun, `.desktop` entry, hicolor icon, bundled shared libraries, resources |
| **Windows** (`windows-x64`, `windows-arm64`) | Portable folder, `.zip`, Inno Setup `.iss` script, generated `.ico`, resources |

> Blood is early pre-alpha and changes quickly. `blood-bundle` pins Blood `0.0.25` in `workspace.blood`.

## Requirements

- Blood 0.0.25 with a working `blood` compiler (`BLOOD=/path/to/blood` or on `PATH`)
- macOS: Xcode Command Line Tools (`sips`, `iconutil`, `plutil`, `codesign`, `hdiutil`, `ditto`, `security`, `xcrun`)
- Linux: `tar`, `ar`, `unzip`, `zip`; `dpkg-deb` for `.deb` if available (otherwise `blood-bundle` builds the `ar` archive itself); `appimagetool` for AppImage
- macOS notarization: a Developer ID Application identity and a stored `notarytool` keychain profile

Run `blood-bundle doctor` to see what is available on the current machine.

## Build and install

```sh
git clone https://github.com/eiei114/blood-bundle
cd blood-bundle
blood pkg fetch
blood build --release blood_bundle.main -o blood-bundle
./blood-bundle version
```

The repository pins its toolchain in `workspace.blood`. You can also run the CLI from source with `blood run blood_bundle.main -- <args>`.

## Quick start

Inside a Blood project that has `package.blood`:

```sh
blood-bundle init            # writes bundle.toml from package.blood
blood-bundle build           # builds the app and dist/<Name>.app + .dmg on macOS
blood-bundle verify dist/MyApp.app
```

Example `bundle.toml`:

```toml
[app]
id = "com.example.hello"
name = "Hello"
version = "0.1.0"
entry = "hello.main"          # optional if package.blood has entry
binary = "hello"              # optional; defaults to package.blood name
icon = "assets/icon.png"      # PNG, ICNS, or an Apple .icon bundle
resources = ["assets/hello.txt", "assets/fonts"]
category = "public.app-category.utilities"
copyright = "Copyright 2026 Example"

[macos]
minimum_version = "15.0"
url_schemes = ["hello"]
file_extensions = ["hello"]
signing = "auto"              # auto | adhoc | identity | none
identity = "Developer ID Application: Example (TEAMID)"
entitlements = "macos.entitlements"
notarize = false
notary_profile = "my-notary-profile"

[linux]
categories = ["Utility"]
maintainer = "Example <example@example.com>"
description = "A tiny Blood app"
libs = ["/usr/local/lib/libwgpu_native.so"]

[windows]
product = "Hello"
company = "Example"
description = "A tiny Blood app"
```

Relative paths in `bundle.toml` are resolved against the directory containing the config file.

## Commands

### `blood-bundle build [OPTIONS] [bundle.toml]`

Builds the Blood entry and packages it for the selected target. Defaults to the host target and the native formats for that target.

| Option | Meaning |
| --- | --- |
| `--config PATH` | Config file (default `bundle.toml`) |
| `--project DIR` | Project directory used to resolve `--config` and relative paths |
| `--target TARGET` | `macos-arm64`, `macos-x64`, `linux-x64`, `linux-arm64`, `windows-x64`, `windows-arm64` |
| `--out DIR` | Output directory (default `<project>/dist`) |
| `--format LIST` | Comma-separated: `app`, `dmg`, `zip`, `appimage`, `deb`, `tar`, `dir`, `iss`, or `all` |
| `--binary PATH` | Package an existing binary instead of running `blood build` |
| `--blood PATH` | Blood compiler to invoke (default `$BLOOD`, then `blood`) |
| `--entry SYMBOL` | Override `[app].entry` |
| `--icon PATH` | Override `[app].icon` |
| `--release` / `--dev` | Build mode (default `--release`) |
| `--symbols` | Pass `--symbols` to `blood build` (useful with LLDB/CodeLLDB) |
| `--sign MODE` | Override `[macos].signing` |
| `--identity ID` | Override signing identity |
| `--entitlements PATH` | Entitlements plist |
| `--notarize` / `--no-notarize` | Override `[macos].notarize` |
| `--notary-profile NAME` | `notarytool` keychain profile |
| `--json` | Machine-readable build report |

Defaults by target:

- macOS: `app,dmg`
- Linux: `tar,deb`
- Windows: `dir,zip,iss`

`--format all` expands to `app,dmg,zip` on macOS, `appimage,deb,tar,dir` on Linux, and `dir,zip,iss` on Windows.

### `blood-bundle verify [OPTIONS] <artifact>`

Checks a built artifact:

- `.app`: `Info.plist` validity, required keys, executable, icon, code signature, stapled notarization ticket
- `.dmg`: `hdiutil verify`, notarization ticket
- `.zip` / `.tar.gz`: archive integrity
- `.deb`: `debian-binary`, `control.tar`, and `data.tar` members
- `.AppImage`: executable bit and ELF header
- AppDir: `AppRun`, `usr/bin`, desktop entry directory
- Windows portable directory: `.exe`
- `.iss`: Inno Setup sections

Use `--json` for machine-readable output, `--require-signature` to fail unsigned macOS apps, and `--require-notarized` to require a stapled notarization ticket.

### `blood-bundle doctor [--json]`

Reports host OS/arch, Blood compiler version, required/optional host tools, code signing identities, and notarization hints.

### `blood-bundle init [--force] [DIR]`

Creates a starter `bundle.toml` from `package.blood`.

### `blood-bundle config [--json] [bundle.toml]`

Validates and prints the resolved configuration.

## Resource location helper

`blood-bundle` copies each `[app].resources` path to a predictable location:

| Target | Resource root | Example |
| --- | --- | --- |
| macOS | `MyApp.app/Contents/Resources` | `Contents/Resources/assets/hello.txt` |
| Linux AppDir / AppImage | `usr/share/<app-id>` | `usr/share/com.example.hello/assets/hello.txt` |
| Windows portable | `resources` beside the `.exe` | `resources/assets/hello.txt` |

The `runtime/appbundle` package locates them at runtime without relying on the working directory:

```toml
# package.blood
deps: [
    Dep { name: "appbundle", source: .Path { path: "../blood-bundle/runtime/appbundle" }, caps: [.Fs, .Env, .Process] }
]
```

```blood
namespace hello

pub fn main() -> u8 needs { std.sys.Fs, std.sys.Env, std.sys.Process, std.sys.Stdio } fails { std.sys.IoError } {
    match appbundle.resource_path("com.example.hello", "assets/hello.txt") {
        .Some(path) => std.sys.Stdio.write_out(std.sys.Fs.read_text(path) ?? "")?,
        .None => std.sys.Stdio.write_out("resource not found\n")?,
    }
    0
}
```

`BLOOD_BUNDLE_RESOURCES` overrides discovery (useful for development and tests). The helper maps:

- macOS: `<bundle>.app/Contents/MacOS/<exe>` → `<bundle>.app/Contents/Resources`
- Linux: `<prefix>/usr/bin/<exe>` → `<prefix>/usr/share/<app-id>`
- Windows/portable: `<dir>/<exe>` → `<dir>/resources`

## Platform notes

### macOS

- Icons: `.png` is converted to `AppIcon.icns` with `sips` + `iconutil`; `.icns` is copied; Apple `.icon` bundles use `actool` with a PNG fallback.
- `Info.plist` includes `CFBundleURLTypes` for `url_schemes` and `CFBundleDocumentTypes` for `file_extensions`.
- Signing modes: `auto` picks a Developer ID Application identity, then Apple Development, then falls back to ad-hoc; `identity` requires a real identity; `none` skips signing.
- Release identity signing uses hardened runtime and a secure timestamp.
- `notarize = true` zips and submits the signed `.app`, staples the ticket, then notarizes and staples the `.dmg`. Create a profile once with `xcrun notarytool store-credentials`.
- DMG creation requires `hdiutil` and cannot run inside a restricted sandbox.
- Intel/universal builds depend on Blood's `macos-x64` target support; Apple Silicon is the tested target.

### Linux

- Build on Linux or cross-compile with a working Blood Linux target/toolchain.
- `[linux].libs` copies shared libraries (for example `libwgpu_native.so`) into `usr/lib`; `AppRun` sets `LD_LIBRARY_PATH`.
- AppDir is always created; `dir`, `tar`, `deb`, and `appimage` report the requested artifacts.
- `.deb` uses `dpkg-deb` when available, otherwise builds a valid `ar` archive from `debian-binary`, `control.tar.gz`, and `data.tar.gz`.
- AppImage requires `appimagetool` on `PATH` and sets `ARCH` (`x86_64` or `aarch64`).

### Windows

- Blood's `windows:` manifest field embeds the PE icon and version info at compile time. `blood-bundle` also converts the configured icon to `app.ico` for the portable folder and Inno Setup script.
- Portable output contains `<binary>.exe`, `resources/`, `app.ico`, and `README.txt`.
- The `.iss` file is generated next to the portable folder. Build it on Windows with Inno Setup 6: `ISCC.exe Hello-0.1.0-windows-x64.iss`.
- Windows output is experimental to match Blood's Windows target status.

## Examples

- [`examples/hello`](examples/hello): a CLI app that reads a bundled resource through `appbundle`.
- [`examples/counter`](examples/counter): a native `ui` app (requires `blood pkg fetch` inside the example because it uses the first-party `ui` package).

```sh
# From the repository root
blood-bundle build --config examples/hello/bundle.toml --out /tmp/hello-dist --format app,zip --sign adhoc
/tmp/hello-dist/Hello.app/Contents/MacOS/hello

# Linux and Windows layouts from the same built binary
blood-bundle build --config examples/hello/bundle.toml --target linux-x64 --binary /tmp/hello-bin --out /tmp/linux-dist --format dir,tar,deb
blood-bundle build --config examples/hello/bundle.toml --target windows-x64 --binary /tmp/hello-bin --out /tmp/windows-dist --format dir,zip,iss
```

## Development

```sh
blood pkg fetch
blood check
blood test
blood lint
BLOOD=/path/to/blood bash tests/integration.sh
```

`tests/integration.sh` builds real Blood apps, bundles them, verifies the outputs, and runs the bundled binary to prove resource discovery works. Set `BB_SKIP_DMG=1` when `hdiutil` is unavailable (for example inside a sandbox).

## Limitations

- Blood is pre-alpha; compiler and standard library APIs may change between releases. Pin a toolchain version for production tooling.
- `blood-bundle` is not a replacement for the compiler's own `windows:` metadata or for platform-specific installers beyond the generated Inno Setup script.
- Notarization, Developer ID signing, AppImage generation, and Inno Setup compilation require external credentials/tools and are exercised only when those are available.
- No central Blood package registry: distribute `blood-bundle` from Git tags and build it with `blood build`.

## License

MIT — see [LICENSE](LICENSE).

## Complementary CLI verification

Pair this bundler with [BloodVessel](https://github.com/z99wE/BloodVessel) for artifact integrity: bundle with the desktop/CLI workflow here, then `bloodvessel verify bundle.tar.gz sha256:… <size>` before distribution (npm: `bloodvessel`).
