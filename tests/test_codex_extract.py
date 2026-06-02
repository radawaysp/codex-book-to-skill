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

    def test_profile_skill_files_exist(self):
        codex_skill = ROOT / "profiles" / "codex" / "SKILL.md"
        claude_amp_skill = ROOT / "profiles" / "claude-amp" / "SKILL.md"

        self.assertTrue(codex_skill.exists(), "profiles/codex/SKILL.md missing")
        self.assertTrue(claude_amp_skill.exists(), "profiles/claude-amp/SKILL.md missing")
        self.assertEqual(
            (ROOT / "SKILL.md").read_text(encoding="utf-8"),
            codex_skill.read_text(encoding="utf-8"),
            "root SKILL.md should match the Codex profile",
        )

    def test_install_skill_script_installs_codex_profile(self):
        with tempfile.TemporaryDirectory() as tmp:
            destination = Path(tmp) / "book-to-skill"
            result = subprocess.run(
                [
                    "pwsh",
                    "-NoLogo",
                    "-File",
                    str(ROOT / "scripts" / "install-skill.ps1"),
                    "-Profile",
                    "codex",
                    "-Destination",
                    str(destination),
                    "-Backup",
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
            self.assertTrue((destination / "SKILL.md").exists())
            self.assertTrue((destination / "scripts" / "extract.py").exists())
            self.assertTrue((destination / "scripts" / "run-extract.ps1").exists())

    def test_validate_skill_script_accepts_repository(self):
        result = subprocess.run(
            [
                "pwsh",
                "-NoLogo",
                "-File",
                str(ROOT / "scripts" / "validate-skill.ps1"),
                "-Path",
                str(ROOT),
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

    def test_validate_skill_script_accepts_installed_skill(self):
        with tempfile.TemporaryDirectory() as tmp:
            destination = Path(tmp) / "book-to-skill"
            install = subprocess.run(
                [
                    "pwsh",
                    "-NoLogo",
                    "-File",
                    str(ROOT / "scripts" / "install-skill.ps1"),
                    "-Profile",
                    "codex",
                    "-Destination",
                    str(destination),
                    "-Backup",
                ],
                cwd=ROOT,
                capture_output=True,
                text=True,
            )
            self.assertEqual(
                install.returncode,
                0,
                msg=f"stdout:\n{install.stdout}\nstderr:\n{install.stderr}",
            )

            validate = subprocess.run(
                [
                    "pwsh",
                    "-NoLogo",
                    "-File",
                    str(ROOT / "scripts" / "validate-skill.ps1"),
                    "-Path",
                    str(destination),
                ],
                cwd=ROOT,
                capture_output=True,
                text=True,
            )
            self.assertEqual(
                validate.returncode,
                0,
                msg=f"stdout:\n{validate.stdout}\nstderr:\n{validate.stderr}",
            )

    def test_github_actions_workflow_exists(self):
        workflow = ROOT / ".github" / "workflows" / "test.yml"
        self.assertTrue(workflow.exists(), ".github/workflows/test.yml missing")
        content = workflow.read_text(encoding="utf-8")
        self.assertIn("windows-latest", content)
        self.assertIn("tests.test_codex_extract", content)
        self.assertIn("validate-skill.ps1", content)


if __name__ == "__main__":
    unittest.main()
