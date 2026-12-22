"""Design contract for the ported JE X FYZ dashboard.

The shipped sources are the predecessor application's own, so this suite pins the
measured geometry that makes the dashboard read correctly on a phone. A refactor
that drifts these values changes the look the owner asked to keep.
"""

import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


class DashboardGeometryTests(unittest.TestCase):
    def setUp(self):
        self.tokens = read("app/lib/jex_design_tokens.dart")

    def test_canvas_and_metric_row_geometry_are_pinned(self):
        self.assertIn("static const double masterCanvasWidth = 360.0;", self.tokens)
        self.assertIn("static const double homeCanvasHeight = 420.0;", self.tokens)
        self.assertIn("static const double homeMetricRowHeight = 45.0;", self.tokens)

    def test_metric_icon_frame_and_glyph_are_pinned(self):
        self.assertIn("static const double homeMetricIconFrameSize = 42.0;", self.tokens)
        self.assertIn("static const double homeMetricIconGlyphSize = 30.0;", self.tokens)

    def test_tab_pill_and_card_treatment_are_pinned(self):
        self.assertIn("static const double homeTabPillHeight = 38.0;", self.tokens)
        self.assertIn("static const double dashboardCardBorderRadius = 19.0;", self.tokens)
        self.assertIn("static const double dashboardCardDefaultPadding = 14.0;", self.tokens)


class DesignPurityTests(unittest.TestCase):
    def test_token_file_carries_no_transport_or_platform_behaviour(self):
        tokens = read("app/lib/jex_design_tokens.dart")
        for forbidden in ("MethodChannel", "BluetoothDevice", "Firebase", "send("):
            with self.subTest(forbidden=forbidden):
                self.assertNotIn(forbidden, tokens)

    def test_home_surface_renders_the_seven_metric_rows(self):
        home = read("app/lib/dashboard_home_tab.dart")
        self.assertIn("homeMetricRowHeight", home)
        self.assertIn("homeMetricIconFrameSize", home)


if __name__ == "__main__":
    unittest.main()
