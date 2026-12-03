import importlib.util
from pathlib import Path
import shutil
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("preflight", ROOT / "scripts" / "preflight.py")
preflight = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(preflight)


class PreflightTests(unittest.TestCase):
    def setUp(self):
        contents = tempfile.TemporaryDirectory()
        self.addCleanup(contents.cleanup)
        self.archive = Path(contents.name)
        self.app = self.archive / "Products" / "Applications" / "Countdown.app"
        self.widget = self.app / "PlugIns" / "CountdownWidget.appex"
        self.widget.mkdir(parents=True)
        manifest = preflight.MANIFEST
        shutil.copy(ROOT / "App" / manifest, self.app)
        shutil.copy(ROOT / "Widget" / manifest, self.widget)

    def test_correct_release_passes(self):
        preflight.verify_archive(self.archive, release_links=False)

    def test_missing_widget_manifest_fails(self):
        (self.widget / preflight.MANIFEST).unlink()
        with self.assertRaisesRegex(ValueError, "missing manifests"):
            preflight.verify_archive(self.archive, release_links=False)

    def test_wrong_api_declaration_fails(self):
        shutil.copy(ROOT / "App" / preflight.MANIFEST, self.widget)
        with self.assertRaisesRegex(ValueError, "incorrect required API reasons"):
            preflight.verify_archive(self.archive, release_links=False)

    def test_internal_spec_fails(self):
        (self.widget / "spec.md").touch()
        with self.assertRaisesRegex(ValueError, "development specifications"):
            preflight.verify_archive(self.archive, release_links=False)
