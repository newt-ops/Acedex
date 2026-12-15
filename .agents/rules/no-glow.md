---
trigger: always_on
---

# Strictly Zero Glow Effects (Mobile & Web)

Never apply glow effects anywhere in the Acedex Mobile app (`apps/mobile`) or Web portal (`apps/web`):

1. **No Colored Shadows or Halos:** Never use colored `BoxShadow`s (e.g., `accent`, `primary`, `emerald`, `limeHighlight`, `leafHighlight`, `success`, `error`, `Colors.amber`, `shadow-purple-*`, `shadow-emerald-*`, `shadow-teal-*`, `shadow-amber-*`) or `spreadRadius > 0` halos on cards, buttons, toggles, avatars, badges, inputs, modals, or headers.
2. **No Radial Ambient Blur Divs or Drop-Shadow Glows:** Never add blurred ambient glow overlays (`blur-[...]`, glowing `RadialGradient` halos behind UI elements, or `drop-shadow-[...]` color glows).
3. **Permitted Styling Instead:** Use crisp `1px–1.5px` hairline borders (`AppColors.lightLine` / `AppColors.darkLine` / Tailwind `border`), clean solid/gradient fills, and (only for floating dialogs, modal sheets, or raised overlays) subtle neutral black elevation shadows (`Colors.black` / `rgba(15, 23, 42, ...)` at low alpha with `spreadRadius <= 0`). Static cards, buttons, toggles, pills, and badges must have zero glow.
