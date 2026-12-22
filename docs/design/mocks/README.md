# Design mocks

HTML mocks authored at the 360 dp design canvas. They exist so a layout is
agreed as a picture before it is written as widgets.

## Render a mock

```bash
python3 docs/design/mocks/render.py home_direction_c.html --width 360 --height 800
```

The default `--scale 3` produces 1080 × 2400 px, the same grid as the 3× goldens
in `app/test/ui/golden/goldens/`. That is what allows a direct comparison:

```bash
python3 scripts/ui_diff.py mock.png app/test/ui/golden/goldens/session_ready.png --out diff.png
```

## Files

| File | Purpose |
|---|---|
| `home_direction_c.html` | Home direction C: predecessor composition with instrument readings, rail ladder and thermal trend |

A mock is a design artefact, not evidence that the app renders it. Only a
golden frame or a captured device screenshot is evidence.
