"""verify.sh --self-test 的隔离样例。只向临时工程写入数据。"""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
BASE = """cmake_minimum_required(VERSION 3.16)
project(probe LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
include(CTest)
"""
PASS = 'add_test(NAME probe COMMAND "${CMAKE_COMMAND}" -E true)\n'
FAIL = 'add_test(NAME probe COMMAND "${CMAKE_COMMAND}" -E false)\n'


class VerifyTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="verify case ")
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for name in ("AGENTS.md", "CLAUDE.md", ".clang-format", "docs/build.md",
                     "docs/testing.md", "docs/architecture.md", "docs/conventions.md",
                     "cmake/toolchain-aarch64.cmake", "scripts/verify.sh"):
            target = self.root / name
            target.parent.mkdir(exist_ok=True)
            shutil.copy2(ROOT / name, target)
        self.env = {k: v for k, v in os.environ.items()
                    if not k.startswith(("INFER_LINK_AARCH64_", "CTEST_"))}

    def check(self, expected, *args, source=None, cmake=BASE, message=None):
        if source:
            path = self.root / source
            path.parent.mkdir(exist_ok=True)
            path.write_text("int probe();\n")
        (self.root / "CMakeLists.txt").write_text(cmake)
        result = subprocess.run(["bash", "scripts/verify.sh", *args], cwd=self.root,
                                env=self.env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, timeout=60)
        self.assertEqual(result.returncode, expected, result.stdout)
        if message:
            self.assertIn(message, result.stdout)
        return result.stdout

    def test_empty(self):
        self.check(0)

    def test_no_tests(self):
        for source in ("tests/only.cpp", "include/only.cc", "include/lib.hpp", "src/a.cxx"):
            with self.subTest(source=source):
                try:
                    self.check(1, source=source, message="无通过的测试")
                finally:
                    path = self.root / source
                    path.unlink()
                    path.parent.rmdir()

    def test_disabled(self):
        self.check(1, source="src/a.cpp", cmake=BASE + PASS +
                   "set_tests_properties(probe PROPERTIES DISABLED TRUE)\n",
                   message="无通过的测试")

    def test_skipped(self):
        self.check(1, source="src/a.cpp", cmake=BASE + FAIL +
                   "set_tests_properties(probe PROPERTIES SKIP_RETURN_CODE 1)\n",
                   message="无通过的测试")

    def test_pass(self):
        self.check(0, source="tests/a.cpp", cmake=BASE + PASS)

    def test_failed(self):
        self.check(1, source="tests/a.cpp", cmake=BASE + FAIL, message="CTest 失败")

    def test_bad_build(self):
        self.check(1, cmake=BASE + 'add_custom_target(bad ALL COMMAND "${CMAKE_COMMAND}" -E false)\n',
                   message="编译失败")

    def test_bad_config(self):
        self.check(1, cmake=BASE + "message(FATAL_ERROR oops)\n", message="配置失败")

    def test_missing_agents(self):
        (self.root / "AGENTS.md").unlink()
        self.check(1, message="AGENTS.md")

    def test_bad_reference(self):
        (self.root / "CLAUDE.md").write_text("AGENTSxmd\n")
        self.check(1, message="CLAUDE.md")

    def test_commented_standard(self):
        self.check(1, cmake=BASE.replace("STANDARD 17", "STANDARD 20") +
                   "# set(CMAKE_CXX_STANDARD 17)\n", message="C++17")

    def test_extra_arg(self):
        self.check(1, "--cross", "--typo", message="用法")

    def test_missing_cross(self):
        self.check(2, "--cross", message="ARM64")

    def test_not_arm64(self):
        self.env.update(INFER_LINK_AARCH64_CC=shutil.which("cc"),
                        INFER_LINK_AARCH64_CXX=shutil.which("c++"))
        self.check(1, "--cross", cmake=(ROOT / "CMakeLists.txt").read_text(),
                   message="ARM64 编译探测失败")

    def test_cross_build_only(self):
        # 用主机编译器模拟分支控制流，不验证真实 ARM64 输出。
        self.env.update(INFER_LINK_AARCH64_CC=shutil.which("cc"),
                        INFER_LINK_AARCH64_CXX=shutil.which("c++"))
        out = self.check(0, "--cross", source="src/example.cpp", cmake=BASE +
                         "if(BUILD_TESTING)\nmessage(FATAL_ERROR tests-enabled)\nendif()\n" + FAIL)
        self.assertNotIn("Test project", out)


if __name__ == "__main__":
    unittest.main(verbosity=2)
