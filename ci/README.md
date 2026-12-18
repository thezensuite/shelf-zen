# Manual releases

Pull requests run unprivileged checks. Merging does not sign, tag or publish.
Keep the tracked version and build at the initial stable release. Version bumps
apply only to a disposable checkout. Preserve the bundle ID, public key and
original appcast.xml feed. Do not use local publication after enrollment.

1. Protect main and require all three test jobs. Restrict the release environment
   to the main branch. In that environment only, configure APPLE_P12_BASE64,
   APPLE_P12_PASSWORD, APPLE_TEAM_ID, ASC_KEY_BASE64, ASC_KEY_ID, ASC_ISSUER_ID
   and this product's SPARKLE_PRIVATE_KEY. Never commit or log credentials.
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
