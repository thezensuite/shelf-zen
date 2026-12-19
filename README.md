<p align="center"><img src="Resources/AppIcon.png" width="108" alt="ShelfZen icon"></p>
<h1 align="center">ShelfZen</h1>
<p align="center">Collect files from different folders and drag them out together.</p>
<p align="center">macOS 14+ · Apple silicon · English · GPL-3.0-only</p>

[Download ShelfZen 0.1.0](https://github.com/thezensuite/shelf-zen/releases/download/v0.1.0/ShelfZen-0.1.0-arm64.dmg) · [SHA-256 checksum](https://github.com/thezensuite/shelf-zen/releases/download/v0.1.0/ShelfZen-0.1.0-arm64.dmg.sha256)

## Use

Drag files in Finder. Drop them on the shelf at the middle of the right edge (left when the Dock is on the right). Repeat from other folders. Move away and hover over the count to expand it. Scroll vertically for more files. Double-click a file to preview it. Hover and click × in the top-right corner to remove its reference. Long names with a shared prefix show their distinct endings. Hover for the full path. Local photos and videos use Quick Look thumbnails when available. Other items use file icons.

In Finder, right-click one or more files and choose **Services → Add to ShelfZen**. macOS controls placement and visibility of Services. If hidden, enable the service in System Settings → Keyboard → Keyboard Shortcuts → Services.

The standalone app starts with its Dock icon hidden. Turn on **Show Dock icon** in Shelf settings to see the current count, drop files onto the icon or click it to open the shelf.

Click to select a file. Command-click to toggle individual files or Shift-click to select a range. Drag a selected file or the numbered stack to copy the selection in shelf order. Drag an unselected file to copy just that file. With no selection, the **All** stack copies the entire shelf.

Click **…** or right-click an item for Quick Look, Select All, Remove Selected, Clear Shelf and Undo Removal. With the shelf focused, use Space to preview, ⌘A to select all, Delete to remove the selection, ⌘Z to restore the previous removal and Escape to clear the selection. After clearing, click **Undo** within six seconds or right-click the menu bar icon and choose **Undo Removal**. Up to 20 removals are kept in memory until quit. Undo only restores shelf references and selections. Copies already made at the destination stay there.

Drop files on a copy-compatible destination. Only a successful copy reported by macOS clears the dragged selection. This does not confirm that an asynchronous import finished. Canceled and refused drops keep the selection. The shelf holds paths in memory until quit. Moving a source elsewhere can invalidate its reference. File promises and plain text are unsupported.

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

Use the product signing Mac. Keep the Sparkle private key in Keychain under the bundle ID. Confirm the pinned public key matches before signing. Set `SIGN_IDENTITY` to the Developer ID Application identity and `NOTARY_PROFILE` to your local notarytool profile name.

1. Commit on a clean feature branch containing the latest remote main. Run `./release.py minor` for a local Sparkle rehearsal or add `--notarize` to test Apple notarization.
2. With publication approved, run `./release.py minor --publish --notes /path/to/notes.md`. Use English notes with source and build links. Choose a patch or major bump instead when appropriate.
3. After the script pushes the version commit, run `gh workflow run build.yml --ref "$(git branch --show-current)"` if no pull request is open. The script waits for matching CI, checks the draft, fast-forwards main and verifies the published assets. To continue an interrupted publication with the same signed candidate use `./release.py --publish --resume DIR`.

## Standalone app and library

The ShelfZen executable and an embedding host use the same ShelfZenModule library product.
Import ShelfZenModule and ZenModule, then register ShelfZenModule() with ZenModuleHost.
Registration is inert. Start shared services once in the host, enable the module explicitly,
and await disable or shutdown before discarding it. Embedded settings use an isolated domain.
The standalone launcher retains the existing app identity, updater and settings.
Use the full ZenKit revision in Package.swift across all feature dependencies until the module API is tagged.

## License

ShelfZen is licensed under the [GNU General Public License, version 3 only](LICENSE) (`GPL-3.0-only`). See [NOTICE](NOTICE) for the original ZenTemplate MIT terms. Each [release](https://github.com/thezensuite/shelf-zen/releases) provides source archives for that version.
