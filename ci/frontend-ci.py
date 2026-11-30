"""Pinned Flutter verification, machine-event audit and safe report exports. Stdlib only."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
from urllib.parse import unquote, urlparse

ROOT = Path(__file__).resolve().parents[1]
SDK = "3.47.9"
DART = "3.13.7"
REVISION = "c197ca5199e9ee5661e865596c9c07294dfab51c"
ENGINE = "89c39edfdfae2949f6806e4a315c0c08522238b7"
ENDPOINT = "https://ci-api.invalid/api/v1/"
ENV_KEYS = {"PATH", "HOME", "USERPROFILE", "APPDATA", "LOCALAPPDATA", "SYSTEMROOT", "WINDIR",
            "SYSTEMDRIVE", "TEMP", "TMP", "TMPDIR", "COMSPEC", "PATHEXT", "PROGRAMFILES",
            "PROGRAMFILES(X86)", "PUB_CACHE", "LANG", "LC_ALL", "CI", "GITHUB_ACTIONS"}
SECRET = re.compile(rb"(?:eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+|"
                    rb"gh[pousr]_[A-Za-z0-9]{20,}|AKIA[A-Z0-9]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----)")


class VerificationError(RuntimeError):
    pass


def require(condition, reason):
    if not condition:
        raise VerificationError(reason)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def relative(path, root):
    text = unquote(str(path))
    if text.startswith("file:"):
        text = urlparse(text).path
        if re.match(r"^/[A-Za-z]:/", text):
            text = text[1:]
    candidate = Path(text)
    if not candidate.is_absolute():
        candidate = root / candidate
    try:
        return candidate.resolve().relative_to(root.resolve()).as_posix()
    except ValueError:
        raise VerificationError("Source path outside workspace") from None


def discover(root):
    # Flutter's conventional filename routing; no manual suite manifest or fixed count.
    return {p.relative_to(root).as_posix() for p in (root / "test").rglob("*_test.dart")}


def audit_events(events, expected, root, process_exit):
    require(bool(expected) and all(p.startswith("test/") and p.endswith("_test.dart") for p in expected),
            "Invalid/empty discovered test inventory")
    suites, tests, finished, groups = {}, {}, {}, set()
    start = None
    done = None
    all_suites = None
    errors = 0
    executable_started = set()
    loading_ids = set()
    wrapper_events = 0
    for event in events:
        if isinstance(event, list):
            require(done is None and bool(event), "Malformed Flutter wrapper events")
            for item in event:
                require(isinstance(item, dict) and item.get("event") == "test.startedProcess"
                        and isinstance(item.get("params"), dict), "Unknown Flutter wrapper event")
                uri = urlparse(item["params"].get("vmServiceUri", ""))
                require(uri.scheme == "http" and uri.hostname in {"127.0.0.1", "localhost", "::1"},
                        "Invalid local Flutter test process metadata")
                wrapper_events += 1
            continue  # VM service authentication URIs must never enter published reports.
        require(isinstance(event, dict) and isinstance(event.get("type"), str), "Malformed machine event")
        kind = event["type"]
        require(done is None, "Events after run completion")
        if kind == "start":
            require(start is None, "Duplicate run start")
            start = event
        else:
            require(start is not None, "Event before run start")
        if kind == "suite":
            suite = event.get("suite", {})
            identity = suite.get("id")
            require(isinstance(identity, int) and identity not in suites, "Duplicate/invalid suite ID")
            path = relative(suite.get("path", ""), root)
            require(path in expected and path not in suites.values(), "Unexpected/duplicate suite path")
            suites[identity] = path
        elif kind == "group":
            group = event.get("group", {})
            identity = group.get("id")
            require(isinstance(identity, int) and identity not in groups and group.get("suiteID") in suites,
                    "Invalid/duplicate group")
            groups.add(identity)
        elif kind == "testStart":
            test = event.get("test", {})
            identity = test.get("id")
            require(isinstance(identity, int) and identity not in tests and test.get("suiteID") in suites,
                    "Invalid/duplicate test ID")
            require(isinstance(test.get("name"), str), "Missing test identity")
            require(isinstance(test.get("metadata"), dict) and isinstance(test["metadata"].get("skip"), bool),
                    "Missing skip metadata")
            require(all(g in groups for g in test.get("groupIDs", [])), "Unknown test group")
            tests[identity] = test
            # The reporter's hidden loading pseudo-test is not an executable test case.
            loading = test["name"].startswith("loading ") and test.get("url") is None and not test.get("groupIDs")
            if not loading:
                executable_started.add(identity)
            else:
                loading_ids.add(identity)
        elif kind == "testDone":
            identity = event.get("testID")
            require(identity in tests and identity not in finished, "Unknown/duplicate test completion")
            require(event.get("result") in {"success", "failure", "error"}
                    and isinstance(event.get("skipped"), bool) and isinstance(event.get("hidden"), bool),
                    "Malformed test outcome")
            require(not event["skipped"] or event["result"] == "success", "Inconsistent skipped outcome")
            require(identity not in loading_ids or not event["skipped"], "Skipped suite loading")
            finished[identity] = event
        elif kind == "error":
            require(event.get("testID") in tests, "Error for unknown test")
            errors += 1
        elif kind == "print":
            require(event.get("testID") in tests, "Output for unknown test")
        elif kind == "allSuites":
            require(all_suites is None and isinstance(event.get("count"), int), "Invalid suite count")
            all_suites = event["count"]
        elif kind == "done":
            require(isinstance(event.get("success"), bool), "Missing final result")
            done = event
        elif kind not in {"start", "debug", "pause", "resume"}:
            raise VerificationError("Unknown machine event type")
    require(start is not None and done is not None, "Incomplete machine run")
    require(set(suites.values()) == expected and all_suites == len(expected), "Missing required suites")
    require(set(tests) == set(finished), "Missing test completion")
    executable = {identity for identity in tests if identity in executable_started and not finished[identity]["hidden"]}
    require(bool(executable), "Zero executable tests")
    load_failures = {tests[i]["suiteID"] for i in loading_ids if finished[i]["result"] != "success"}
    executed_suites = {tests[i]["suiteID"] for i in executable}
    require(executed_suites | load_failures == set(suites), "Suite has no executable cases or load failure")
    require(not any(finished[i]["hidden"] for i in executable_started), "Unexpected hidden executable test")
    passed = failed = skipped = 0
    details = []
    for identity in sorted(executable):
        test, result = tests[identity], finished[identity]
        if result["skipped"]:
            require(test.get("metadata", {}).get("skip") is True, "Unexpected test skip")
            skipped += 1
        elif result["result"] == "success":
            passed += 1
        else:
            failed += 1
        # Names may include user-entered/fixture values. Export identity digests, never raw names/output.
        fingerprint = hashlib.sha256((suites[test["suiteID"]] + "\n" + test["name"]).encode()).hexdigest()
        details.append({"id": identity, "suite": suites[test["suiteID"]], "identitySha256": fingerprint,
                        "result": result["result"], "skipped": result["skipped"],
                        "line": test.get("root_line") or test.get("line"),
                        "declaredSkip": bool(test.get("metadata", {}).get("skip")),
                        "skipReasonSha256": hashlib.sha256(str(test["metadata"].get("skipReason")).encode()).hexdigest()
                        if result["skipped"] else None})
    require(passed + failed > 0, "Zero actually executed cases")
    successful = failed == 0 and errors == 0 and not load_failures
    require(done["success"] == successful, "Final/test result inconsistency")
    require((process_exit == 0) == successful, "Process/machine result inconsistency")
    return {"status": "PASS" if successful else "FAIL", "discoveredSuites": sorted(expected),
            "executedSuites": sorted(suites[i] for i in executed_suites),
            "suiteLoadFailures": sorted(suites[i] for i in load_failures), "passed": passed, "failed": failed,
            "skipped": skipped, "errors": errors, "loadingEvents": len(tests) - len(executable),
            "complete": True, "flutterProcessEvents": wrapper_events, "cases": details}


def audit_lcov(text, root):
    records, current, lines = {}, None, []
    output = []
    for line in text.splitlines():
        if line.startswith("SF:"):
            require(current is None, "Unterminated LCOV record")
            current = relative(line[3:], root)
            require(current.startswith("lib/") and current.endswith(".dart") and (root / current).is_file(),
                    "Coverage source outside tracked application")
            require(current not in records, "Duplicate coverage source")
            lines = []
            output.append("SF:" + current)
        elif line.startswith("DA:"):
            require(current is not None, "Coverage data outside record")
            parts = line[3:].split(",")
            require(len(parts) >= 2 and parts[0].isdigit() and parts[1].isdigit(), "Invalid coverage counter")
            number, hit = int(parts[0]), int(parts[1])
            require(number > 0 and number not in [n for n, _ in lines], "Invalid/duplicate coverage line")
            require(number <= len((root / current).read_text(encoding="utf-8-sig").splitlines()),
                    "Coverage line outside source")
            lines.append((number, hit))
            output.append("DA:" + str(number) + "," + str(hit))
        elif line.startswith(("LF:", "LH:")):
            require(current is not None and line[3:].isdigit(), "Malformed coverage total")
            expected = len(lines) if line.startswith("LF:") else sum(hit > 0 for _, hit in lines)
            require(int(line[3:]) == expected, "Coverage total mismatch")
        elif line == "end_of_record":
            require(current is not None and bool(lines), "Empty coverage record")
            records[current] = {"found": len(lines), "covered": sum(hit > 0 for _, hit in lines)}
            output.extend(["LF:" + str(len(lines)), "LH:" + str(records[current]["covered"]), line])
            current = None
        elif line.startswith(("TN:", "FN:", "FNDA:", "FNF:", "FNH:", "BRDA:", "BRF:", "BRH:")) or not line:
            continue  # Export verified line counters only; no arbitrary names or paths.
        else:
            raise VerificationError("Unknown LCOV field")
    require(current is None and bool(records), "Missing/incomplete coverage")
    found = sum(r["found"] for r in records.values())
    covered = sum(r["covered"] for r in records.values())
    return {"found": found, "covered": covered, "linePercent": round(100 * covered / found, 2),
            "sources": records}, "\n".join(output) + "\n"


def sdk_contract(metadata):
    require(metadata.get("frameworkVersion") == SDK and metadata.get("frameworkRevision") == REVISION,
            "Unexpected Flutter SDK revision")
    require(metadata.get("dartSdkVersion", "").split(" ")[0] == DART, "Unexpected bundled Dart version")
    require(metadata.get("engineRevision") == ENGINE, "Unexpected Flutter engine revision")
    return {k: metadata.get(k) for k in ["frameworkVersion", "frameworkRevision", "dartSdkVersion", "engineRevision"]}


def child_environment():
    env = {k: v for k, v in os.environ.items() if k.upper() in ENV_KEYS}
    env.update(FLUTTER_SUPPRESS_ANALYTICS="true", DART_SUPPRESS_ANALYTICS="true")
    return env


def capture(command, out, err, timeout=1200):
    started = time.time()
    out.parent.mkdir(parents=True, exist_ok=True)
    try:
        with out.open("wb") as stdout, err.open("wb") as stderr:
            result = subprocess.run(command, cwd=ROOT, env=child_environment(), stdout=stdout,
                                    stderr=stderr, timeout=timeout)
        return {"exitCode": result.returncode, "started": started,
                "elapsedSeconds": round(time.time() - started, 3)}
    except (OSError, subprocess.TimeoutExpired):
        raise VerificationError("Tool unavailable or timed out; raw diagnostics withheld") from None


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def fresh(path, started):
    require(path.is_file() and path.stat().st_mtime >= started, "Missing/stale verification output")


def toolchain(flutter, evidence):
    # First invocation on a Git-cloned SDK can put download progress on stdout.
    # Complete bootstrap separately; the subsequent machine response stays strict JSON.
    bootstrap = capture([flutter, "--version"], evidence / "sdk-bootstrap.stdout.log",
                        evidence / "sdk-bootstrap.stderr.log", 300)
    require(bootstrap["exitCode"] == 0, "SDK bootstrap failed")
    result = capture([flutter, "--version", "--machine"], evidence / "sdk.raw.json", evidence / "sdk.stderr.log", 300)
    require(result["exitCode"] == 0, "SDK execution failed")
    sdk = sdk_contract(json.loads((evidence / "sdk.raw.json").read_text(encoding="utf-8-sig")))
    dart = str(Path(flutter).resolve().parent / "cache/dart-sdk/bin" / ("dart.exe" if os.name == "nt" else "dart"))
    require(Path(dart).is_file(), "Bundled Dart missing")
    actual = capture([dart, "--version"], evidence / "dart.stdout.log", evidence / "dart.stderr.log", 60)
    require(actual["exitCode"] == 0 and re.search(r"Dart SDK version: " + re.escape(DART) + r"(?:\s|$)",
            (evidence / "dart.stdout.log").read_text(encoding="utf-8-sig")), "Bundled Dart execution/version mismatch")
    sdk["actualBundledDartVersion"] = DART
    write_json(evidence / "sdk.json", sdk)
    return dart


def dependencies(flutter, evidence):
    before = digest(ROOT / "pubspec.lock")
    result = capture([flutter, "pub", "get", "--enforce-lockfile"], evidence / "pub.stdout.log", evidence / "pub.stderr.log", 600)
    after = digest(ROOT / "pubspec.lock")
    write_json(evidence / "dependencies.json", dict(result, before=before, after=after))
    require(before == after, "Dependency lockfile changed")
    require(result["exitCode"] == 0, "Enforced dependency resolution failed")


def check_format(dart, evidence):
    targets = sorted(list((ROOT / "lib").rglob("*.dart")) + list((ROOT / "test").rglob("*.dart")))
    before = {relative(p, ROOT): digest(p) for p in targets}
    result = capture([dart, "format", "--output=none", "--set-exit-if-changed", "lib", "test"],
                     evidence / "formatter.stdout.log", evidence / "formatter.stderr.log", 300)
    changed = []
    for line in (evidence / "formatter.stdout.log").read_text(encoding="utf-8-sig").splitlines():
        if line.startswith("Changed "):
            changed.append(relative(line[8:].replace("\\", "/"), ROOT))
    require(before == {relative(p, ROOT): digest(p) for p in targets}, "Non-mutating formatter modified source")
    require((result["exitCode"] == 0) == (not changed), "Formatter outcome inconsistent")
    summary = dict(result, status="PASS" if not changed else "FAIL", checkedFiles=sorted(before),
                   needsFormatting=changed, sdk=SDK, dart=DART)
    write_json(evidence / "formatter.json", summary)
    return not changed


def analyze(flutter, evidence):
    result = capture([flutter, "analyze", "--no-pub", "--no-fatal-infos", "--fatal-warnings"],
                     evidence / "analyzer.stdout.log", evidence / "analyzer.stderr.log", 600)
    findings = []
    for line in (evidence / "analyzer.stdout.log").read_text(encoding="utf-8-sig").splitlines():
        match = re.match(r"\s*(error|warning|info)\s+(?:-|•|·)\s+(.*?)\s+(?:-|•|·)\s+(.*?):(\d+):(\d+)\s+(?:-|•|·)\s+(\S+)\s*$", line)
        if match:
            severity, message, path, number, column, code = match.groups()
            findings.append({"severity": severity, "path": relative(path.replace("\\", "/"), ROOT),
                             "line": int(number), "column": int(column), "code": code,
                             "messageSha256": hashlib.sha256(message.encode()).hexdigest()})
    counts = {s: sum(f["severity"] == s for f in findings) for s in ["error", "warning", "info"]}
    passed = result["exitCode"] == 0 and counts["error"] == counts["warning"] == 0
    # Refuse silent parser drift if Flutter announces issues that were not parsed.
    raw = (evidence / "analyzer.stdout.log").read_text(encoding="utf-8-sig") + (evidence / "analyzer.stderr.log").read_text(encoding="utf-8-sig")
    total = re.search(r"(\d+) issues? found", raw)
    require(total is None or int(total.group(1)) == len(findings), "Analyzer diagnostics parser mismatch")
    write_json(evidence / "analyzer.json", dict(result, status="PASS" if passed else "FAIL", counts=counts, findings=findings))
    return passed


def verify_tests(events_path, process_path, evidence):
    process = json.loads(process_path.read_text(encoding="utf-8-sig"))
    fresh(events_path, process["started"])
    events = [json.loads(line) for line in events_path.read_text(encoding="utf-8-sig").splitlines() if line.strip()]
    report = audit_events(events, discover(ROOT), ROOT, process["exitCode"])
    write_json(evidence / "tests.json", report)
    lcov = ROOT / "coverage/lcov.info"
    fresh(lcov, process["started"])
    summary, normalized = audit_lcov(lcov.read_text(encoding="utf-8"), ROOT)
    write_json(evidence / "coverage.json", summary)
    (evidence / "coverage.lcov").write_text(normalized, encoding="utf-8")
    return report["status"] == "PASS"


def tests(flutter, evidence):
    lcov = ROOT / "coverage/lcov.info"
    if lcov.exists():
        # Delete only the known generated coverage file; never a directory or source.
        lcov.unlink()
    events = evidence / "tests.events.jsonl"
    process = capture([flutter, "test", "--no-pub", "--coverage", "--machine", "--dart-define=API_BASE_URL=" + ENDPOINT],
                      events, evidence / "tests.stderr.log")
    write_json(evidence / "tests-process.json", process)
    return verify_tests(events, evidence / "tests-process.json", evidence)


def web_build(flutter, evidence):
    source = (ROOT / "lib/core/config/env_config.dart").read_text(encoding="utf-8")
    require(re.search(r"String\.fromEnvironment\(\s*['\"]API_BASE_URL['\"]", source) is not None
            and "if (_definedBaseUrl.isNotEmpty)" in source and "return _definedBaseUrl" in source,
            "Test API configuration contract changed")
    # Require the exact supported EnvConfig source, then prove the non-empty define reached release output.
    before = {p.relative_to(ROOT).as_posix(): (digest(p), p.stat().st_mtime_ns)
              for p in (ROOT / "build/web").rglob("*") if p.is_file()}
    result = capture([flutter, "build", "web", "--release", "--no-pub", "--dart-define=API_BASE_URL=" + ENDPOINT],
                     evidence / "web.stdout.log", evidence / "web.stderr.log")
    entry = ROOT / "build/web/main.dart.js"
    require(result["exitCode"] == 0, "Web release compilation failed")
    fresh(entry, result["started"])
    require((ROOT / "build/web/index.html").is_file() and ENDPOINT.encode() in entry.read_bytes(),
            "Fresh release output lacks test-only API configuration")
    require(b"http://localhost:8080/api/v1/" not in entry.read_bytes(), "Default API fallback survived supported CI build")
    write_json(evidence / "web.json", dict(result, status="PASS", endpoint=ENDPOINT, output="build/web/main.dart.js",
                                          sha256=digest(entry), previousOutputFiles=len(before), fresh=True,
                                          configurationSourceSha256=digest(ROOT / "lib/core/config/env_config.dart")))


def export(evidence, group):
    names = {"quality": ["sdk.json", "dependencies.json", "formatter.json", "analyzer.json", "tests.json", "coverage.json", "coverage.lcov"],
             "web-build": ["sdk.json", "dependencies.json", "web.json"]}[group]
    destination = ROOT / "build/ci-artifacts" / group
    require(not destination.exists(), "Artifact destination already exists")
    available = [evidence / name for name in names if (evidence / name).is_file()]
    require(bool(available), "No sanitized reports available")
    session = evidence / "session.json"
    if session.is_file():
        current = json.loads(session.read_text(encoding="utf-8"))
        require(current.get("group") == group, "Artifact group/session mismatch")
        for path in available:
            fresh(path, current["started"])
    for path in available:
        data = path.read_bytes()
        require(not SECRET.search(data), "Artifact secret-pattern audit failed")
        require(str(ROOT).encode() not in data and ROOT.as_posix().encode() not in data,
                "Absolute workspace path in artifact")
    destination.mkdir(parents=True)
    for path in available:
        shutil.copyfile(path, destination / path.name)
    print("CI03_ARTIFACT_AUDIT PASS files=" + str(len(available)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["quality", "web-build", "verify-tests", "export"])
    parser.add_argument("--flutter", default=shutil.which("flutter") or "flutter")
    parser.add_argument("--group", choices=["quality", "web-build"])
    parser.add_argument("--evidence", type=Path, default=Path("build/ci03"))
    parser.add_argument("--events", type=Path)
    parser.add_argument("--process", type=Path)
    args = parser.parse_args()
    evidence = (ROOT / args.evidence).resolve()
    try:
        require(evidence.is_relative_to((ROOT / "build").resolve()), "Evidence must stay in build directory")
        if args.action == "export":
            require(args.group is not None, "Artifact group required")
            export(evidence, args.group)
            return 0
        if args.action == "verify-tests":
            require(args.events is not None and args.process is not None, "Events/process metadata required")
            return 0 if verify_tests(args.events, args.process, evidence) else 1
        write_json(evidence / "session.json", {"started": time.time(),
                                               "group": "web-build" if args.action == "web-build" else "quality"})
        dart = toolchain(args.flutter, evidence)
        dependencies(args.flutter, evidence)
        if args.action == "web-build":
            web_build(args.flutter, evidence)
            return 0
        outcomes = {}
        for name, action in [("formatter", lambda: check_format(dart, evidence)),
                             ("analyzer", lambda: analyze(args.flutter, evidence)),
                             ("tests", lambda: tests(args.flutter, evidence))]:
            try:
                outcomes[name] = bool(action())
            except Exception:
                outcomes[name] = False
                write_json(evidence / (name + "-error.json"), {"status": "FAIL", "reason": "Verification failed; inspect local raw diagnostics"})
        write_json(evidence / "quality.json", outcomes)
        print("CI03_QUALITY " + json.dumps(outcomes, sort_keys=True))
        return 0 if all(outcomes.values()) else 1
    except Exception:
        print("CI-03 failed closed; raw exception/output withheld", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
