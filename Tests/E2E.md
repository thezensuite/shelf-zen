# ShelfZen device checks

Use an isolated logged-in test account with no Accessibility grant, a local Finder volume and no other ShelfZen process. Record OS build, architecture, commit, appearance, display arrangement, Dock configuration and initial Show file names value. Use only disposable fixtures. Never send or publish a draft.

## Setup

Run in the checkout with Xcode and SwiftPM available.

```sh
./build.sh
codesign --verify --deep --strict dist/ShelfZen.app
./Tests/Live/smoke.sh
fixture=$(mktemp -d)
mkdir "$fixture/A" "$fixture/B" "$fixture/Out"
printf 'Alpha\n' > "$fixture/A/Alpha.txt"
printf 'Beta\n' > "$fixture/B/Beta.txt"
(cd "$fixture" && shasum A/* B/* > original.sha)
open "$fixture"
open dist/ShelfZen.app
```

The smoke executable must open the shelf and Settings, close them and exit successfully. For **Smoke**, run S01–S04. For **Full**, also run F01–F11. To run a single ID, start empty and repeat S02 when a pair is required. Empty Out before each copy test using only fixture copies.

| ID | Actions | Expected |
|---|---|---|
| S01 | Move a Finder window, drag selected text in TextEdit, then drag Alpha and cancel with Escape and release. Type in the source again. | Only Alpha reveals a shelf. It disappears on cancellation. The source keeps focus. No permission prompt. |
| S02 | Drag Alpha to the shelf. Repeat with Beta from B and then Alpha again. Leave the count and hover over it. | Shelf shrinks after each drop. Two icons in collection order expand on hover. |
| S03 | With the pair, drag Alpha to Out. Drag Beta to Out. Compare each copy with its source using cmp. | Only Beta remains after the first copy. Shelf hides after the second. Copies match. |
| S04 | Immediately after S03, drag Alpha again to the original side target. Repeat after emptying via the All stack. | The full “Drop here” prompt returns at the original position each time. Drop succeeds without moving the pointer upward. Remove Alpha before continuing. |
| F01 | With the pair, cancel the All stack, then drop it on an unsupported toolbar and finally in Out. | Both remain on cancel and refusal. Both copies appear on acceptance and the shelf hides. |
| F02 | With the pair, hover over Alpha and check that only its top-right × appears without moving either file. Double-click Alpha, close preview and remove Alpha with ×. Drag Beta into a new Mail draft and discard it. | Preview shows Alpha. Only Beta remains after removal. Check the attachment and record the destination's copy support. |
| F03 | Repeat S02 on each display, crossing screens mid-drag. Switch Spaces, enter full screen, disconnect the second display, reconnect. Repeat with bottom, left, right and auto-hidden Dock. | One shelf stays reachable with both references. File drags follow the pointer screen. The shelf clears the visible Dock. Record any transient overlap. |
| F04 | Click the status icon, use Escape, reopen and press Command-comma. Toggle Show file names. Inspect both tabs and the pair in light and dark. Right-click the icon. | Escape dismisses. Settings opens on Shelf. Names follow the toggle. Controls are legible. Menu offers Show Shelf, Settings and Quit. |
| F05 | Collect seven distinct temporary files, scroll to the last and remove it. Quit and relaunch. | All seven are reachable. Six remain after removal. Relaunch starts empty. |
| F06 | With the pair, move Alpha inside the test folder using Finder. Try preview and drag, then remove the stale item and restore Alpha. | No crash or unintended file change. Beta remains available. |

| F07 | Collect Alpha, Beta and a third fixture. Click Alpha, then Command-click the third item. Cancel a drag of the selected pair, then drag a selected tile into Out. | The stack count of 2 and two blue outlines appear. Cancellation retains all three and the selection. Only the first and third files reach Out. Beta stays on the shelf. |
| F08 | Restore via Undo Removal. Click Beta, then Shift-click the third item. Press Delete and ⌘Z. Press ⌘A, Space, then Escape. | The range disappears, then returns in order with the selection intact. Preview opens and closes. The copies in Out do not change. |
| F09 | Use … → Clear Shelf. Click Undo. Repeat and wait seven seconds, then use the menu bar icon’s secondary menu → Undo Removal. | Both paths restore all three references. Hover alone never captures shortcuts from Finder. No originals or copies change. |
| F10 | In Finder, select Alpha and Beta and choose Services → Add to ShelfZen. Repeat with the same files. Hover over the count. | Finder stays frontmost. Two unique items appear in a vertical shelf at the right center, or left center with a right Dock. |
| F11 | Enable Show Dock icon, check the count and drop a third fixture on the Dock icon. Click the icon, then disable it again. | The badge increases to three. The icon opens the shelf. Disabling hides the running app icon and keeps the files and menu item. |

## Cleanup and evidence

Run `(cd "$fixture" && shasum -c original.sha)`. Both checks must pass. Restore preferences, Dock, displays and appearance. Quit ShelfZen and discard the temporary fixture folder. Log each ID with pass, fail or blocked and fixture-only screenshots of failures. Link S01 to DragGate, S02/S03/F01/F02 to ShelfTests, F03 to placement and F04 to SettingsTests. Add a regression for each reproducible failure.
