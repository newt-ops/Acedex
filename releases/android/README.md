# Acedex Android Releases

Local folder for signed release APK builds before uploading to **Acedex Console** (`/admin/store/acedex/releases/new`).
APK binaries are gitignored and hosted on `https://cdn.alpha-cut.com`.

## Naming Convention
`<slug>-v<versionName>-<abi>.apk`

Examples:
- `acedex-v2.5.1.apk` *(production universal release)*
- `acedex-v2.5.1-beta.apk` *(beta release built with `--dart-define=ACEDEX_BETA=true`)*
