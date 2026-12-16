# NOX modification notes

## Applied in this pass
- Display name: NOX; bundle identifier: `com.phucphan.nox`; product name: `nox`.
- Added shared Xcode scheme `NOX`.
- CI uses `macos-15`, locates the Xcode project beneath `source/`, builds unsigned, and packages `nox.app` into `NOX-unsigned.ipa`.
- Removed the embedded GitHub PAT from `LicenseManager.swift` and removed the Authorization header. The existing GitHub-backed licensing logic is therefore not functional and must be replaced with a server-side license API before release.
- Added `NOX_LICENSE_SERVER_URL` placeholder in Info.plist. Replace `https://YOUR-NETLIFY-SITE.netlify.app` before release.
- Disabled privileged/exploit execution entry points in `App.swift` for this build.
- Added NOXAvatar and NOXBackground asset sets from the supplied artwork and updated AppIcon artwork.

## Not implemented in this safe pass
- Full NOX redesign of HOME/PATCH/ADMIN/INFO and the new splash/license activation flow.
- MockAPI/Netlify license validation and maintenance backend, PostgreSQL schema/functions, and Web Admin.
- A patch engine for game modification/cheat packages (AimBody/AimLock/Antiband). The bundled `.3105` data files are not wired to execution by this pass.
- Detailed secure patch transaction/restore implementation.

## Release configuration
1. Set `NOX_LICENSE_SERVER_URL` to the real HTTPS Netlify domain in `Info.plist`.
2. Implement the server-side license endpoint and keep credentials only in Netlify environment variables; never ship PATs in the IPA.
3. On GitHub Actions, run workflow `Build NOX unsigned IPA`; artifact name is `NOX-unsigned`.
4. Validate archive signing separately. This workflow intentionally produces an unsigned IPA.
