# appbundle

Locate resources that `blood-bundle` copied into a desktop app.

## Add it

From a Blood package next to a `blood-bundle` checkout:

```blood
Package {
    name: "hello"
    entry: "hello.main"
    caps: [.Fs, .Env, .Process, .Stdio]
    deps: [
        Dep {
            name: "appbundle"
            source: .Path { path: "../blood-bundle/runtime/appbundle" }
            caps: [.Fs, .Env, .Process]
        }
    ]
}
```

## Use it

```blood
namespace hello

pub fn main() -> u8 needs { std.sys.Fs, std.sys.Env, std.sys.Process, std.sys.Stdio } fails { std.sys.IoError } {
    match appbundle.resource_path("com.example.hello", "assets/hello.txt") {
        .Some(path) => std.sys.Stdio.write_out(std.sys.Fs.read_text(path) ?? "")?,
        .None => std.sys.Stdio.write_out("missing resource\n")?,
    }
    0
}
```

## API

- `appbundle.resource_root(app_id: str) -> Option<str>` — finds the running app's resource root.
- `appbundle.resource_path(app_id: str, relative: str) -> Option<str>` — joins `relative` to the root and checks that it exists.
- `appbundle.root_from_exe(exe_path: str, app_id: str) -> Option<str>` — pure path mapping for tests and tools.

Search order:

1. `BLOOD_BUNDLE_RESOURCES` when set and a directory
2. macOS: `<bundle>.app/Contents/MacOS/<exe>` → `<bundle>.app/Contents/Resources`
3. Linux: `<prefix>/usr/bin/<exe>` → `<prefix>/usr/share/<app-id>`
4. Windows/portable: `<dir>/<exe>` → `<dir>/resources`

The package needs `.Fs`, `.Env`, and `.Process` capabilities because it reads the filesystem, the environment, and the running executable path.
