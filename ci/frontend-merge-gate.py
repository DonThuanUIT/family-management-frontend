"""Aggregate required frontend results without manufacturing a success check."""
import json
import os
import sys

REQUIRED = {"quality", "web-build"}


def evaluate(needs):
    return (isinstance(needs, dict) and set(needs) == REQUIRED
            and all(isinstance(value, dict) and value.get("result") == "success"
                    for value in needs.values()))


def main():
    try:
        passed = evaluate(json.loads(os.environ.get("NEEDS_JSON", "")))
    except (ValueError, TypeError):
        passed = False
    print("frontend-merge-gate: " + ("PASS" if passed else "FAIL"))
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
