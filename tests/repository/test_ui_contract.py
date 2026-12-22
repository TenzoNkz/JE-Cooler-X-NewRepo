import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


class DashboardTypeContractTests(unittest.TestCase):
    """The predecessor dashboard used uppercase, heavy, tracked labels.

    These pin the type treatment because it is what the dashboard reads like on
    a phone; a sentence-case label silently returns the surface to looking
    unfinished even when the layout is correct.
    """

    def test_section_titles_are_uppercase_and_tracked(self):
        source = read("app/lib/design/widgets/je_widgets.dart")
        self.assertIn("title.toUpperCase()", source)
        # The tracking is pinned as a property, not as a literal: the value may
        # move with the display face, the uppercase tracked treatment may not.
        self.assertRegex(source, r"letterSpacing: 0\.\d+ \* metrics\.scale")

    def test_section_titles_use_the_display_face(self):
        source = read("app/lib/design/widgets/je_widgets.dart")
        section = source.split("class JeSectionTitle")[1].split("class ")[0]
        self.assertIn("fontFamily: JeTypography.display", section)

    def test_body_rows_keep_the_body_face(self):
        source = read("app/lib/design/widgets/je_widgets.dart")
        metric_tile = source.split("class JeMetricTile")[1].split("class ")[0]
        self.assertNotIn("JeTypography.display", metric_tile)

    def test_metric_labels_and_units_are_uppercase_and_heavy(self):
        source = read("app/lib/design/widgets/je_widgets.dart")
        self.assertIn("label.toUpperCase()", source)
        self.assertIn("fontWeight: FontWeight.w900", source)

    def test_row_and_choice_titles_are_uppercase(self):
        source = read("app/lib/design/widgets/je_controls.dart")
        self.assertIn("title.toUpperCase()", source)
        self.assertNotIn("textTransform", source)


class DashboardDepthContractTests(unittest.TestCase):
    def test_cards_lift_off_the_canvas(self):
        source = read("app/lib/design/widgets/je_widgets.dart")
        self.assertIn("gradient: LinearGradient(", source)
        self.assertIn("Color.alphaBlend(Colors.white.withValues(alpha: .035)", source)

    def test_selected_option_uses_a_filled_check_badge(self):
        source = read("app/lib/design/widgets/je_controls.dart")
        self.assertIn("color: selected ? accent : Colors.transparent", source)
        self.assertIn("PhosphorIconsBold.check", source)

    def test_active_row_glyph_carries_a_halo(self):
        source = read("app/lib/design/widgets/je_controls.dart")
        self.assertIn("spreadRadius: -2", source)

    def test_disabled_slider_keeps_a_ghost_track(self):
        source = read("app/lib/design/widgets/je_controls.dart")
        self.assertIn("color: scheme.onSurface.withValues(alpha: .07),", source)

    def test_tab_selection_is_accent_tinted(self):
        source = read("app/lib/ui/dashboard_shell.dart")
        self.assertIn("Color.alphaBlend(accent.withValues(alpha: .20)", source)


class LedEffectPreviewTests(unittest.TestCase):
    def test_every_effect_has_a_painted_swatch(self):
        swatch = read("app/lib/design/widgets/je_led_pattern_swatch.dart")
        for mode_id in (2, 4, 5, 6, 7):
            self.assertIn(f"case {mode_id}:", swatch)
        self.assertIn("default:", swatch)

    def test_led_tab_uses_the_swatch_instead_of_a_generic_icon(self):
        tab = read("app/lib/ui/tabs/dashboard_tabs.dart")
        self.assertIn("JeLedPatternSwatch(", tab)

    def test_swatch_is_presentation_only(self):
        swatch = read("app/lib/design/widgets/je_led_pattern_swatch.dart")
        for forbidden in ("send(", "controller", "DeviceState", "import '../.."):
            self.assertNotIn(forbidden, swatch)
