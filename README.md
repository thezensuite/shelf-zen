<p align="center"><img src="Resources/AppIcon.png" width="108" alt="ShelfZen icon"></p>
<h1 align="center">ShelfZen</h1>
<p align="center">Collect files from different folders and drag them out together.</p>
<p align="center">macOS 14+ · English · GPL-3.0-only</p>

<!-- zen-downloads -->

## Use

Drag files in Finder. Drop them on the shelf above the bottom edge of the screen. Repeat from other folders. Move away and hover over the count to expand it. Scroll sideways for more files. Hover over a file to reveal the eye for preview and × to remove its reference. Long names with a shared prefix show their distinct endings. Hover for the full path.

Drag a file icon or **Drag all** to a copy-compatible destination. Only a successful copy reported by macOS clears the dragged selection. This does not confirm that an asynchronous import finished. Canceled and refused drops keep the selection. The shelf holds paths in memory until quit. Moving a source elsewhere can invalidate its reference. File promises and plain text are unsupported.

Click the menu bar icon to open the shelf manually. Press Escape to dismiss or ⌘, for Settings. Right-click for **Show Shelf**, **Settings…** or **Quit**. **Shelf** controls file names. **System** contains login and update settings.

## Build and test

Use Xcode 15.4 or later. Run from the repository root.

```sh
swift test
swift test -c release
python3 -B Tests/test_release.py
./build.sh
```

The ad hoc signed app and disk image are in `dist/`. This build has no Apple notarization. See the [device E2E guide](Tests/E2E.md). The unit tests use synthetic data and invisible test windows. The live smoke check opens the actual panel and settings.

## macOS compatibility

No Accessibility grant is required. Automatic presentation checks the drag pasteboard for file URLs during a mouse gesture. The panel follows the pointer display during collection and uses its visible frame. See the device guide for focus, Spaces and Dock checks. macOS 15, 26 and 27 have reviewed visual references. Other majors require ZEN_SNAPSHOT_OUTPUT pointing to a writable directory for render-only tests until their own references are reviewed.

## Development

Keep [ZenApp.json](ZenApp.json), `Info.plist` and the task tabs aligned. Follow the [ZenKit conventions](https://github.com/thezensuite/zen-kit/blob/ecd4b0d5fe8db76eda55b4eb88c61ca8e301ee9b/DESIGN.md). After resolving packages run `python3 -B Tests/verify_app.py` from a Git checkout. For intended visual changes, run `ZEN_RECORD_SNAPSHOTS=1 swift test --filter SettingsTests`, review the images and rerun `swift test`.

## Release on Apple silicon

1. Review `Resources/Icon.json`, regenerate assets with `swift .build/checkouts/zen-kit/Sources/ZenIcons/main.swift Resources` and set a unique symbol name in `ZenApp.json`.
2. Verify your repository, origin and bundle ID. Run `swift build`. The SwiftPM artifact contains `bin/generate_keys`. Run it once with `--account com.thezensuite.ShelfZen` on the signing Mac. Keep the private key in Keychain. Put only the public value in `SUPublicEDKey` and add `updates` to the capabilities. Set `SUEnableAutomaticChecks` and `SUAutomaticallyUpdate` to true when desired. Keep the feed verification flags enabled.
3. Commit on a feature branch containing the latest remote main. Keep the download marker above until the first release. Rehearse locally with `./release.py minor`. The first minor release advances 0.0.0 to 0.1.0.
4. When approved, run `./release.py minor --publish --notes /path/to/notes.md` with English notes. The script verifies the signed candidate, waits for CI, checks the draft, advances main, publishes and verifies public assets. Use `./release.py --publish --resume DIR` to retry a prepared candidate.

Publication requires a clean checkout, GitHub CLI access, a matching signing key and an Apple silicon Mac. Sparkle signatures and Apple notarization are separate.

## Standalone app and library

The ShelfZen executable and an embedding host use the same ShelfZenModule library product.
Import ShelfZenModule and ZenModule, then register ShelfZenModule() with ZenModuleHost.
Registration is inert. Start shared services once in the host, enable the module explicitly,
and await disable or shutdown before discarding it. Embedded settings use an isolated domain.
The standalone launcher retains the existing app identity, updater and settings.
Use the full ZenKit revision in Package.swift across all feature dependencies until the module API is tagged.

## License

ShelfZen is licensed under the [GNU General Public License, version 3 only](LICENSE) (`GPL-3.0-only`). See [NOTICE](NOTICE) for the original ZenTemplate MIT terms. Each [release](https://github.com/thezensuite/shelf-zen/releases) provides source archives for that version.
