#!/usr/bin/env python3
"""Exercise the actual Memcheck report checker and optional Makefile wrapper."""
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
CHECKER = ROOT / "scripts/check-memcheck-evidence.py"


def write_report(directory, name, pid, *, exe="../bk", kind=None, finish=True):
    error = ""
    if kind:
        error = f"<error><kind>{kind}</kind><xwhat><leakedbytes>32</leakedbytes></xwhat></error>"
    end = "<status><state>FINISHED</state></status>" if finish else ""
    (directory / f"{name}.{pid}.xml").write_text(
        f"<valgrindoutput><protocoltool>memcheck</protocoltool><pid>{pid}</pid>"
        f"<args><argv><exe>{exe}</exe></argv></args>"
        f"<status><state>RUNNING</state></status>{error}{end}</valgrindoutput>",
        encoding="utf-8",
    )


def check_fixtures(root):
    selected = root / "selected.txt"
    selected.write_text("t.one\nt.two\n", encoding="utf-8")
    reports = root / "reports"
    reports.mkdir()
    def run(expected, marker):
        result = subprocess.run([sys.executable, CHECKER, selected, reports], text=True, capture_output=True)
        assert result.returncode == expected, result
        assert marker in result.stdout, result
    write_report(reports, "t.one", 100)
    write_report(reports, "t.two", 200, kind="Leak_StillReachable")
    run(0, "t.two\t1\t1\t0\t0\t0\t0\t1\t32\tPASS")
    write_report(reports, "t.one", 101, kind="Leak_DefinitelyLost")
    run(1, "t.one\t2\t2\t0\t1\t0\t1\t0\t0\tFAIL")
    (reports / "t.one.101.xml").unlink()
    write_report(reports, "t.one", 102, exe="/bin/sh", kind="UninitCondition")
    run(1, "t.one\t2\t1\t0\t0\t1\t0\t0\t0\tFAIL")
    (reports / "t.one.102.xml").unlink()
    write_report(reports, "t.one", 103, finish=False)
    run(1, "t.one\t2\t2\t1\t0\t0\t0\t0\t0\tFAIL")
    (reports / "t.one.103.xml").unlink()
    (reports / "t.one.104.xml").write_text("<truncated", encoding="utf-8")
    run(1, "t.one\t2\t1\t1\t0\t0\t0\t0\t0\tFAIL")
    (reports / "t.one.104.xml").unlink()
    (reports / "t.two.200.xml").unlink()
    run(1, "t.two\t0\t0\t0\t0\t0\t0\t0\t0\tFAIL")
    write_report(reports, "t.two", 200, exe="/bin/sh")
    run(1, "t.two\t1\t0\t0\t0\t0\t0\t0\t0\tFAIL")
    write_report(reports, "t.two", 201)
    run(0, "t.two\t2\t1\t0\t0\t0\t0\t0\t0\tPASS")
    write_report(reports, "t.other", 300)
    run(1, "t.two\t2\t1\t0\t0\t0\t0\t0\t0\tPASS")
    print("PASS: clean/reachable, definite leak, external errors, incomplete, malformed, missing, unexpected and native coverage")


def check_wrapper(root):
    # The actual Makefile recipe is exercised against inert fixture programs;
    # the fake Valgrind verifies argv, not Memcheck's runtime behavior.
    src = root / "src"
    test = src / "t"
    test.mkdir(parents=True)
    (src / "host.mk").touch()
    shutil.copyfile(ROOT / "src/t/Makefile", test / "Makefile")
    (test / "t.fixture").touch()
    (test / "doit.sh").touch()
    (test / "doit").write_text("#!/bin/sh\necho fixture-tested\n", encoding="utf-8")
    (test / "doit").chmod(0o755)
    (src / "bk").write_text("""#!/bin/sh
set -eu
[ "$1" = time ]
if [ "${BK_TEST_FAKE_REPORT:-0}" = 1 ]; then
    [ "$ASAN_OPTIONS" = "detect_leaks=1:log_path=$BK_SANITIZER_LOG_DIR/t.fixture.asan" ]
    [ "$UBSAN_OPTIONS" = "halt_on_error=1:log_path=$BK_SANITIZER_LOG_DIR/t.fixture.ubsan" ]
    printf '%s\\n' 'fixture report' > "$BK_SANITIZER_LOG_DIR/t.fixture.asan.123"
fi
shift 2
exec "$@"
""", encoding="utf-8")
    (src / "bk").chmod(0o755)
    bin_dir = root / "bin"
    bin_dir.mkdir()
    fake = bin_dir / "valgrind"
    fake.write_text("""#!/bin/sh
set -eu
[ "$1" = --tool=memcheck ]
[ "$2" = --trace-children=yes ]
[ "$3" = --leak-check=full ]
[ "$4" = --show-leak-kinds=all ]
[ "$5" = --errors-for-leak-kinds=definite,indirect,possible ]
[ "$6" = --track-origins=yes ]
[ "$7" = --error-exitcode=97 ]
[ "$8" = --xml=yes ]
[ "$9" = "--xml-file=$BK_MEMCHECK_DIR/t.fixture.%p.xml" ]
printf '%s\\n' invoked > "$BK_MEMCHECK_DIR/wrapper-called"
shift 9
exec "$@"
""", encoding="utf-8")
    fake.chmod(0o755)
    env = dict(os.environ, PATH=str(bin_dir) + os.pathsep + os.environ["PATH"])
    env.pop("BK_MEMCHECK_DIR", None)
    args = ["make", "-C", str(test), "output/OUT.t.fixture", "TST_DIR=" + str(root / "testwork")]
    subprocess.run(args, check=True, env=env, capture_output=True)
    out = test / "output/OUT.t.fixture"
    assert out.read_text() == "fixture-tested\n"
    out.unlink()
    reports = root / "optional-reports"
    reports.mkdir()
    env["BK_MEMCHECK_DIR"] = str(reports)
    subprocess.run(args, check=True, env=env, capture_output=True)
    assert out.read_text() == "fixture-tested\n"
    assert (reports / "wrapper-called").read_text() == "invoked\n"
    print("PASS: exact ordinary and explicit Memcheck Makefile execution paths")
    out.unlink()
    env.pop("BK_MEMCHECK_DIR")
    env.update(BK_SANITIZER_LOG_DIR=str(reports), BK_TEST_FAKE_REPORT="1",
               ASAN_OPTIONS="detect_leaks=1", UBSAN_OPTIONS="halt_on_error=1")
    failed = subprocess.run(args, env=env, capture_output=True)
    assert failed.returncode != 0 and not out.exists(), failed
    bad = test / "output/BAD.t.fixture"
    assert "Sanitizer finding captured: t.fixture.asan.123" in bad.read_text()
    print("PASS: exact Makefile rejects retained per-process sanitizer report despite successful command")



with tempfile.TemporaryDirectory() as work:
    root = pathlib.Path(work)
    check_fixtures(root)
    check_wrapper(root)
