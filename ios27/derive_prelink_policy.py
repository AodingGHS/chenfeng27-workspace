"""Derive the board prelink regression policy from a real prelink record, and report staleness.

`scripts/prelink-logged.py` prints the record that the prelink tool wrote next to its output:

    ===== prelink record: <path> =====
    missing<TAB>bundle<TAB>0xfffffe000...<TAB>count
    stubbed<TAB>bundle<TAB>0xfffffe000...<TAB>count
    ===== native_original_branches: N =====
    branch<TAB>_symbol
    ===== end of prelink record =====

The board's policy file lists the sites a build is allowed to miss or stub. Because the current
file was seeded from a stand-in kernel, it must not be trusted for the target: this tool compares
the file against what a record actually says and exits non-zero when they differ.

Exit codes: 0 = policy matches the record, 1 = policy is stale (details on stdout),
2 = the record or policy could not be read. Nothing is written unless --write is given.
"""
import argparse
import json
from pathlib import Path
import re
import sys
import tomllib

ROOT = Path(__file__).resolve().parents[1]
DEVICE = ROOT / "device-repos/UniXNU-chenfeng27"
TARGET_PROFILE = "ios-27.0.1-24A446"
PROFILE = DEVICE / "profiles/os" / TARGET_PROFILE / "profile.toml"
POLICY = DEVICE / "package/prelink-regression.json"

ANSI = re.compile(r"\x1b\[[0-9;]*m")
HEX_ADDRESS = re.compile(r"0[xX][0-9a-fA-F]{1,16}")
BRANCH_HEADER = re.compile(r"===== native_original_branches: ([0-9]+) =====")


def parse_record(text: str) -> dict:
    """Extract missing/stubbed sites and branch symbols from a logged prelink record.

    The parser is strict: every line between the record markers must be a recognized record
    line, site addresses must be complete 64-bit hex literals, site counts must be positive
    32-bit integers, and the declared native_original_branches count must match the branch lines.
    """
    text = ANSI.sub("", text)
    start = text.find("===== prelink record:")
    if start < 0:
        raise ValueError("no prelink record in the input")
    end = text.find("===== end of prelink record =====", start)
    if end < 0:
        raise ValueError("prelink record is not terminated")
    record = dict(missing={}, stubbed={}, branches=[], declared_branches=None)

    for line in text[start:end].splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        if stripped.startswith("===== prelink record:"):
            continue
        header = BRANCH_HEADER.fullmatch(stripped)
        if header:
            if record["declared_branches"] is not None:
                raise ValueError("duplicate native_original_branches header")
            declared = int(header.group(1))
            if declared > 1_000_000:
                raise ValueError(f"native_original_branches out of range: {declared}")
            record["declared_branches"] = declared
            continue
        parts = stripped.split("\t")
        if len(parts) == 4 and parts[0] in ("missing", "stubbed"):
            _, owner, address, count = parts
            if (not owner or not HEX_ADDRESS.fullmatch(address) or not count.isdigit()
                    or not 0 < int(count) <= 0xFFFFFFFF):
                raise ValueError(f"bad site line: {line!r}")
            value = int(count)
            sites = record[parts[0]].setdefault(owner, {})
            key = address.lower()
            if key in sites:
                raise ValueError(f"duplicate site: {line!r}")
            sites[key] = value
        elif len(parts) == 2 and parts[0] == "branch" and parts[1]:
            record["branches"].append(parts[1])
        else:
            raise ValueError(f"unrecognized prelink record line: {line!r}")
    if record["declared_branches"] is None:
        raise ValueError("missing native_original_branches header")
    if len(record["branches"]) != record["declared_branches"]:
        raise ValueError(
            f"native_original_branches declares {record['declared_branches']} "
            f"but {len(record['branches'])} branch lines were found")
    return record


def profile_pin(profile: Path = PROFILE) -> str:
    return tomllib.loads(profile.read_text())["kernel"]["prelink"]["kernelcache_sha256"]


def profile_required_branches(profile: Path = PROFILE) -> list:
    data = tomllib.loads(profile.read_text())
    return list(data.get("kernel", {}).get("prelink", {}).get("required_original_branches", []))


def derive(record: dict, *, pin: str, required: list) -> dict:
    """Build the policy this record justifies: observed counts, required branches it retains."""
    branches = set(record.get("branches", []))
    return {
        "kernelcache_sha256": pin,
        "description": (
            "Derived from a prelink record by ios27/derive_prelink_policy.py. Every missing/stubbed "
            "site is allowed exactly as often as the record observed it; required_original_branches "
            "keeps only the profile's required symbols that the record still retains."),
        "required_original_branches": [name for name in required if name in branches],
        "missing": {owner: dict(sorted(targets.items()))
                    for owner, targets in sorted(record.get("missing", {}).items())},
        "stubbed": {owner: dict(sorted(targets.items()))
                    for owner, targets in sorted(record.get("stubbed", {}).items())},
    }


def diff(current: dict, derived: dict) -> list:
    """Human-readable differences; empty means the policy matches the record."""
    changes = []
    for kind in ("missing", "stubbed"):
        have, want = current.get(kind, {}), derived.get(kind, {})
        for owner in sorted(set(have) | set(want)):
            for address in sorted(set(have.get(owner, {})) | set(want.get(owner, {}))):
                a = have.get(owner, {}).get(address, 0)
                b = want.get(owner, {}).get(address, 0)
                if a != b:
                    changes.append(f"{kind} {owner} {address}: policy allows {a}, record has {b}")
    if current.get("kernelcache_sha256") != derived.get("kernelcache_sha256"):
        changes.append("kernelcache_sha256 differs from the profile pin")
    have = list(current.get("required_original_branches", []))
    want = list(derived.get("required_original_branches", []))
    if have != want:
        changes.append(f"required_original_branches: policy has {len(have)}, record supports {len(want)}")
    return changes


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("record", type=Path, help="prelink.log captured from a build")
    parser.add_argument("--policy", type=Path, default=POLICY)
    parser.add_argument("--profile", type=Path, default=PROFILE)
    parser.add_argument("--write", action="store_true",
                        help="replace the policy with the derived one (only after review)")
    args = parser.parse_args(argv)

    try:
        record = parse_record(args.record.read_text(errors="replace"))
        current = json.loads(args.policy.read_text())
        pin = profile_pin(args.profile)
        derived = derive(record, pin=pin, required=profile_required_branches(args.profile))
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(f"derive_prelink_policy: {error}")
        return 2

    sites = sum(len(v) for v in record["missing"].values()) + \
            sum(len(v) for v in record["stubbed"].values())
    print(f"record: {sites} sites, {len(record['branches'])} branches, {len(record['missing'])} missing owners, "
          f"{len(record['stubbed'])} stubbed owners")
    changes = diff(current, derived)
    if not changes:
        print("policy matches the record")
        return 0
    print(f"policy is stale: {len(changes)} differences")
    for line in changes[:20]:
        print("  " + line)
    if len(changes) > 20:
        print(f"  ... {len(changes) - 20} more")
    if args.write:
        args.policy.write_text(json.dumps(derived, indent=2) + "\n")
        print(f"wrote {args.policy}")
        return 0
    print("re-run with --write after reviewing the differences")
    return 1


if __name__ == "__main__":
    sys.exit(main())
