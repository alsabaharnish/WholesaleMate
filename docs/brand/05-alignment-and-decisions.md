# Bringing the product in line

This book sets the standard. The app and its assets, as of release 1.0.0 (build 1), meet most of it already: the corners, button sizes, British spelling, sentence-case buttons, the support address and the "A product of Impact Sol" credit all match. These are the places where they did not, and what is left. Each names the file to change.

## Done on 1 December 2026: colour

Every text colour now has at least 4.5:1 on every ground it is used on, and input borders have 3:1, in both themes. Changed in `lib/theme.dart` and `web/privacy.css` (commit `7a30377` on `release/play-store-1.0.0`):

- `brand` in light: #6559e8 to #5648d8, for text, icons and links. Ledger Violet #6559e8 stays as `brand-solid` for the logo, the app icon, primary buttons and the floating action button, so nothing in the store assets changes.
- `sell` #d03b4c to #b5263a, `payment` #13835f to #006d4e, `warning` #8a5b00 to #845700 in light. Before, sale and payment text fell below 4.5:1 on the canvas and on their own tints.
- Dark `brand-container` #352c86 to #30287c, so violet labels on it pass.
- New `outline` token for resting input borders (#868ba3 light, #6b7190 dark).
- The web pages now use the same ink, link and muted colours as the app.

Still to check by eye on a phone: the customer avatars and report charts in `lib/home_screen.dart` and `lib/reports_page.dart` keep their own fixed colours. They are decorative or carry a legend, so they were left alone.

## Done on 1 December 2026: logo

The app now shows the same logo as the launcher icon and the store listing (on `release/play-store-1.0.0`).

- **Ledger mark in the app.** `BrandTile` and `LedgerGlyph` in `lib/widgets.dart` draw the ledger with the launcher icon's geometry. They replace the Material storefront icon on the sign-in card, the splash and state screens, and both navigation marks.
- **Flat tile.** The tile is filled with `brand-solid` alone, with 29% corners. The gradient is gone; the soft glow (`shadow-logo`) stays on the sign-in and splash tiles only.
- **Endorsement in Impact Sol's colour.** `DeveloperCredit` sets "Impact Sol" at weight 700 in Forest (#194538) on light grounds and Paper (#f7f6ef) in the dark theme and on dark grounds.

## Done on 1 December 2026: type, flat surfaces and copy

The app, its web pages and the feature graphic now follow the rest of this book (on `release/play-store-1.0.0`).

- **Inter everywhere.** Inter (SIL Open Font License) is bundled in `assets/fonts/` as static 400 to 900 weights and set as the theme's `fontFamily` in `lib/theme.dart`; its licence is registered at start-up. The web pages and the web app's first-paint screen load `web/fonts/inter-variable.woff2`. The feature graphic embeds Inter and was re-exported. Bangla and the ৳ sign still fall back to Noto Sans Bengali.
- **Sentence-case eyebrows and tags.** "Secure workspace", "Wholesale operations, simplified", "Invitation-only access", "Live snapshot", "Approval in progress", "Controller workspace" and the feature graphic's "Wholesale bookkeeping" are typed in sentence case and set in the `eyebrow` style (`context.eyebrowStyle`) or as `StatusPill` tags. Small data labels ("Workspace", "Stores", the statement's labels) are typed in sentence case and shown in capitals with `capsLabel()` and `context.capsLabelStyle`.
- **No gradients or glows.** The ambient orbs behind the sign-in, registration and splash screens, the gradient navigation column and selected item, the page-header rule, empty states, stat cards, the controller hero and the calculator display are all flat. The dashboard's dark gradient banner is now a white card with the due in `display`, today's sales on `sell-container` and payments on `payment-container`. The dues banner is flat Ledger Violet with white text only.
- **Tokens in code.** `AppSpace` (the 4px scale), `AppTheme.radiusChip` and `radiusTileRatio`, a 3px `brand` focus ring 2px outside every button, disabled buttons on `hairline` with `subtle` text, secondary buttons with a `brand` border on hover, and `context.motion` / `context.motionFast`, which stop animation when the device asks for reduced motion.
- **Colour meaning.** Stat badges follow `StatTile`: dues in brand, sales in sell, payments in payment. Report charts use the `sell` and `payment` tokens. Customer avatars no longer borrow red or green; all use `brand-container`. Sign-in and registration errors use the `error` notice colours. The printed statement uses the light tokens.
- **Icons.** Every icon is the outlined style; the rounded variants are gone. Selected navigation items keep Material's filled icon.
- **Words.** "Outstanding due" for "receivables", "Control centre", "Sign-in email", "loses access" for "blocked", "retailers" when explaining who customers are, and the matching Bangla (বাকি, সাইন ইন).
- **Web pages.** The privacy and account-deletion pages show the lockup (white in the dark theme), keep lines near 70 characters, use the Info notice and primary button styles, and end with the endorsement line and connect@impact-sol.com.

