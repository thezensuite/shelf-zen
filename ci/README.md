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

1. Protect main and require all three test jobs. Restrict the release environment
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

## Zen Suite plugin

After a successful standalone publication, the independent plugin workflow builds a universal API 1 module from the exact release tag. It signs and notarizes with the protected release environment, verifies loading on Apple silicon and Intel, then attaches the module without replacing any existing file. A separate registry job announces the digest using GitHub OIDC. A plugin failure does not block the standalone update.

For initial enrollment, verify the original signed v0.1.0 distribution and run **Zen Suite plugin → attach** once on protected main. Before retrying, inspect the latest release and the signing and attachment jobs. An existing module needs only the registry notification.
