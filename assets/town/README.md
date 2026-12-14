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
