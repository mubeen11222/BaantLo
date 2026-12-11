# AGENTS.md — BaantLo Development & AI Coding Rules

This file defines the mandatory rules, architecture, and design standards for **BaantLo** (*"Jo pada hai, BaantLo!"*). All AI coding agents (including Antigravity) and all three team members (**Mubeen**, **Sharjeel**, and **Owner**) must follow these guidelines to keep the codebase consistent and conflict-free.

---

## 1. Project Overview
- **App Name:** BaantLo
- **Tagline:** *Jo pada hai, BaantLo!*
- **Type:** Peer-to-peer (P2P) local rental marketplace (Mobile Computing semester project)
- **Tech Stack:** Flutter & Dart, Git/GitHub
- **Locale & Currency:** Pakistan (`PKR` / `Rs`), with Islamabad sectors (e.g., F-9, F-10, F-8, G-9, E-7) used for sample/mock data.
- **UI Reference:** Refer to `docs/baantlo_prototype.html` (if present in the repo) for the approved layout, screen flow, and component hierarchy.

---

## 2. Strict Design System & Color Palette
Never hardcode hex colors inside screens or widgets. Always reference `lib/theme/app_colors.dart` and `Theme.of(context)`.

| Role | Hex Code | Flutter Constant | Usage |
| :--- | :--- | :--- | :--- |
| **Primary** | `#173F35` | `AppColors.primary` | App bars, primary buttons, headings, active nav icons, dark cards |
| **Secondary** | `#2E7D5B` | `AppColors.secondary` | WhatsApp buttons, active filter chips, map price pins, verified badges |
| **Background** | `#F4F5EF` | `AppColors.background` | Default `Scaffold` background, subtle input fills |
| **Accent** | `#F2B66D` | `AppColors.accent` | Raised center `+` (Rent Out) button, promo CTAs, rating badges, unread dots |
| **Surface** | `#FFFFFF` | `AppColors.surface` | Cards, bottom navigation bar, bottom sheets |
| **Border** | `#E5E7DF` | `AppColors.border` | Subtle card outlines and dividers |

- **Typography:** Clean sans-serif (`Inter` via `google_fonts` or default clean Material 3 typography).
- **Border Radius:** Use consistent rounded corners (`12`–`16` for cards/inputs, `20`–`24` for bottom sheets/CTAs).

---

## 3. Project Folder Structure
Strictly follow the existing `lib/` structure. Do not invent new top-level folders without team agreement.

```text
lib/
├── main.dart
├── theme/       # app_colors.dart, app_theme.dart
├── models/      # Data classes (rental_item.dart, category.dart, chat_message.dart, etc.)
├── data/        # Mock/seed data (mock_items.dart, mock_chats.dart) separated from UI
├── widgets/     # Shared reusable UI components (item_card.dart, bottom_nav.dart, whatsapp_sheet.dart)
└── screens/     # Feature screens (home_screen.dart, category_screen.dart, item_detail_screen.dart, map_screen.dart, add_item_screen.dart, chat_list_screen.dart, chat_thread_screen.dart, profile_screen.dart)
```

---

## 4. Core Navigation & Screens
The app uses a persistent 5-slot Bottom Navigation Bar:
1. **Home:** Search bar, promo banner, 6-category grid (`Cars & Bikes`, `Power Tools`, `Devices & Cameras`, `Speakers & Projectors`, `Camping & Sports`, `Ladders & Home`), and "Trending Near You" list.
2. **Map:** Nearby rental items displayed as interactive price pins with a bottom preview card.
3. **Rent Out (`+`):** Prominent raised center button in `#F2B66D` with `#173F35` icon that opens the "List an Item for Rent" form.
4. **Chat:** In-app messaging list and thread screen, with a **WhatsApp Handoff** option so users can switch to WhatsApp directly.
5. **Profile:** User stats, "My Listings", and "My Rentals" tabs.

**Secondary Screens:**
- **Category Screen:** Opens when a category card on Home is tapped; includes sort chips (`Nearest`, `Lowest Price`, `Top Rated`).
- **Item Detail Screen:** Shows item info, interactive rental day calculator, owner card, and sticky bottom bar with **Chat in App** (`#173F35`) and **WhatsApp** (`#2E7D5B`).

---

## 5. Flutter & Dart Coding Standards
- **Naming Conventions:**
  - Files: `snake_case.dart` (e.g., `item_detail_screen.dart`)
  - Classes & Widgets: `PascalCase` (e.g., `ItemDetailScreen`)
  - Variables & Functions: `camelCase` (e.g., `calculateTotalRent`)
- **Widget Hygiene:**
  - Use `const` constructors wherever possible.
  - Break large `build()` methods into smaller private helper widgets or reusable components in `lib/widgets/`.
  - Keep business logic and mock data out of UI files so backend integration (Firebase/Supabase/REST) is straightforward later.
- **Null Safety & Clean Code:**
  - Write strict null-safe Dart. Avoid `!` (force unwrap) unless guaranteed non-null.
  - Run `flutter analyze` and fix warnings before committing.

---

## 6. Team Collaboration Rules (Mubeen, Sharjeel & Owner)
To prevent merge conflicts when all 3 members use AI assistants:
1. **Branching:** Never push directly to `main`. Create feature branches named `<member>/<feature>` (e.g., `mubeen/home-screen`, `sharjeel/map-screen`).
2. **Scoped Edits:** Only modify files related to your assigned screen/feature.
3. **Shared Files Lock:** Do **not** refactor `lib/theme/`, `lib/models/`, or `lib/main.dart` unless explicitly asked or coordinated with the team.
4. **No Silent Package Additions:** Do not add new dependencies to `pubspec.yaml` without stating why and confirming with the developer.

---

## 7. Instructions for AI Agents (Antigravity)
- **Read First:** Always inspect existing files in `lib/theme/`, `lib/models/`, and `lib/widgets/` before writing new code—reuse existing components instead of duplicating them.
- **Stay Consistent:** Match the exact color palette, spacing, and naming conventions defined above.
- **Keep It Modular:** When building a screen, wire it to the shared models in `lib/models/` and mock data in `lib/data/` so all 3 team members' screens work together seamlessly.
- **Ask Before Breaking Changes:** If a task requires changing a shared model or navigation route, explain the change first before editing.