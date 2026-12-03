# Logo

The WholesaleMate logo: a white ledger on a Ledger Violet tile, set beside the name in outlined Inter ExtraBold.

## Use

- Use the files in the Logos group. Never rebuild the lockup from live text.
- `wholesalemate-lockup` on white, `canvas` or `store-tint`; `wholesalemate-lockup-white` on `nav-surface` and other dark grounds; `-mono` only where violet cannot print.
- The tile alone (`wholesalemate-tile`) where the name is already nearby: app headers, avatars, social profiles.
- Clear space: a quarter of the tile's height on every side.
- Minimum: lockup 120px wide, tile 24px, glyph 16px.

## In Flutter

Use `BrandTile` from `lib/widgets.dart`: a flat `brand-solid` tile with 29% corners and the white ledger (`LedgerGlyph`) at 60% of its height. Navigation uses the 38px default beside the name at 17px weight 800, tracking −0.3; the sign-in lockup uses 44px and the splash 56px, both with `glow: true` (`shadow-logo`). Never use `Icons.storefront_outlined` as the logo.

## The consumer provides

A plain ground of known colour, and the right file for it.
