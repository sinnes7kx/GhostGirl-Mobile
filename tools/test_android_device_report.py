import subprocess
import unittest
from android_device_report import collect, select_device


class AndroidReportTests(unittest.TestCase):
    def test_select_one(self):
        self.assertEqual(select_device("List of devices attached\nabc\tdevice\nxyz\toffline"), "abc")

    def test_ambiguous_or_unauthorized(self):
        for listing in ("List of devices attached\na\tunauthorized", "List of devices attached\na\tdevice\nb\tdevice"):
            with self.assertRaises(RuntimeError):
                select_device(listing)
        self.assertEqual(select_device("List of devices attached\na\tdevice\nb\tdevice", "b"), "b")

    def test_reject_package_before_adb(self):
        with self.assertRaises(ValueError):
            collect("adb", "bad;command", runner=lambda _: self.fail("ADB should not run"))

    def test_report_and_partial_failure(self):
        def fake(args):
            if args == ["adb", "devices"]:
                return "List of devices attached\nprivate-serial\tdevice"
            self.assertEqual(args[:4], ["adb", "-s", "private-serial", "shell"])
            command = args[4:]
            if command == ["wm", "density"]:
                raise subprocess.TimeoutExpired(args, 30)
            if command[:2] == ["pm", "path"]:
                return "package:/data/app/test/base.apk"
            if command[:2] == ["dumpsys", "meminfo"]:
                return "TOTAL PSS: 12345"
            return "sample"
        report = collect("adb", "org.example.game", runner=fake)
        self.assertTrue(report["installed"])
        self.assertEqual(report["app_memory_snapshot"], "TOTAL PSS: 12345")
        self.assertIn("display_density", report["errors"])
        self.assertNotIn("private-serial", str(report))

    def test_not_installed_skips_memory(self):
        def fake(args):
            if args == ["adb", "devices"]:
                return "List of devices attached\na\tdevice"
            self.assertNotIn("dumpsys", args)
            return ""
        report = collect("adb", "org.example.game", runner=fake)
        self.assertFalse(report["installed"])
        self.assertNotIn("app_memory_snapshot", report)


if __name__ == "__main__":
    unittest.main()
