import copy
import importlib.util
import json
import os
from pathlib import Path
import tempfile
import time
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("frontend_ci", Path(__file__).parents[1] / "frontend-ci.py")
ci = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ci)


class FrontendVerificationTest(unittest.TestCase):
    def events(self, root):
        return [{"type": "start"}, {"type": "allSuites", "count": 1},
                {"type": "suite", "suite": {"id": 0, "path": str(root / "test/a_test.dart")}},
                {"type": "testStart", "test": {"id": 1, "suiteID": 0, "groupIDs": [],
                 "name": "loading synthetic", "url": None, "metadata": {"skip": False}}},
                [{"event": "test.startedProcess", "params": {"vmServiceUri": "http://127.0.0.1:1234/synthetic-canary/"}}],
                {"type": "testDone", "testID": 1, "hidden": True, "skipped": False, "result": "success"},
                {"type": "group", "group": {"id": 2, "suiteID": 0}},
                {"type": "testStart", "test": {"id": 3, "suiteID": 0, "groupIDs": [2],
                 "name": "synthetic case", "url": "file:///test.dart", "metadata": {"skip": False}}},
                {"type": "testDone", "testID": 3, "hidden": False, "skipped": False, "result": "success"},
                {"type": "done", "success": True}]

    def audit(self, events, root, code=0, expected=None):
        return ci.audit_events(events, {"test/a_test.dart"} if expected is None else expected, root, code)

    def test_loading_and_wrapper_events_are_not_test_cases(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);result=self.audit(self.events(root),root)
            self.assertEqual((1,0,0,1),tuple(result[k] for k in ["passed","failed","skipped","loadingEvents"]))
            self.assertNotIn("synthetic-canary",json.dumps(result))
            self.assertNotIn("synthetic case",json.dumps(result))

    def test_actual_failure_preserves_result(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=self.events(root)
            events[-2]["result"]="failure";events[-1]["success"]=False
            events.insert(-2,{"type":"error","testID":3,"error":"private diagnostics"})
            report=self.audit(events,root,1)
            self.assertEqual("FAIL",report["status"]);self.assertEqual(1,report["failed"])
            self.assertNotIn("private diagnostics",json.dumps(report))

    def test_load_error_does_not_count_as_executable_failure(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=self.events(root)
            # Add a failed suite beside the actually executed suite.
            events[1]["count"]=2
            events[-1:-1]=[{"type":"suite","suite":{"id":10,"path":str(root/"test/b_test.dart")}},
                           {"type":"testStart","test":{"id":11,"suiteID":10,"groupIDs":[],"name":"loading second","url":None,"metadata":{"skip":False}}},
                           {"type":"error","testID":11},
                           {"type":"testDone","testID":11,"hidden":False,"skipped":False,"result":"error"}]
            events[-1]["success"]=False
            report=self.audit(events,root,1,{"test/a_test.dart","test/b_test.dart"})
            self.assertEqual(1,report["passed"]);self.assertEqual(0,report["failed"])
            self.assertEqual(["test/b_test.dart"],report["suiteLoadFailures"])

    def test_missing_start_done_or_test_completion_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);original=self.events(root)
            for index in [0,len(original)-1,len(original)-2]:
                events=copy.deepcopy(original);events.pop(index)
                with self.subTest(index=index),self.assertRaises(ci.VerificationError):self.audit(events,root)

    def test_duplicate_ids_and_completion_are_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);original=self.events(root)
            for index in [0,1,2,3,5,6,7,8]:
                events=copy.deepcopy(original);events.insert(index,copy.deepcopy(events[index]))
                with self.subTest(index=index),self.assertRaises(ci.VerificationError):self.audit(events,root)

    def test_zero_cases_empty_inventory_and_missing_suites_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)
            for expected in [set(),{"test/a_test.dart","test/new_test.dart"},{"test/support.dart"}]:
                with self.subTest(expected=expected),self.assertRaises(ci.VerificationError):self.audit(self.events(root),root,expected=expected)
            events=self.events(root);del events[6:9]
            with self.assertRaises(ci.VerificationError):self.audit(events,root)

    def test_unexpected_skip_and_only_skipped_cases_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=self.events(root);events[-2]["skipped"]=True
            with self.assertRaises(ci.VerificationError):self.audit(events,root)
            events[-3]["test"]["metadata"]["skip"]=True
            with self.assertRaises(ci.VerificationError):self.audit(events,root)

    def test_legitimate_skip_is_reported_separately(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=self.events(root);extra=copy.deepcopy(events[-3]);extra["test"]["id"]=4
            extra["test"]["metadata"]={"skip":True,"skipReason":"synthetic reason"}
            events[-1:-1]=[extra,{"type":"testDone","testID":4,"hidden":False,"skipped":True,"result":"success"}]
            report=self.audit(events,root);self.assertEqual(1,report["passed"]);self.assertEqual(1,report["skipped"])
            self.assertNotIn("synthetic reason",json.dumps(report))
            events[-2]["result"]="failure"
            with self.assertRaises(ci.VerificationError):self.audit(events,root)
            events=self.events(root);events[5]["skipped"]=True
            with self.assertRaises(ci.VerificationError):self.audit(events,root)

    def test_malformed_unknown_hidden_and_inconsistent_events_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)
            variants=[]
            for item in [None,{},[],[{"event":"unknown"}],{"type":"unknown"}]:
                events=self.events(root);events.insert(1,item);variants.append(events)
            events=self.events(root);events[-2]["hidden"]=True;variants.append(events)
            events=self.events(root);events[-1]["success"]=False;variants.append(events)
            events=self.events(root);events[-3]["test"]["groupIDs"]=[999];variants.append(events)
            events=self.events(root);events.append({"type":"start"});variants.append(events)
            for index,events in enumerate(variants):
                with self.subTest(index=index),self.assertRaises(ci.VerificationError):self.audit(events,root)
            with self.assertRaises(ci.VerificationError):self.audit(self.events(root),root,1)

    def test_wrapper_remote_service_metadata_is_refused(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=self.events(root);events[4][0]["params"]["vmServiceUri"]="https://service.invalid/"
            with self.assertRaises(ci.VerificationError):self.audit(events,root)

    def lcov(self, root):
        source=root/"lib/a.dart";source.parent.mkdir(parents=True);source.write_text("line1\nline2\n",encoding="utf8")
        return "SF:lib/a.dart\nDA:1,1\nDA:2,0\nLF:2\nLH:1\nend_of_record\n"

    def test_coverage_uses_counters_and_repo_relative_paths(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);summary,output=ci.audit_lcov(self.lcov(root),root)
            self.assertEqual((2,1,50.0),(summary["found"],summary["covered"],summary["linePercent"]))
            self.assertNotIn(str(root),output)

    def test_coverage_malformed_missing_duplicate_source_and_counts_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);text=self.lcov(root)
            for value in ["",text.replace("LH:1","LH:2"),text.replace("LF:2","LF:3"),text.replace("DA:2,0","DA:1,0"),
                          text.replace("DA:2,0","DA:3,0"),text.replace("DA:1,1","DA:1,-1"),text.replace("lib/a.dart","test/a.dart"),
                          text+text,text.replace("end_of_record", ""),text.replace("SF:lib/a.dart","SF:../escape.dart")]:
                with self.subTest(value=value[:30]),self.assertRaises(ci.VerificationError):ci.audit_lcov(value,root)

    def test_stale_output_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/"out";path.write_text("old");os.utime(path,(1,1))
            with self.assertRaises(ci.VerificationError):ci.fresh(path,time.time())

    def test_sdk_drift_is_rejected(self):
        valid={"frameworkVersion":ci.SDK,"frameworkRevision":ci.REVISION,"dartSdkVersion":ci.DART,"engineRevision":ci.ENGINE}
        ci.sdk_contract(valid)
        for key in valid:
            data=dict(valid);data[key]="different"
            with self.subTest(key=key),self.assertRaises(ci.VerificationError):ci.sdk_contract(data)

    def test_environment_does_not_inherit_credentials(self):
        with patch.dict(os.environ,API_TOKEN="synthetic",DART_DEFINES="private",FLUTTER_STORAGE_BASE_URL="unofficial"):
            env=ci.child_environment()
        self.assertFalse({"API_TOKEN","DART_DEFINES","FLUTTER_STORAGE_BASE_URL"}&env.keys())

    def test_cold_sdk_bootstrap_output_is_separate_and_failures_remain_fatal(self):
        for mode in ['success','bootstrap-failure','wrong-dart','malformed-metadata']:
            with self.subTest(mode=mode),tempfile.TemporaryDirectory() as temp:
                root=Path(temp);flutter=root/'flutter/bin/flutter';flutter.parent.mkdir(parents=True)
                dart=flutter.parent/'cache/dart-sdk/bin'/('dart.exe' if os.name=='nt' else 'dart')
                dart.parent.mkdir(parents=True);dart.touch();calls=[]
                def capture(command,out,err,timeout=1200):
                    calls.append(command);out.parent.mkdir(parents=True,exist_ok=True);err.write_text('')
                    if len(calls)==1:
                        out.write_text('synthetic bootstrap download progress')
                        return {'exitCode':1 if mode=='bootstrap-failure' else 0}
                    if len(calls)==2:
                        out.write_text('{invalid' if mode=='malformed-metadata' else json.dumps({
                            'frameworkVersion':ci.SDK,'frameworkRevision':ci.REVISION,
                            'dartSdkVersion':ci.DART,'engineRevision':ci.ENGINE}))
                    else:out.write_text('Dart SDK version: '+('0.0.0' if mode=='wrong-dart' else ci.DART)+' (stable)')
                    return {'exitCode':0}
                with patch.object(ci,'capture',capture):
                    if mode=='success':
                        self.assertEqual(str(dart),ci.toolchain(str(flutter),root/'evidence'))
                        self.assertEqual(['--version'],calls[0][1:])
                        self.assertEqual(['--version','--machine'],calls[1][1:])
                        self.assertEqual(3,len(calls))
                    else:
                        with self.assertRaises((ci.VerificationError,ValueError)):ci.toolchain(str(flutter),root/'evidence')

    def test_export_refuses_secret_absolute_and_stale_reports(self):
        for kind in ["secret","absolute","stale"]:
            with self.subTest(kind=kind),tempfile.TemporaryDirectory() as temp:
                root=Path(temp);e=root/"build/evidence";e.mkdir(parents=True)
                report=e/"sdk.json";report.write_text("eyJhbGciOiJIUzI1NiJ9.payload.signature" if kind=="secret" else str(root) if kind=="absolute" else "{}",encoding="utf8")
                if kind=="stale":
                    os.utime(report,(1,1));ci.write_json(e/"session.json",{"group":"quality","started":time.time()})
                with patch.object(ci,"ROOT",root),self.assertRaises(ci.VerificationError):ci.export(e,"quality")
                self.assertFalse((root/"build/ci-artifacts/quality").exists())

    def test_invalid_machine_json_is_not_silently_ignored(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);events=root/"events";events.write_text("{bad json");process=root/"process.json";process.write_text(json.dumps({"started":0,"exitCode":0}))
            with patch.object(ci,"ROOT",root),self.assertRaises(ValueError):ci.verify_tests(events,process,root)


if __name__ == "__main__":
    unittest.main()
