# mac-light

Small Rust components for on-demand macOS diagnostics and static wallpapers.
One command runs, does its work, and exits. No browser runtime, daemon, telemetry,
automatic process killing, or background image decoding.

![Atlantic wallpaper](wallpapers/atlantic.png)

## Install

Requires macOS, Rust, and Apple's Command Line Tools to build from source.

```sh
cargo install --git https://github.com/MiguelCabralOliveira/mac-light mac-light --locked
mac-light status
```

Or build locally:

```sh
cargo build --release --locked
./target/release/mac-light help
```

## Components

| Crate | Purpose |
| --- | --- |
| `mac-light-components` | Process snapshots, physical memory and swap, narrowly scoped wallpaper extension restart |
| `mac-light-wallpaper` | Local image inventory, AppKit wallpaper adapter, read-only store audit, streaming PNG renderer and original catalog |
| `mac-light` | CLI that composes the libraries |

Rust removes the need for a JavaScript engine or browser for this tool. Resource use
still depends on the implementation and workload. This project does not replace
or rewrite Apple's wallpaper renderer, WindowServer, or other system services.

## Diagnose first

```sh
mac-light status
mac-light status --json
mac-light native-footprint
mac-light wallpaper audit
mac-light wallpaper restart
```

`status` labels memory as **RSS**, which excludes compressed/swapped pages.
`native-footprint` prints two native `top` samples with the macOS `MEM` and `CMPRS`
counters. Those counters describe different aspects of memory accounting and
should not be added together. Swap alone does not prove current memory pressure.

The restart command previews the target PIDs. To send SIGTERM to your image wallpaper
extension after checking the preview:

```sh
mac-light wallpaper restart --apply
```

It matches the complete known executable path and revalidates each PID before
signalling. macOS controls when the extension relaunches. The desktop background
may briefly change. It never targets WindowServer, apps with unsaved work,
simulators, VMs, or all processes matching a broad name.

The wallpaper audit reads undocumented Apple configuration files and reports
counts only. Historical records may belong to disconnected displays or previous
desktops. The tool never deletes or rewrites those records and does not treat
their existence as proof of a memory leak.

## Original wallpaper catalog

Three static, original mathematical designs, distributed under the MIT license:

| Design | Palette | Preview |
| --- | --- | --- |
| Atlantic | Navy and cyan | [PNG](wallpapers/atlantic.png) |
| Ember | Charcoal and copper | [PNG](wallpapers/ember.png) |
| Moss | Forest and sage | [PNG](wallpapers/moss.png) |

The PNGs are rendered from the Rust formulas in
[`catalog.rs`](crates/wallpaper-kit/src/catalog.rs). They contain no personal photos,
downloaded artwork, Apple assets, or generative-model output. They can be
reproduced at a size suitable for your display:

```sh
mac-light wallpaper catalog
mac-light wallpaper render atlantic ./atlantic.png 2560 1440
mac-light wallpaper list ./wallpapers
mac-light wallpaper current
mac-light wallpaper set ./atlantic.png
mac-light wallpaper restore
```

Rendering streams one RGB row at a time through a PNG encoder; it does not retain
a full image pixel buffer. A row uses `width × 3` bytes, in addition to PNG encoder
buffers. Dimensions are capped at 4096 pixels per axis and existing files are never
overwritten. The tool exits after rendering or applying a wallpaper.

`set` uses Apple's public `NSWorkspace` AppKit API through native `objc2` Rust
bindings. There is no JavaScript or Swift bridge and no shell interpolation.
Screen operations must be called from the main thread; Objective-C temporary
objects are scoped to an autorelease pool.
Images are applied to **connected screens**, not every Mission Control Space.
Use System Settings if you need per-Space assignments or animated wallpapers.

Before applying an image, the CLI stores the previous static image paths in
`~/Library/Application Support/mac-light/previous-wallpapers.json` with private
permissions. `restore` matches connected screens by ID. It restores image paths,
not animated wallpaper settings, crop options, or removed/disconnected displays.
The backup is local and is never uploaded.

## Library example

```rust,no_run
use mac_light_wallpaper::{catalog, current};
use std::path::Path;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    catalog::render("moss", 2560, 1440, Path::new("moss.png"))?;
    let desktops = current()?;
    println!("{} connected screens", desktops.len());
    Ok(())
}
```

## Measured resource use

One local Apple Silicon release-build sample, measured with `/usr/bin/time -l`:

| Operation | Elapsed | Maximum resident set |
| --- | --- | --- |
| Render a 2560 × 1440 Atlantic PNG | 0.05 s | 7.4 MiB |
| Read current wallpapers through native AppKit | 0.03 s | 15.4 MiB |
| Process status snapshot | 0.02 s | 7.6 MiB |

The release executable was approximately 655 KiB. These are samples of this
tool's own process, not limits, cross-language benchmarks, or measurements of
Apple's wallpaper service. Native frameworks, child diagnostic commands, image
decoding by macOS, and other apps have their own memory costs. After each command
the tool exits.

To reproduce a rendering measurement (use a new output filename each time):

```sh
/usr/bin/time -l ./target/release/mac-light wallpaper render atlantic ./sample.png 2560 1440
```

## Validate

```sh
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --locked -- -D warnings
cargo test --workspace --locked
```

CI runs on macOS. Tests use synthetic process/plist fixtures and generated PNGs;
they do not modify the real wallpaper or send process signals.

## API references

- [Apple NSWorkspace desktop image APIs](https://developer.apple.com/documentation/appkit/nsworkspace)
- [Rust process argument handling](https://doc.rust-lang.org/std/process/)

MIT license covers the source and the original catalog artwork. Apple system
software and third-party dependencies retain their own licenses.
