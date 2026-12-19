# Acedex Android Releases

Local folder for signed release APK builds before uploading to **Acedex Console** (`/admin/store/acedex/releases/new`).
APK binaries are gitignored and hosted on `https://cdn.alpha-cut.com`.

## Naming Convention
`<slug>-v<versionName>-<abi>.apk`

Examples:
- `acedex-v2.5.1-arm64-v8a.apk` *(modern 64-bit phones — recommended default)*
- `acedex-v2.5.1-armeabi-v7a.apk` *(older 32-bit phones)*
- `acedex-v2.5.1-x86_64.apk` *(emulators)*
- `acedex-v2.5.1-universal.apk` *(single fat build)*
