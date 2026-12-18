# Version Upgrade Requirement

Whenever code changes are made to the Acedex mobile app or web portal, always upgrade the version before finishing or committing:

1. **Mobile (`apps/mobile/pubspec.yaml`):** Bump the semantic version (`major.minor.patch`) and increment the build number (`+buildCode`).
2. **In-App Display (`apps/mobile/lib/features/profile/widgets/about_credits_sheet.dart`):** Update the rendered `vX.Y.Z · Tepi, Ethiopia` label to match.
3. **Web Reference (`apps/web/src/app/privacy/page.tsx`):** Update the `Acedex Mobile (vX.Y.Z)` version reference to match.
