"""Offline configuration-selection test for the iPhone 27.0.1 target.

The macOS workflow decides which firmware, OS profile and prelink policy a board uses by running
the same resolver this test drives. Before any build is dispatched, prove that the resolver picks
the iPhone identity for the target group, keeps the iPad reference group separate, and rejects:

  * the same version and build paired with another product,
  * an OS profile that does not exist,
  * a prelink policy pinned to another kernelcache.

Nothing here builds a kernel, touches the phone or talks to GitHub.
"""
import copy
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import tomllib

ROOT = Path(__file__).resolve().parents[1]
DEVICE = ROOT / "device-repos/UniXNU-chenfeng27"
SOC = ROOT / "device-repos/UniXNU-sm8635-common"
TARGET_PROFILE = "ios-27.0.1-24A446"
REFERENCE_PROFILE = "ipados-27.0.1-24A446"
DEFCONFIG = "chenfeng27_defconfig"
NATIVE_KERNEL = "build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
DESTINATION = ROOT / "build-logs/sm8635" / TARGET_PROFILE / "selection.json"

TARGET = dict(product="iPhone17,1", device_class="d93ap", build="24A446", version="27.0.1")
REFERENCE = dict(product="iPad17,3", device_class="j820ap")


class SelectionError(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise SelectionError(message)


def stage_tree(repo: Path) -> Path:
    """Mirror check_iphone.py: a temp CLI tree with both OS profiles mounted."""
    stage = Path(tempfile.mkdtemp(prefix="selection-"))
    shutil.copytree(repo / "scripts/unixnu", stage / "scripts/unixnu",
                    ignore=shutil.ignore_patterns("__pycache__"))
    shutil.copyfile(repo / "unixnu", stage / "unixnu")
    for name in ("feeds.toml", "components.toml", "devices.toml", "patches", "kits"):
        target = repo / name
        if target.exists():
            (stage / name).symlink_to(target)
    (stage / "profiles/os").mkdir(parents=True)
    (stage / "profiles/arch").symlink_to(repo / "profiles/arch")
    for profile in (repo / "profiles/os").iterdir():
        if profile.is_dir():
            (stage / "profiles/os" / profile.name).symlink_to(profile)
    (stage / "profiles/os" / TARGET_PROFILE).unlink(missing_ok=True)
    (stage / "profiles/os" / TARGET_PROFILE).symlink_to(DEVICE / "profiles/os" / TARGET_PROFILE)
    return stage


def board_copy(os_profile: str | None) -> Path:
    """Copy the board repository. os_profile=None keeps board.toml exactly as the workflow sees it."""
    work = Path(tempfile.mkdtemp(prefix="board-"))
    shutil.copytree(DEVICE, work / "device",
                    ignore=shutil.ignore_patterns(".git", "__pycache__", "out"))
    board = work / "device/board.toml"
    if os_profile is not None:
        text = board.read_text()
        lines = []
        for line in text.splitlines(keepends=True):
            if line.strip().startswith('"os_profile"'):
                lines.append(f'"os_profile" = "{os_profile}"\n')
            else:
                lines.append(line)
        board.write_text("".join(lines))
    # local.toml pins the SoC source as the sibling directory; keep that layout in the copy.
    sibling = work / SOC.name
    if not sibling.exists():
        sibling.symlink_to(SOC)
    return work / "device"


def variant(label: str, replacements: dict) -> Path:
    """Copy the target profile and rewrite strings in its profile.toml."""
    work = Path(tempfile.mkdtemp(prefix=f"profile-{label}-"))
    copy = shutil.copytree(DEVICE / "profiles/os" / TARGET_PROFILE, work / "profile",
                           symlinks=True)
    spec = copy / "profile.toml"
    text = spec.read_text()
    for old, new in replacements.items():
        require(old in text, f"profile.toml has no {old!r} to replace")
        text = text.replace(old, new)
    spec.write_text(text)
    return copy


def resolve(stage: Path, board: Path, os_profile: str | None) -> dict:
    """Resolve through the CLI. os_profile=None is the workflow's own path: board.toml decides."""
    out = Path(tempfile.mkdtemp(prefix="out-"))
    env = dict(os.environ, UNIXNU_ROOT=str(stage))
    cli = [sys.executable, "-B", str(stage / "unixnu")]
    common = ["-D", str(board), "--out", str(out)]
    if os_profile:
        common += ["--os", os_profile]
    for step in (["defconfig", DEFCONFIG], ["status", "--json"]):
        done = subprocess.run(cli + step + common, cwd=stage, env=env,
                              capture_output=True, text=True)
        if done.returncode:
            raise SelectionError(
                f"{step[0]} failed for {os_profile or 'board default'} "
                f"(exit {done.returncode}): {(done.stderr or done.stdout).strip()[-800:]}")
    return json.loads(done.stdout)


def read_soc_commit(board: Path) -> str:
    feeds = tomllib.loads((board / "feeds.toml").read_text())
    for source in feeds.get("source", []):
        if source.get("kind") == "soc" and source.get("name") == "sm8635":
            return source.get("commit", "")
    raise SelectionError("feeds.toml has no sm8635 SoC source")


def check_selection(data: dict, *, expect: dict, policy_sha: str, soc_commit: str,
                    os_name: str, board: Path) -> dict:
    """Validate one resolved group and return the fields the report keeps."""
    profiles = data["profiles"]
    spec = data["board"]
    prelink = spec["kernel"]["prelink"]

    require(Path(profiles["os"]).name == os_name,
            f"resolved OS profile is {Path(profiles['os']).name}, expected {os_name}")
    require(spec["board"]["os_profile"] == os_name, "board.toml os_profile not selected")
    require(Path(profiles["device"]).resolve() == board.resolve(), "device profile mismatch")
    require(Path(profiles["soc"]).name == SOC.name or "sm8635" in profiles["soc"],
            "SoC profile is not the SM8635 source")
    require(os_name in data["output"] or Path(profiles["os"]).name in data["output"],
            f"output path does not carry the OS name: {data['output']}")
    require(prelink["kernel"] == NATIVE_KERNEL, "prelink kernel path changed")
    require(prelink["kernelcache_sha256"] == policy_sha,
            f"prelink kernelcache pin is {prelink['kernelcache_sha256']}, expected {policy_sha}")
    require(prelink.get("regression_policy", "").startswith("kits/"),
            "regression policy is not the board-owned copy")

    ipsw = spec["ipsw"]
    for key, value in expect.items():
        require(ipsw[key] == value, f"firmware {key} is {ipsw[key]!r}, expected {value!r}")
    return dict(os_profile=os_name, output=data["output"], product=ipsw["product"],
                version=ipsw["version"], build=ipsw["build"], device_class=ipsw["device_class"],
                arch=spec["arch"]["name"], soc_commit=soc_commit,
                kernel=prelink["kernel"], kernelcache_sha256=prelink["kernelcache_sha256"],
                regression_policy=prelink["regression_policy"])


def expect_rejection(fn, label: str) -> str:
    try:
        fn()
    except (SelectionError, subprocess.CalledProcessError, KeyError, FileNotFoundError,
            json.JSONDecodeError) as error:
        return f"{label}: rejected ({type(error).__name__})"
    raise SelectionError(f"failed to detect {label}")


def main(destination: Path = DESTINATION, repo: Path | None = None) -> dict:
    repo = Path(repo or os.getenv("UNIXNU_ROOT", Path.home() / "UniXNU-fork")).resolve()
    soc_commit = read_soc_commit(DEVICE)
    local_soc = subprocess.run(["git", "-C", str(SOC), "rev-parse", "HEAD"],
                               capture_output=True, text=True)
    if local_soc.returncode == 0:
        require(local_soc.stdout.strip() == soc_commit,
                f"local SoC checkout {local_soc.stdout.strip()[:12]} != feeds pin {soc_commit[:12]}")

    stage = stage_tree(repo)
    try:
        # The workflow's own path: board.toml decides, no --os flag.
        target_board = board_copy(None)
        target = resolve(stage, target_board, None)
        target_pin = tomllib.loads((DEVICE / "profiles/os" / TARGET_PROFILE / "profile.toml")
                                   .read_text())["kernel"]["prelink"]["kernelcache_sha256"]
        picked = check_selection(target, expect=TARGET, policy_sha=target_pin,
                                 soc_commit=soc_commit, os_name=TARGET_PROFILE,
                                 board=target_board)

        reference_board = board_copy(REFERENCE_PROFILE)
        reference = resolve(stage, reference_board, REFERENCE_PROFILE)
        reference_pin = reference["board"]["kernel"]["prelink"]["kernelcache_sha256"]
        kept = check_selection(reference, expect=REFERENCE, policy_sha=reference_pin,
                               soc_commit=soc_commit, os_name=REFERENCE_PROFILE,
                               board=reference_board)
        require(kept["product"] != picked["product"], "reference group resolved the target product")
        require(kept["kernelcache_sha256"] != picked["kernelcache_sha256"],
                "reference group shares the target kernelcache pin")

        # Negative 1: the same profile name, version and build with another product must not pass.
        mounted = stage / "profiles/os" / TARGET_PROFILE
        original = mounted.resolve()
        wrong = variant("wrongfw", {'product = "iPhone17,1"': 'product = "iPad17,3"'})
        mounted.unlink()
        mounted.symlink_to(wrong)
        try:
            wrong_data = resolve(stage, target_board, TARGET_PROFILE)
            negative = [expect_rejection(
                lambda: check_selection(wrong_data, expect=TARGET, policy_sha=target_pin,
                                        soc_commit=soc_commit, os_name=TARGET_PROFILE,
                                        board=target_board),
                "same-version wrong firmware")]
        finally:
            mounted.unlink()
            mounted.symlink_to(original)

        # Negative 2: an OS profile that does not exist must fail resolution.
        missing_board = board_copy("ios-27.0.1-000000")
        negative.append(expect_rejection(
            lambda: resolve(stage, missing_board, "ios-27.0.1-000000"), "missing OS profile"))

        # Negative 3: a policy pinned to another kernelcache must be rejected.
        bad_pin = variant("badpin", {target_pin: "0" * 64})
        mounted.unlink()
        mounted.symlink_to(bad_pin)
        try:
            bad_data = resolve(stage, target_board, TARGET_PROFILE)
            negative.append(expect_rejection(
                lambda: check_selection(bad_data, expect=TARGET, policy_sha=target_pin,
                                        soc_commit=soc_commit, os_name=TARGET_PROFILE,
                                        board=target_board),
                "mismatched prelink policy"))
        finally:
            mounted.unlink()
            mounted.symlink_to(original)
    finally:
        shutil.rmtree(stage, ignore_errors=True)

    report = dict(workflow_default=picked, reference=kept, negative=negative,
                  soc_commit=soc_commit,
                  device_repo_head=subprocess.run(["git", "-C", str(DEVICE), "rev-parse", "HEAD"],
                                                  capture_output=True, text=True).stdout.strip(),
                  workflow_default_is_target=(picked["product"] == TARGET["product"]))
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))
    return report


if __name__ == "__main__":
    main()
