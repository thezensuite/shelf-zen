<p align="center"><img src="Resources/AppIcon.png" width="108" alt="ShelfZen icon"></p>
<h1 align="center">ShelfZen</h1>
<p align="center">Collect files from different folders and drag them out together.</p>
<p align="center">macOS 14+ · Apple silicon · English · GPL-3.0-only</p>

[Download ShelfZen](https://github.com/thezensuite/shelf-zen/releases/latest)

<details><summary>Initial release archive</summary>

[Download ShelfZen 0.1.0](https://github.com/thezensuite/shelf-zen/releases/download/v0.1.0/ShelfZen-0.1.0-arm64.dmg) · [SHA-256 checksum](https://github.com/thezensuite/shelf-zen/releases/download/v0.1.0/ShelfZen-0.1.0-arm64.dmg.sha256)

</details>

## Use

Drag files in Finder. Drop them on the shelf above the bottom edge of the screen. Repeat from other folders. Move away and hover over the count to expand it. Scroll sideways for more files. Hover over a file to reveal the eye for preview and × to remove its reference. Long names with a shared prefix show their distinct endings. Hover for the full path. Local photos and videos use Quick Look thumbnails when available. Other items use file icons.

Drag a file icon or **Drag all** to a copy-compatible destination. Only a successful copy reported by macOS clears the dragged selection. This does not confirm that an asynchronous import finished. Canceled and refused drops keep the selection. The shelf holds paths in memory until quit. Moving a source elsewhere can invalidate its reference. File promises and plain text are unsupported.

Click the menu bar icon to open the shelf manually. Press Escape to dismiss or ⌘, for Settings. Right-click for **Show Shelf**, **Settings…** or **Quit**. **Shelf** controls file names. **System** contains login and update settings.

## Build and test

Use Xcode 15.4 or later. Run from the repository root.

```sh
swift test
swift test -c release
python3 -B Tests/test_release.py
python3 -B Tests/test_delivery.py
./build.sh
```

The ad hoc signed app and disk image are in `dist/`. This build has no Apple notarization. See the [device E2E guide](Tests/E2E.md). The unit tests use synthetic data and invisible test windows. The live smoke check opens the actual panel and settings.

## macOS compatibility

No Accessibility grant is required. Automatic presentation checks the drag pasteboard for file URLs during a mouse gesture. The panel follows the pointer display during collection and uses its visible frame. See the device guide for focus, Spaces and Dock checks. macOS 15, 26 and 27 have reviewed visual references. Other majors require ZEN_SNAPSHOT_OUTPUT pointing to a writable directory for render-only tests until their own references are reviewed.

## Development

Keep [ZenApp.json](ZenApp.json), `Info.plist` and the task tabs aligned. Follow the [ZenKit conventions](https://github.com/thezensuite/zen-kit/blob/4eb95e10f4e1dd7498ae991f3deb5f611bd3ff14/DESIGN.md). After resolving packages run `python3 -B Tests/verify_app.py` from a Git checkout. For intended visual changes, run `ZEN_RECORD_SNAPSHOTS=1 swift test --filter SettingsTests`, review the images and rerun `swift test`.

## Release on Apple silicon

See [manual release checks and publication](ci/README.md). A merge never publishes a release.

## Standalone app and library

In [Zen Suite](https://thezensuite.com/docs/zen-suite/), turn on **ShelfZen** under **Apps**. Quit the standalone copy first. The shelf works without Accessibility access. Select **ShelfZen → System** in Zen Suite for plugin updates.

The ShelfZen executable and an embedding host use the same ShelfZenModule library product.
Import ShelfZenModule and ZenModule, then register ShelfZenModule() with ZenModuleHost.
Registration is inert. Start shared services once in the host, enable the module explicitly,
and await disable or shutdown before discarding it. Embedded settings use an isolated domain.
The standalone launcher retains the existing app identity, updater and settings.
Use the full ZenKit revision in Package.swift across all feature dependencies until the module API is tagged.

## License

ShelfZen is licensed under the [GNU General Public License, version 3 only](LICENSE) (`GPL-3.0-only`). See [NOTICE](NOTICE) for the original ZenTemplate MIT terms. Each [release](https://github.com/thezensuite/shelf-zen/releases) provides source archives for that version.

## Mac architectures

New builds produce one universal DMG for Apple silicon and Intel Macs.
Earlier downloads with `-arm64.dmg` require Apple silicon. The minimum macOS
version and existing update feed are unchanged.

### Optional product events

This build does not enable product events. If explicitly configured, ShelfZen reports a verified action directly through ZenKit with a standalone or plug-in label. Standalone launch is a separate event. The shared random ID comes from the signed host's local Keychain group. The legacy Suite notification path is mutually exclusive with direct delivery. See [ZenKit configuration](https://github.com/thezensuite/zen-kit/blob/4eb95e10f4e1dd7498ae991f3deb5f611bd3ff14/PRODUCT_EVENTS.md).
