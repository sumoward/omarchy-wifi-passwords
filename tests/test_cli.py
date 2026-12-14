import importlib.machinery
import importlib.util
import subprocess
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parent.parent
CLI_PATH = REPO_ROOT / "omarchy-wifi-passwords"

loader = importlib.machinery.SourceFileLoader("omarchy_wifi_passwords", str(CLI_PATH))
spec = importlib.util.spec_from_loader("omarchy_wifi_passwords", loader)
cli = importlib.util.module_from_spec(spec)
loader.exec_module(cli)

SAMPLE_UUID = "12345678-1234-5678-1234-567812345678"


class WifiPasswordsCliTests(unittest.TestCase):
    def test_validate_uuid(self) -> None:
        self.assertEqual(cli.validate_uuid(SAMPLE_UUID), SAMPLE_UUID)
        with self.assertRaises(ValueError):
            cli.validate_uuid("not-a-uuid")
        with self.assertRaises(ValueError):
            cli.validate_uuid(SAMPLE_UUID + "; rm -rf /")

    def test_validate_psk(self) -> None:
        self.assertEqual(cli.validate_psk("correct-horse-battery"), "correct-horse-battery")
        self.assertEqual(cli.validate_psk("a" * 64), "a" * 64)
        with self.assertRaises(ValueError):
            cli.validate_psk("short")
        with self.assertRaises(ValueError):
            cli.validate_psk("line1\nset evil")

    def test_parse_nmcli_connections_handles_escaped_colons(self) -> None:
        sample = "\n".join(
            [
                rf"Home\:5GHz:{SAMPLE_UUID}:802-11-wireless:no:yes",
                "Wired:aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa:802-3-ethernet:yes:yes",
                "OfficeWifi:bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb:802-11-wireless:yes:yes",
            ]
        )
        profiles = cli.parse_nmcli_connections(sample)
        self.assertEqual(len(profiles), 2)
        self.assertEqual(profiles[0]["name"], "OfficeWifi")
        self.assertTrue(profiles[0]["active"])
        self.assertEqual(profiles[1]["name"], "Home:5GHz")
        self.assertFalse(profiles[1]["active"])

    def test_set_wifi_password_uses_stdin_never_argv(self) -> None:
        completed = subprocess.CompletedProcess(args=[], returncode=0, stdout="saved", stderr="")
        with mock.patch.object(cli.subprocess, "run", return_value=completed) as m_run:
            ok, msg = cli.set_wifi_password(SAMPLE_UUID, "my-secret-passphrase", reconnect=False)
            self.assertTrue(ok)
            self.assertIn("updated", msg.lower())
            args, kwargs = m_run.call_args
            cmd = args[0]
            self.assertEqual(cmd, ["nmcli", "connection", "edit", "uuid", SAMPLE_UUID])
            self.assertNotIn("my-secret-passphrase", " ".join(cmd))
            self.assertIn("set 802-11-wireless-security.psk my-secret-passphrase\nsave\nquit\n", kwargs["input"])


if __name__ == "__main__":
    unittest.main()
