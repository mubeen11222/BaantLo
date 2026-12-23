# BaantLo functionality review

## Margalla redesign

All 29 Flutter tests passed. The feed tests covered 320, 390 and 440 logical pixels, including price sorting, search, clearing search and keeping the active category selected after collapsing the filters. In Chrome, a guest could open a rental, switch categories and return from the Chat sign-in screen with the previous filter intact. The rating, location and chat icons rendered correctly on the listing detail page after switching to Material icons. Listings without a usable photo still show a fallback.

## Earlier functionality retest

All 28 Flutter tests passed. Flutter analysis reported no issues. The release web build succeeded with a Cupertino icon font warning. No broken icon was confirmed. The local PostgreSQL checks passed against an empty, disposable PGlite database with simulated Supabase roles.

**Deployment status** — Migration 006 was prepared and tested locally. The subsequent Supabase screenshot showed a successful SQL execution. The hosted rules were not independently verified. The updated client refuses to fall back to a destructive delete if the removal function is missing. Owners can still pause listings.

## Changes and evidence

| Area | Result |
| --- | --- |
| Wrong listing after refresh | Removing B from a two-item mock response leaves “Item not found” and no booking button. Missing chat and pin IDs no longer fall back to the first entry. |
| Errors and recovery | Simulated listing, rental and chat failures displayed retry controls. Successful retries restored data or a genuine empty state. |
| Listing history | The local database blocked removal during pending and accepted rentals, archived a listing with history, retained chats and bookings, and deleted an unused listing. |
| Booking integrity | Local tests covered self-booking, unavailable items, inclusive pricing, overlapping date ranges from different renters, cancellation and status transitions. A PostgreSQL exclusion constraint enforces non-overlap. Simultaneous transactions were not exercised in the single-connection test engine. |
| Guest privacy | Guest queries omit phone numbers. The local database allowed public names and denied phone and email reads. Flutter now bundles only the public configuration. The release scan found no database password or private environment file in 47 files. |
| Maps and distances | Chrome showed 5.9 km for Sketch on the map and in its details. Open Map highlighted the correct pin and restored its preview. Cards and Nearest sorting use the same calculation from a profile sector or the default F-9 reference point. No GPS permission is needed. |
| Location filter | The F-10 test returned only the matching listing in the home results, category count and category list. The map uses the same location filter. |
| Contact and trust | Invalid or missing owner numbers no longer produce a placeholder contact. Guest WhatsApp prompts preserved the map selection. Chrome showed the owner name without a fabricated verification badge, response time or owner rating. |
| Chat lifecycle | Simulated late messages and delayed loading after a tab change did not send read receipts or reopen a subscription. |
| Other flows | Mock HTTP and widget tests covered signup and login validation, logout, listing publication and edits, image upload requests, profiles, booking actions, chat requests and location lookup fallback. |

## Repeat the checks

Run from the project root with the public configuration described in the README.

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub
npm.cmd install --prefix .dart_tool/qa --ignore-scripts @electric-sql/pglite@0.6.4
node test/marketplace_db.mjs
```

The database test applies migrations 001 through 006, repeats 006, and checks simulated guest, owner and renter behavior. The npm package is test-only and is removed by Flutter clean.

## Remaining limits

No hosted database changes, real bookings, uploads, deletions or messages were made. Live two-account realtime delivery, email verification, remote storage permissions, external WhatsApp launch and native device builds remain unverified.

An earlier build contained the private environment file. If it was distributed, replace the old build and rotate the database password. This review did not change the password.
