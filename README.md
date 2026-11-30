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

To use the 200 paintings bundled in this repo, run `mac-light wallpaper catalog ./paintings`
from a checkout. Pass `./paintings` after `choose NUMBER` or `next` too.

`mac-light help` lists all commands. Source code: MIT license.
