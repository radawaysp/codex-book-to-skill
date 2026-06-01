import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[1]


class CodexExtractTests(unittest.TestCase):
    def run_extract(self, source: Path, *extra_args: str):
        with tempfile.TemporaryDirectory() as tmp:
            workdir = Path(tmp) / "book_skill_work"
            env = os.environ.copy()
            env["BOOK_SKILL_WORKDIR"] = str(workdir)
            result = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "scripts" / "extract.py"),
                    str(source),
                    "--mode",
                    "text",
                    "--install-missing",
                    "no",
                    *extra_args,
                ],
                cwd=ROOT,
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertEqual(
                result.returncode,
                0,
                msg=f"stdout:\n{result.stdout}\nstderr:\n{result.stderr}",
            )
            meta_path = workdir / "metadata.json"
            text_path = workdir / "full_text.txt"
            self.assertTrue(meta_path.exists(), "metadata.json was not generated")
            self.assertTrue(text_path.exists(), "full_text.txt was not generated")
            return json.loads(meta_path.read_text(encoding="utf-8")), text_path.read_text(encoding="utf-8")

    def test_markdown_metadata_includes_codex_fields(self):
        metadata, text = self.run_extract(ROOT / "fixtures" / "sample.md")

        self.assertEqual(metadata["format"], "md")
        self.assertEqual(metadata["filename"], "sample.md")
        self.assertIn("observable signals", text)
        self.assertIn("codex_recommended_skill_root", metadata)
        self.assertIn(".codex", metadata["codex_recommended_skill_root"])
        self.assertIn("workdir", metadata)
        self.assertEqual(Path(metadata["workdir"]), Path(metadata["output_text"]).parent)

    def test_html_fallback_removes_non_visible_content(self):
        metadata, text = self.run_extract(ROOT / "fixtures" / "sample.html")

        self.assertEqual(metadata["format"], "html")
        self.assertIn("Sample HTML Handbook", text)
        self.assertIn("visible document content", text)
        self.assertNotIn("window.noise", text)
        self.assertNotIn(".hidden", text)

    def test_powershell_wrapper_runs_extract(self):
        with tempfile.TemporaryDirectory() as tmp:
            workdir = Path(tmp) / "wrapped"
            script = ROOT / "scripts" / "run-extract.ps1"
            result = subprocess.run(
                [
                    "pwsh",
                    "-NoLogo",
                    "-File",
                    str(script),
                    "-Path",
                    str(ROOT / "fixtures" / "sample.md"),
                    "-Mode",
                    "text",
                    "-WorkDir",
                    str(workdir),
                    "-InstallMissing",
                    "no",
                ],
                cwd=ROOT,
                capture_output=True,
                text=True,
            )
            self.assertEqual(
                result.returncode,
                0,
                msg=f"stdout:\n{result.stdout}\nstderr:\n{result.stderr}",
            )
            self.assertTrue((workdir / "metadata.json").exists())
            self.assertTrue((workdir / "full_text.txt").exists())


if __name__ == "__main__":
    unittest.main()
