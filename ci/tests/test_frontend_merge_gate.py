import importlib.util
import json
import os
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("gate", Path(__file__).parents[1] / "frontend-merge-gate.py")
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


class FrontendGateTest(unittest.TestCase):
    def success(self):
        return {name: {"result": "success"} for name in gate.REQUIRED}

    def test_all_required_success(self):
        self.assertTrue(gate.evaluate(self.success()))

    def test_each_failure_skip_cancel_timeout_is_rejected(self):
        for job in gate.REQUIRED:
            for result in ["failure", "skipped", "cancelled", "timed_out", "neutral", "", None]:
                data = self.success();data[job]["result"] = result
                with self.subTest(job=job, result=result):
                    self.assertFalse(gate.evaluate(data))

    def test_missing_extra_and_malformed_dependencies_fail(self):
        for data in [{}, [], None, {"quality": {"result": "success"}},
                     dict(self.success(), optional={"result": "success"}),
                     {"quality": [], "web-build": {"result": "success"}},
                     {"quality": {}, "web-build": {"result": "success"}}]:
            with self.subTest(data=data):
                self.assertFalse(gate.evaluate(data))

    def test_entrypoint_never_accepts_bad_json(self):
        for value in ["", "{", "null", json.dumps(self.success())]:
            with patch.dict(os.environ, NEEDS_JSON=value), patch("builtins.print"):
                self.assertEqual(0 if value == json.dumps(self.success()) else 1, gate.main())


if __name__ == "__main__":
    unittest.main()
