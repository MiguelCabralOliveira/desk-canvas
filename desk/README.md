# Desk Canvas app

Requires macOS 26 or later, Apple Command Line Tools, Python 3, and `jq`.

```sh
./desk/build.sh
open 'desk/build/Desk Canvas.app'
```

Widgets live in `Widgets/`. The app rotates the static images in `~/Pictures/Paintings`.
Point it at the repo's `paintings/` folder or another library with `paintingsDir` below.
The app can display painting notes from `paintings-notes.json` in its local state folder (`~/.local/state/desk-canvas`).

Optional local settings go in `~/.config/desk-canvas/config.json`:

```json
{
  "paintingsDir": "~/Pictures/Paintings",
  "weatherLatitude": null,
  "weatherLongitude": null,
  "spradleyEnvFile": null
}
```

Use numeric coordinates to enable weather. Set `spradleyEnvFile` to the local path of a dotenv file containing `SPRADLEY_API_KEY_PROD` to enable Spradley. Keep the key in that file.
GitHub uses `gh auth login`, AI usage uses CodexBar if installed, and Calendar asks for macOS access.
