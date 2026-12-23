# TeslaCam PH

View, manage and export your Tesla dashcam and Sentry footage, right in your browser. Your videos never leave your computer.

**Use it:** https://jerometan1.github.io/teslacam-ph/

Made by [Jerome Tan](https://github.com/jerometan1) · Built with [Claude](https://claude.ai) · **Version 1.24**

## Features

- **All cameras in sync.** Plays every camera together (4-camera and 6-camera cars). Tesla saves video in one-minute pieces; TeslaCam PH joins them so an event of any length plays as one continuous video.
- **Sentry, Saved and Recent.** Browse by type, with Tesla's trigger reason, place name and a Location button that opens Google Maps.
- **Drive data.** On firmware 2025.44.25 or newer: live speed, gear, steering, turn signals, brake, accelerator pedal, Autopilot state and GPS, plus a route map you can click to jump in the video. Coloured bands under the timeline show where the car was on FSD, Autopilot or driven manually, with each one's share of the drive.
- **Hard braking and jolts.** Flags sudden stops and bumps on the timeline and in the list, with a Flagged filter and a scan of all drives.
- **Night view.** Shadow-lifting tone curves (like Brilliance in iOS Photos) for dark garage and night clips.
- **Snapshots.** Save the current frame, one camera or all of them, stamped with date, time, speed and location.
- **Export video.** Save a clip of any camera, or a grid of four (2 × 2) or six (3 on top, 3 below) cameras with your choice of camera in each place, or the **map** (street map, route and the car's moving position) in any place, in Standard or High quality (up to 4K; 3840 × 2160 when the cameras record 1920 × 1080) (10 s to 5 min). To export an exact part, press **Set start** and **Set end** (or the I and O keys); the part shows on the timeline and the export uses it. Optionally include the drive data in a Tesla-style bar underneath the picture: gear, speed, turn signals, steering, brake and accelerator pedals, Autopilot and g-force, plus time and location. Untick it for the plain footage.
- **Manage the drive.** Storage overview, multi-select, Export, Move (copy, verify, then remove, e.g. to a NAS) and Delete. Exports keep Tesla's folder layout.
- **Light and dark themes**, and it installs as an app.

## What's new in 1.24

- **Move compares contents before deleting.** Each copy is read back and compared with the original, and the original is removed only when they match. Before, only the file sizes were compared. This takes longer, so there's a tick box in the Move window to turn it off; it's on every time by default. Export and Copy are as fast as before.

## What was new in 1.23

- **One job at a time.** While footage is being moved, copied or deleted, the rest of the app is switched off, and closing the tab asks first. Before, opening another folder during a move could remove the new copies instead of the originals.
- **Clearer result** when a drive can't be written to: the app says the footage was copied but the originals couldn't be removed.
- **Safari:** exported videos now include Night view and the dark map.
- **Export video** waits when you switch to another tab and carries on when you come back.

## What was new in 1.22

- **Move is safer (Chrome and Edge).** An original is removed only when a separate, checked copy of it exists. Move now refuses a destination where the footage already is (before, this could delete the footage), never writes over existing files, and leaves any file it didn't copy on the drive.
- **Export video:** always records at normal speed whatever the playback speed, ignores keyboard shortcuts while recording, no longer flashes black where one-minute files join, and Stop works while the export is getting ready.
- **Playback** skips a minute whose cameras are all damaged instead of stopping there.
- A blank, damaged clip is no longer reported as encrypted by Tesla.
- **Find hard braking** skips encrypted clips and uses much less memory.
- App updates no longer clear the offline storage of other web apps on the same site.

## What was new in 1.21

- **Encrypted clips are recognised.** Tesla can encrypt dashcam and Sentry recordings on the USB drive (Controls > Safety > Encrypt Dashcam Recordings), and only Tesla can unlock them. Instead of calling these clips damaged, the app now says they're encrypted and explains what to do: unlock them at [dashcam.tesla.com](https://dashcam.tesla.com) or with the padlock in the car's Dashcam Viewer, then open the unlocked files; or turn encryption off for new recordings.
- Camera messages no longer overlap the camera name on small tiles.
- A note under Open folder explains that when a browser says "Upload", it's only the browser's wording: footage stays on the device.

## What was new in 1.2

- **Export video as a grid of 4 or 6 cameras** (2 × 2, or 3 on top and 3 below), with your choice of camera for each place.
- **Map in the grid:** any place in a grid export can show the street map with the route and the car's position and heading (needs GPS drive data).
- **High quality grid export, up to 4K:** 3840 × 2160 when the cameras record 1920 × 1080, never enlarged past the footage.
- **Accelerator pedal** in the drive data panel and in the exported drive data bar, next to the brake.
- **Trim before export:** Set start and Set end (keys I and O) mark the exact part to export, shown on the timeline.
- **FSD, Autopilot or manual:** coloured bands under the timeline show how the car was being driven, with each one's share of the drive.
- **Link preview:** sharing the link in Viber, Messenger, WhatsApp and others now shows the title, a short description and a picture.

## What was new in 1.1

- **Export video** with an option to include the drive data bar (gear, speed, signals, steering, Autopilot, g-force, time and place).
- Drive data now also read from **HEVC (H.265)** footage, and from drives that start while parked.
- Map: OpenStreetMap on the website; CARTO street map when a free CARTO key is set (CARTO now requires one).
- Clearer wording; folder picking noted for iPadOS 18.4 and newer.

Version 1.0 was the first public release: synced playback, drive data and route map, hard-braking and jolt markers, night view, snapshots, storage overview, export, move and delete, light and dark themes, installable web app and the native Mac app.

## Which browser can do what

| | Chrome / Edge | Safari / Firefox |
|---|---|---|
| Watch, drive data, snapshots | ✓ | ✓ |
| Export to a folder, Move, Delete | ✓ (after you allow folder editing) | — |
| Download incidents as zip | ✓ | ✓ |

Use **Open folder** and pick the `TeslaCam` folder on your USB drive. Delete in the browser is permanent, because browsers can't use the Trash; export first if you may need the files.

## Install as an app

- **Chrome / Edge (Mac, Windows):** click **Install app** in the top bar, or the install icon in the address bar.
- **Safari on Mac (macOS Sonoma or newer):** File → **Add to Dock**.
- **iPad / iPhone (Safari):** Share → **Add to Home Screen**.

Once installed it opens in its own window and works offline (map pictures need internet).

## Mac app

A native Mac version with the same features, plus Move to Trash and a normal Save window for snapshots. It uses the web app in this repo as its page, so both stay in step.

```
git clone https://github.com/jerometan1/teslacam-ph.git
bash teslacam-ph/mac/build.sh
```

Needs Xcode Command Line Tools (`xcode-select --install`). The script builds **TeslaCam PH.app**, copies it to Applications and opens it.

## Privacy

Everything runs on your own computer. Videos are read straight from your drive and are never uploaded. The only outside requests are map pictures (OpenStreetMap, or CARTO when a key is set) and the page font. Asking for map pictures shows the map service roughly which area the map covers.

## Repository layout

| Path | What it is |
|---|---|
| `index.html` | The app (web and Mac) |
| `leaflet.js` | Map library |
| `manifest.webmanifest`, `sw.js`, `icons/` | Install-as-app support and offline use |
| `mac/` | Native Mac shell: `main.swift`, `Info.plist`, `AppIcon.icns`, `build.sh` |

The website is served by GitHub Pages straight from this repo; there is no build step.

## Credits

- Created and maintained by [Jerome Tan](https://github.com/jerometan1).
- Built with [Claude](https://claude.ai), an AI assistant by Anthropic.
- Maps: [Leaflet](https://leafletjs.com), © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, © [CARTO](https://carto.com/attributions).
- Drive-data format: Tesla's published [dashcam tools](https://github.com/teslamotors/dashcam).

## Disclaimer

TeslaCam PH is an independent project and is not affiliated with, endorsed by or connected to Tesla, Inc. "Tesla" and "TeslaCam" are trademarks of Tesla, Inc. Drive-data readings and braking/jolt markers are for reference only.

## License

MIT, see [LICENSE](LICENSE).
