# Verified releases

Product changes on protected main request a patch rehearsal automatically.
The dispatcher cannot publish. Inspect the separate signing run and record
its ID. Documentation, test and workflow changes alone do not trigger signing.
For manual recovery, check existing runs and Apple submissions first. Use
the explicit **publish** operation only after approving the verified bytes
for the current main commit. Never rerun signing to repair a website delay.

Pull requests run unprivileged checks. Merging never publishes a release.
Keep the tracked version and build at the initial stable release. Version bumps
apply only to a disposable checkout. Preserve the bundle ID, public key and
original appcast.xml feed. Do not use local publication after enrollment.

1. Protect main and require all five test jobs. Restrict the release environment
   to the main branch. Grant only this repository access to the existing
   organization envelope ZEN_APPLE_ENVELOPE_V1. Put ZEN_APPLE_RELEASE_KEY_V1
   and the app-specific SPARKLE_PRIVATE_KEY in the release environment only.
   Never commit or log credentials.
2. In Actions, dispatch macOS on main with operation rehearse, the exact main SHA,
   the latest stable tag including v, and the approved bump. Matching pull request
   checks can be reused. Otherwise the complete matrix must pass.
3. Review the signed artifact, Apple acceptance and stapled tickets for both the app
   and the DMG, Gatekeeper assessments and both Sparkle signatures. This step
   does not create a release. Retain the successful run ID.
4. Only with publication approval, dispatch publish with identical inputs and
   that rehearsal ID within seven days. It promotes the verified files without
   rebuilding. Check the source tag, latest release, checksum and live appcast.
   Inspect any conflicting draft, tag or Apple submission before a retry.

## Four-Mac utility delivery

The normal path reuses all five PR checks only for a matching Git tree on
protected main. Missing or stale evidence triggers the full test matrix.
These checks are separate from the four delivery jobs.

1. One Mac builds the app and API 1 plugin concurrently in separate directories
   from the same commit and planned version. It fetches the pinned public SDK
   without credentials. One candidate archive carries both files.
2. A fresh Mac verifies the archive, removes the module from the disk image
   input and opens the release keychain once. Apple submissions can overlap.
   Only the standalone update step receives Sparkle credentials. The verified
   manifest covers the app files and any accepted module. App promotion checks
   the entire manifest but uploads only the original standalone files.
3. After rehearsal, a read-only Linux job checks the manifest and stages the
   signed module by artifact ID. Two independent Macs load those exact bytes
   with a clean host, one on Apple silicon and one on Intel. Neither receives
   release credentials. The app can be promoted while these checks run.

Plugin build or notarization failure leaves an app-only candidate. An invalid
archive or changed manifest stops promotion. The shared jobs wait for both
tasks, so a slow submission can delay a rehearsal. A runner failure affects
both tasks on that runner. If no Mac was assigned, verify the runner ID,
step count and signing status before planning a new rehearsal. A partial
retry can preserve the app and deliberately skips plugin signing. Use a
fresh reviewed revision for a full paired rehearsal. Repeated rehearsals of the same SHA skip automatic
plugin submission. Inspect the original run before recovery.

Plugin runs queue in one group. If the plugin finishes first, the
publication event selects its artifact by commit, version, producer run,
attempt, artifact ID and SHA-256. If publication finishes first, the
producer checks the live tag again after both load checks. In either order
the pinned SDK rechecks the stable release and bytes before upload. The
registry receives a notification only after a successful attachment.

If either workflow fails, inspect the app, plugin jobs, Apple submissions
and release assets before recovery. Never rerun signing to retry an upload.
On protected main, dispatch `plugin.yml` with `operation=attach` to reuse
verified bytes or explicitly backfill the latest stable release when no
usable artifact remains. Check for a pending producer first. An existing
asset is never replaced. Candidates expire after seven days.

For a separate nonpublishing test, use `operation=rehearse` and a successful
`standalone_run` on this protected commit. The reserved version `0.0.0` is
excluded from publication.

Keep `ci/paired.py`, `ci/sign-plugin.sh` and `ci/plugin_parallel.py` aligned
with `paired.py`, `sign-plugin.sh` and `parallel.py` in Zen Suite's
`Tools/Plugins/`. Update the SDK revision in both workflows and in
`ci/paired.py` together. Use a protected SDK revision that includes the product in its plugin catalog.
