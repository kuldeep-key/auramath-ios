# Town art and content (flag `build_loop`)

Everything the town (Sunny Meadow) draws and serves, taken from the v5
demo (`auramath-demo.vercel.app`, bundle synced 23 Nov 2026) so the app
matches it.

- `clay/` — the mayor's house in parts (`g-*` front-on for the building
  site, `i-*` isometric for the map: walls, roof and chimney at sizes
  1–14), the plot's garden (`surround`), the building site, and the
  scenery kit (`i-kit-*`: trees, bushes, flower beds, rocks).
- `cat/` — the catalogue builds: each finished (`cat-<art>`), its site
  (`-site`), each stage after a piece (`-<piece id>`), and that piece
  built too `-long` or too `-short` (a wrong answer builds it wrong).
- `props/` — the site checks' carts, pegs, bundles of ten and planks.
- `data/sprites.json` — every sprite's file and anchor: `ox, oy` inside
  its `w × h` box, in the demo's units (a sprite is drawn at half that).
- `data/content.json` — builds, pieces, problem templates and number
  sets per band (the demo's copy of `v5/questions/bank.json`,
  PROVISIONAL).
- `data/sitechecks.json` — the site checks (tens and ones).

The art is the demo's own SVG, rasterised to WebP the way the demo does
it at run time (SVG → image → canvas, in Chrome, so the clay lighting
filters render): 2× for map and catalogue sprites, 1.5× for the
front-on house, 1× for the carts. To refresh: take the SVGs from the
design source, render each at its `w × h` from `sprites.json` times
that scale, and keep the file names.

## Stand-in clay art (15 Dec 2026)

The map now wears the look of Apoorv's town mock. He has shared it only
as preview pictures (one town mock and two sheets), not as files, so
what is here is a stand-in until the real files come:

- `clay/n-house*.webp` (the mayor's house on the map: site, walls, roof,
  chimney, finished), `clay/n-folk-*.webp`, `clay/n-hen-*.webp`, and
  `cat/cat-cottage.webp`, `cat/cat-bakery.webp` (the pink house, as the
  demo's bakery is the pink one), `cat/cat-carousel.webp` are cut out of the
  preview sheets (backdrop cleared, anchors set by eye in
  `data/sprites.json`). They are sheet resolution, so they soften when
  the map is zoomed right in.
- The one who walks the lane (`clay/n-folk-c.webp`) is a single picture
  of a step. Its legs are walked in code: cut at the hip and swung from
  it (`FigureRig` in `game/town_sprites.dart`, the measures in
  `game/town_world.dart`). For that its picture carries no shadow; the
  shadow is drawn under it. A real walk cycle from Apoorv replaces this.
- The ground, the lanes, the river, the haze and the scenery (trees,
  bushes, beds, flowers, stones, lamps) are drawn in code
  (`game/town_world.dart`, `game/kit_art.dart`) after the mock.
- Everything else is still the demo's art: the front-on house on the
  building site, every other catalogue build, and the stages of the
  cottage, the bakery and the carousel (only their finished pictures
  are new).
  The old map house parts (`clay/i-*`) and kit (`clay/i-kit-*`) are no
  longer drawn; they stay until the real files replace this.

When the real files come: keep the keys, replace the files, and set each
anchor in `sprites.json`.

## Crops (15 Dec 2026)

A finished vegetable patch is planted: its beds (`clay/n-crop-1..3.webp`,
off the same preview sheet) grow from sprouts to leaves to carrots ready
to pick, on the town's own clock (a stage a minute while the town is
open, not at night). Picking is one question; it earns seeds, and new
sprouts come up.

`data/harvest.json` says what grows where and holds the picking
questions. PROVISIONAL: the wording was written in the app team, the
number sets are the question bank's own (each problem's `numbers_from`),
so every band stays in its range. For the content team to review.
