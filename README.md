# Desk Canvas

Native macOS widgets, a collection of 200 paintings, and a lightweight Rust CLI for wallpapers and diagnostics.

Build and open the [desktop app](desk/) from a checkout:

```sh
./desk/build.sh
open 'desk/build/Desk Canvas.app'
```

Install the CLI:

```sh
cargo install --git https://github.com/MiguelCabralOliveira/desk-canvas desk-canvas --locked

desk-canvas status
desk-canvas wallpaper catalog ./paintings
desk-canvas wallpaper choose 12 ./paintings
```

Source code: MIT license.
