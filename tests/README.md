# Repository tests

- `tests/repository/` — layout, inventory, link, skill-mirror and workflow contract checks. Run with `python3 -m unittest discover -s tests/repository`.
- `tests/app/` — host-side app helpers that are not Flutter widget tests.
- `tests/firmware/` — host-side firmware helper tests. They do not compile the Arduino sketch.
- `tests/integration/` — cross-layer checks.

Flutter widget and golden tests live in `app/test` and run through `flutter test`.
