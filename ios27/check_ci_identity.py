"""Offline evidence for CI firmware identity. The output never certifies boot readiness."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import tomllib
from check_iphone import DEST, NAME, NATIVE, PROFILE, ROOTS, EXTRA_ARGS, TOOL, REGRESSION_POLICY

ROOT = Path(__file__).resolve().parents[1]
DEVICE = PROFILE.parents[2]
LOG = ROOT/"build-logs/ci-macos/run.log"


def audit(log):
    def read(path):
        return tomllib.loads(path.read_text(encoding="utf-8"))
    reference = read(ROOT/"ios27/iphone-inputs.toml")
    profile = read(PROFILE/"profile.toml")
    board = read(DEVICE/"board.toml")
    policy = json.loads((DEVICE/"package/prelink-regression.json").read_bytes())
    soc, = [x for x in read(DEVICE/"feeds.toml")["source"] if x["name"]=="sm8635"]
    pin = reference["kernel"]["prelink"]["kernelcache_sha256"]
    prelink = profile["kernel"]["prelink"]
    identity = {"kernel": NATIVE, "kernelcache_sha256": pin}
    extra_keys = set(prelink) - set(identity)
    # prelink gained roots + extra_args (fileset pairing) after the first identity snapshot; the
    # identity-critical keys must still match, and no other key may drift in silently.
    if (profile["ipsw"] != reference["ipsw"] or profile["os"]["name"] != NAME
            or {k: prelink[k] for k in identity} != identity
            or extra_keys != {"roots", "extra_args"}
            or prelink.get("roots") != ROOTS or prelink.get("extra_args") != EXTRA_ARGS):
        raise ValueError("iPhone profile and input pins disagree")
    board_prelink = board["kernel"]["prelink"]
    if board_prelink != {"tool": TOOL, "regression_policy": REGRESSION_POLICY}:
        raise ValueError("board prelink tool or policy changed")
    policy_path = DEVICE / "package/prelink-regression.json"
    if not policy_path.is_file() or policy != json.loads(policy_path.read_bytes()):
        raise ValueError("board prelink policy differs from the reviewed file")
    tool_path = DEVICE / TOOL
    if not tool_path.is_file():
        raise ValueError("prelink tool source is missing")
    urls = re.findall(r"== ipsw: remote (\S+)",log)
    builds = re.findall(r"== kernel: \S+/out/chenfeng27/([^/]+)/chenfeng27/kernel/kernel\.macho sha256 ([0-9a-f]{64})",log)
    sources = {s["name"]: f'== fetch {s["git"]} {s["commit"][:12]}' in log for s in profile["source"]}
    checks = dict(ipsw=urls==[reference["ipsw"]["url"]],
                  profile=len(builds)==1 and builds[0][0]==NAME,
                  sm8635=any("UniXNU-sm8635-common" in line for line in log.splitlines()),
                  native_path=any("/"+NATIVE+" " in line and "--kernel " in line for line in log.splitlines()),
                  build_inputs=set(sources)=={"IOStorageFamily","IOHIDFamily","libplatform","libdispatch",
                                              "AvailabilityVersions","libpthread"} and all(sources.values()))
    policy_matches = policy["kernelcache_sha256"]==pin
    return dict(target=NAME,default_profile=board["board"]["os_profile"],
                default_matches=board["board"]["os_profile"]==NAME,
                target_cache=pin,policy_cache=policy["kernelcache_sha256"],
                policy_matches=policy_matches,logged_ipsw_files=[x.split("/")[-1] for x in urls],
                prelink_tool=TOOL,prelink_tool_sha256=hashlib.sha256(tool_path.read_bytes()).hexdigest(),
                prelink_policy=REGRESSION_POLICY,
                prelink_policy_sha256=hashlib.sha256(policy_path.read_bytes()).hexdigest(),
                logged_kernels=builds,source_log_matches=sources,checks=checks,
                log_matches_target=all(checks.values()),prelink_verified=False)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log",type=Path,nargs="?",default=LOG)
    args=parser.parse_args()
    result=audit(args.log.read_text(encoding="utf-8-sig"))
    output=json.dumps(result,indent=2)+"\n"
    if args.log==LOG:
        (DEST/"ci-identity.json").write_text(output,encoding="utf-8")
    print(output)
    if not result["log_matches_target"] or not result["policy_matches"]:
        raise SystemExit(1)