## Done on 3 December 2026: a livelier, still flat, interface

The screens read as "boring": every surface was the same white card. They now
use the brand's one violet with more confidence, still with no gradients or
glows (on `release/play-store-1.0.0`).

- **Hero panel.** A new `hero` token (#6559e8 light, #4a3fc4 dark) and
  `HeroPanel` in `lib/widgets.dart`: flat Ledger Violet with white text, ruled
  like a ledger page (faint lines and a double margin rule on the right) and
  the ledger mark watermarked in the corner. It carries the dashboard's
  outstanding due, the dues total and the controller's header. This replaces
  the dashboard's white "Live snapshot" card.
- **Branded ground.** `BrandBackdrop` puts a violet ledger band behind the
  sign-in, registration and account-state screens; the wide sign-in screen's
  side panel is Ledger Violet instead of `nav-surface`.
- **Dashboard.** Hero with today's sales and payments; four quick-action
  tiles (record sale, record payment, add customer, calculator); a "Last 7
  days" chart of sales and collections; and a "Since the books opened" card.
  The duplicated "Outstanding due" stat tile is gone.
- **Lists.** Customers are one table-like line each on wide screens; entry
  rows put the store tag on the second line so shop names are not cut; due
  cards label Call and Remind, and Collect carries the payment arrow.
- **Ledger.** One summary card (balance, then sales, received and opening due)
  replaces four separate cards; entry rows keep the amount beside the
  description on phones.
- **Words.** The entries page is titled "Entries", matching the navigation,
  and the dashboard's list is "Recent entries".

## Done on 3 December 2026: harmonised colours

- **Sale and payment.** `sell` is a rose (#be123c light, #fb8ca3 dark) and
  `payment` a teal-green (#0f766e light, #4fd1c0 dark). Crimson against forest
  green looked harsh beside the violet, and on the charts the two were hard
  to tell apart for red-green colour blindness; rose against teal differs in
  blue as well as in red and green. Their containers follow.
- **Neutrals.** `canvas`, `hairline`, `outline` and `subtle` take a slight
  violet tint instead of blue-grey, and `nav-surface` is a violet-black ink
  (#17142e) instead of navy, so the column shares the brand's hue. The dark
  theme's canvas and surface move the same way.
- **Navigation.** The selected item is a soft highlight with a violet marker
  and icon, not a solid `nav-selected` slab: beside the violet hero and
  primary button, a third violet block was too much. `nav-selected` is kept
  as a token but no longer drawn.
- **Checked.** All text pairings 4.5:1 or more and control edges 3:1 or more
  in both themes; the figures are in `tokens.json`.

## Later

1. **Fold spacing onto the 4px scale.** Shared widgets, the sign-in, registration, state and dashboard screens now take their gaps from `AppSpace`. Other screens still use some 6, 10, 14 and 18px gaps and move over as they are touched.
2. **Check ৳ beside Inter on a phone.** Inter has no taka sign, so it comes from the system's Bangla font. Check on a mid-range Android phone that it sits at the same size as the figures beside it.

# Decided

- **The logo stays as it is (1 December 2026).** Three refinements of the ledger were drawn and compared: an amount column, a settled tick and a second book behind. Arnish chose to keep the current mark. The options remain in the canvas "WholesaleMate logo options" for reference; none is approved for use.

# Open decisions

These need an answer from Arnish.

1. **Tagline.** This book makes **Your wholesale ledger, store by store.** (from the feature graphic) the tagline, and treats the sign-in line "Wholesale operations, simplified" as a screen heading only. Confirm, or choose another.
2. **Bangla credit line.** The app's Bangla credit reads "তৈরি করেছে Impact Sol" (made by Impact Sol); the in-app privacy text says "Impact Sol-এর একটি পণ্য" (a product of Impact Sol). Keep both, or use one wording everywhere?
3. **Bangla tagline.** There is no approved Bangla version of the tagline yet.
1. **Motion.** WholesaleMate uses 120 and 220ms; Impact Sol's website uses 140, 200 and 360ms with a different curve. Align the app with Impact Sol, or keep the app's faster timings as a product choice?
2. **Print colours.** CMYK and Pantone matches for Ledger Violet are not recorded. Ask a printer for a proofed match before any printed material. Do not convert by eye.
3. **Impact Sol's open proposals.** Impact Sol's P1 (tone details, including writing money as "Tk 1,000"), P2 (photography), P3 (graphic shapes) and P6 (product endorsements, which suggests the wording "An Impact Sol product") are still proposals. When they are decided, check this book against them. Until then WholesaleMate keeps "A product of Impact Sol" and the ৳ sign, as already chosen for the Play listing and the app.
4. **Version.** Treat this book as version 1.0, dated 1 December 2026, once the decisions above are made.
