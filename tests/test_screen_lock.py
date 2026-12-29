import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from quickshell.scripts import screen_lock

CONFIG = """general {
    lock_cmd = pidof hyprlock || hyprlock
    before_sleep_cmd = loginctl lock-session
}
listener {
    timeout = 300 # idle lock
    on-timeout = loginctl lock-session
}
listener {
    timeout = 300
    on-timeout = hyprctl dispatch dpms off
    on-resume = hyprctl dispatch dpms on
}
"""
ENABLED = {"enabled": True, "seconds": 300}


def change(text, enabled, seconds):
    _, original = screen_lock.configure(text)
    result, state = screen_lock.configure(
        text, {"enabled": enabled, "seconds": seconds, "original": original}
    )
    assert screen_lock.configure(result)[1] == state
    return result


class ScreenLockTests(unittest.TestCase):
    def test_edit_and_toggle_are_reversible(self):
        changed = change(CONFIG, True, 92)
        self.assertEqual(changed, CONFIG.replace("300 #", "92 #"))
        disabled = change(changed, False, 92)
        self.assertNotIn("\n    on-timeout = loginctl", disabled)
        self.assertEqual(change(disabled, True, 92), changed)

    @patch.object(screen_lock, "HOST", "desktop")
    def test_shared_config_preserves_other_hosts(self):
        shared = CONFIG.replace(
            "on-timeout = loginctl", 'on-timeout = [ "$(hostname)" = "laptop" ] && loginctl'
        )
        self.assertFalse(screen_lock.configure(shared)[1]["enabled"])
        changed = change(shared, True, 600)
        self.assertTrue(changed.startswith(shared))
        self.assertIn('[ "$(uname -n)" = "desktop" ]', changed)
        with patch.object(screen_lock, "HOST", "laptop"):
            self.assertEqual(screen_lock.configure(changed)[1], ENABLED)

    def test_reject_ambiguous_stale_or_invalid_edits(self):
        with self.assertRaises(ValueError):
            change(CONFIG + CONFIG, False, 300)
        with self.assertRaises(ValueError):
            change(CONFIG, True, 0)
        with self.assertRaises(ValueError):
            screen_lock.configure(CONFIG, {**ENABLED, "original": {}})

    def test_failed_restart_restores_original_and_preserves_symlink(self):
        request = json.dumps({**ENABLED, "seconds": 600, "original": ENABLED})
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / "dotfile"
            target.write_text(CONFIG)
            link = Path(directory) / "hypridle.conf"
            link.symlink_to(target)
            with (
                patch.object(screen_lock, "CONF", link),
                patch("sys.argv", ["screen_lock.py", request]),
                patch.object(screen_lock, "service", side_effect=[True, False, True]),
                self.assertRaisesRegex(RuntimeError, "Restored"),
            ):
                screen_lock.main()
            self.assertTrue(link.is_symlink())
            self.assertEqual(target.read_text(), CONFIG)
