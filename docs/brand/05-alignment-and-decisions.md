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

## Do in the next release

1. **Adopt Inter.** The app uses the platform's default font (Roboto on Android), the web pages use `system-ui`, and the feature graphic uses Arial. Bundle Inter (SIL Open Font License) in `pubspec.yaml`, set it as the theme's `fontFamily`, and keep `FontFeature.tabularFigures()` on headings and amounts. Bangla keeps falling back to the system's Noto Sans Bengali. Re-export the feature graphic with the name and text in Inter.
2. **Sentence-case eyebrows.** "SECURE WORKSPACE" and "WHOLESALE OPERATIONS, SIMPLIFIED" on the sign-in screen, and "WHOLESALE BOOKKEEPING" on the feature graphic, are typed in capitals. Write them in sentence case ("Secure workspace") and set them in the `eyebrow` style. Keep capitals for table labels (`caps-label`).
3. **Add Inter to the web pages.** `web/privacy.css` now uses the brand colours but still sets text in `system-ui`.

## Later

4. **Flatten the sign-in backdrop.** `_AmbientOrb` draws soft radial violet glows behind the sign-in and splash cards. They are faint, but Impact Sol's proposed rule (P3) is flat colour only. Decide together with Impact Sol's P3.
5. **Fold spacing onto the 4px scale.** The code also uses 6, 10, 14 and 18px gaps. New work uses `space-1` to `space-10`; older screens move over as they are touched.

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
