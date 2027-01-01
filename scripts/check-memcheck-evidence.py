#!/usr/bin/env python3
"""Check completed local Memcheck XML reports; never executes a test."""
import argparse
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

TEST = re.compile(r"t\.[A-Za-z0-9_.+@-]+\Z")
PID = re.compile(r"[1-9][0-9]*\Z")
REACHABLE = "Leak_StillReachable"
LEAKS = {"Leak_DefinitelyLost", "Leak_IndirectlyLost", "Leak_PossiblyLost"}


def count_report(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError("not a regular report")
    root = ET.parse(path).getroot()
    if root.tag != "valgrindoutput" or root.findtext("protocoltool") != "memcheck":
        raise ValueError("not Memcheck XML")
    pid = root.findtext("pid", "")
    if not PID.fullmatch(pid) or path.name.rsplit(".", 2)[1] != pid:
        raise ValueError("PID mismatch")
    tool = root.findtext("args/argv/exe", "")
    if not tool:
        raise ValueError("missing executable")
    native = pathlib.PurePath(tool).name in {"bk", "bk.exe"}
    states = [node.findtext("state") for node in root.findall("status")]
    complete = bool(states) and states[-1] == "FINISHED"
    if root.find("fatal_signal") is not None:
        complete = False
    problems = leaks = reachable = reachable_bytes = 0
    for error in root.findall("error"):
        kind = error.findtext("kind", "")
        if not kind:
            raise ValueError("missing error kind")
        if kind == REACHABLE:
            reachable += 1
            value = error.findtext("xwhat/leakedbytes", "")
            if not value.isascii() or not value.isdecimal():
                raise ValueError("invalid reachable byte count")
            reachable_bytes += int(value)
        else:
            problems += 1
            leaks += kind in LEAKS
    return native, complete, problems, leaks, reachable, reachable_bytes


def check(selected, reports):
    names = selected.read_text(encoding="utf-8").splitlines()
    if not names or len(set(names)) != len(names) or not all(TEST.fullmatch(x) for x in names):
        raise ValueError("invalid selected test inventory")
    rows = {name: [0] * 8 for name in names}
    bad = False
    for path in sorted(reports.iterdir()):
        parts = path.name.rsplit(".", 2)
        if len(parts) != 3 or parts[0] not in rows or parts[2] != "xml" or not PID.fullmatch(parts[1]):
            print("Unexpected Memcheck report entry", file=sys.stderr)
            bad = True
            continue
        row = rows[parts[0]]
        row[0] += 1
        try:
            native, complete, problems, leaks, reachable, size = count_report(path)
        except (OSError, ValueError, ET.ParseError):
            row[2] += 1
            bad = True
            continue
        row[1] += native
        row[2] += not complete
        row[3 if native else 4] += problems
        row[5] += leaks
        row[6] += reachable
        row[7] += size
    print("test\treports\tbk_reports\tincomplete\tbk_error_contexts\texternal_error_contexts\tleak_contexts\treachable_contexts\treachable_bytes\tstatus")
    for name in names:
        row = rows[name]
        passed = row[0] > 0 and row[1] > 0 and not any(row[2:5])
        print(name, *row, "PASS" if passed else "FAIL", sep="\t")
        bad |= not passed
    return 1 if bad else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("selected", type=pathlib.Path)
    parser.add_argument("reports", type=pathlib.Path)
    args = parser.parse_args()
    try:
        sys.exit(check(args.selected, args.reports))
    except (OSError, ValueError) as exc:
        print(f"Memcheck evidence unavailable: {exc}", file=sys.stderr)
        sys.exit(1)
