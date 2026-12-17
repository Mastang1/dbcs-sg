"""只在临时目录检查 Harness，不读取产品数据。"""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
BASH = sys.argv.pop(1) if len(sys.argv) > 1 else "bash"


class VerifyTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="verify case ")
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for name in ("AGENTS.md", "CLAUDE.md", ".cursor/rules/project.mdc",
                     "docs/build.md", "docs/testing.md", "docs/architecture.md",
                     "docs/conventions.md", "scripts/verify.sh", "scripts/verify_selftest.py"):
            target = self.root / name
            target.parent.mkdir(exist_ok=True, parents=True)
            shutil.copy2(ROOT / name, target)

    def write(self, name, content):
        target = self.root / name
        target.parent.mkdir(exist_ok=True, parents=True)
        target.write_bytes(content.encode("utf-8"))

    def check(self, expected, *args, message=None):
        result = subprocess.run([BASH, "./scripts/verify.sh", *args], cwd=self.root,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                encoding="utf-8", timeout=30)
        self.assertEqual(result.returncode, expected, result.stdout)
        if message:
            self.assertIn(message, result.stdout)

    def plan(self):
        self.write("docs/superpowers/plans/sample plan.md", "# Example\n")

    def spec(self, metadata):
        self.write("docs/superpowers/specs/sample spec.md", f"---\n{metadata}\n---\n# Example\n")

    def test_before_interview(self):
        self.check(0, message="未执行产品验证")

    def test_missing_agents(self):
        (self.root / "AGENTS.md").unlink()
        self.check(1, message="AGENTS.md")

    def test_blank_doc(self):
        self.write("docs/testing.md", "  \n")
        self.check(1, message="docs/testing.md")

    def test_line_limit(self):
        self.write("AGENTS.md", "line\n" * 100)
        self.check(0)
        self.write("AGENTS.md", "line\n" * 100 + "extra")
        self.check(1, message="100")

    def test_bad_reference(self):
        self.write("CLAUDE.md", "@AGENTSxmd\n")
        self.check(1, message="CLAUDE.md")

    def test_cursor_reference(self):
        self.write(".cursor/rules/project.mdc", "alwaysApply: true\n")
        self.check(1, message="project.mdc")

    def test_extra_arg(self):
        self.check(1, "--self-test", "--typo", message="用法")

    def test_unknown_mode(self):
        self.check(1, "--unknown", message="用法")

    def test_draft_without_plan(self):
        self.spec("status: draft")
        self.check(0)

    def test_no_spec(self):
        self.plan()
        self.check(1, message="缺少已批准规格")

    def test_unapproved(self):
        self.plan()
        for state in ("draft", "superseded", "unknown", ""):
            with self.subTest(status=state):
                self.spec("status: " + state)
                self.check(1, message="缺少已批准规格")

    def test_body_only(self):
        self.plan()
        self.write("docs/superpowers/specs/example.md", "# Example\nstatus: approved\n")
        self.check(1, message="缺少已批准规格")

    def test_incomplete_header(self):
        self.plan()
        self.write("docs/superpowers/specs/example.md", "---\nstatus: approved\n")
        self.check(1, message="缺少已批准规格")

    def test_conflicting_status(self):
        self.plan()
        self.spec("status: draft\nstatus: approved")
        self.check(1, message="缺少已批准规格")

    def test_approved(self):
        self.plan()
        self.spec("status: approved")
        self.check(0, message="未执行产品验证")


if __name__ == "__main__":
    unittest.main(verbosity=2)
