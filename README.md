# mac-light

Lightweight Rust tools to check macOS resource use and use your own artwork as wallpapers.
Includes reusable diagnostics and wallpaper libraries. No background service.

```sh
cargo install --git https://github.com/MiguelCabralOliveira/mac-light mac-light --locked

mac-light status
mac-light wallpaper catalog              # Your ~/Pictures/Paintings collection
mac-light wallpaper choose 12            # Apply an artwork by its catalog number
mac-light wallpaper next                 # Next artwork, then exit
mac-light wallpaper restore              # Restore the previous wallpaper
```

Pass a folder after `catalog`, `choose NUMBER`, or `next` to use another collection.
Your images stay local. Wallpapers are applied natively through AppKit, with a backup
of previous image paths. Supports connected screens; individual Spaces use macOS settings.

`mac-light help` lists all commands. Source code: MIT license.
