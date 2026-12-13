import getpass
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tomllib

ROOT = Path(__file__).resolve().parent
HOME = Path(os.environ["LOCALAPPDATA"]) / "ChenfengDeepSeek"
CATALOG = ROOT / "ios27" / "deepseek-models.json"
MODEL = "deepseek-v4-pro"
CONFIG = f"""model = "{MODEL}"
model_provider = "deepseek"
model_reasoning_effort = "high"
model_catalog_json = "{CATALOG.as_posix()}"
web_search = "disabled"
[model_providers.deepseek]
name = "DeepSeek"
base_url = "https://api.deepseek.com/"
wire_api = "responses"
env_key = "DEEPSEEK_API_KEY"
"""
PROMPT = ("请先阅读 AI-HANDOFF.md，继续小米 Civi 4 Pro 的 iOS 27.0.1 适配。"
          "先在本机复现离线检查，用中文汇报。不要操作手机或上传固件。")


def find_cli():
    shell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    command = ("[Console]::OutputEncoding=[Text.Encoding]::UTF8; "
               "(Get-AppxPackage -Name OpenAI.Codex | Select-Object -First 1).InstallLocation")
    proc = subprocess.run([shell, "-NoProfile", "-NonInteractive", "-Command", command],
                          capture_output=True, timeout=15)
    folder = proc.stdout.decode("utf-8-sig").strip()
    exe = Path(folder) / "app/resources/codex.exe"
    if proc.returncode or not exe.is_absolute() or not exe.is_file():
        raise RuntimeError("找不到 Codex 桌面版的命令行程序，请检查应用是否仍已安装。")
    return exe


def validate(cfg):
    expected = tomllib.loads(CONFIG)
    for key in ("model", "model_provider", "model_catalog_json"):
        if cfg.get(key) != expected[key]:
            raise RuntimeError(f"配置项 {key} 已变化，请检查 {HOME / 'config.toml'}")
    provider = cfg.get("model_providers", {}).get("deepseek", {})
    fields = ("base_url", "wire_api", "env_key")
    if (any(provider.get(k) != expected["model_providers"]["deepseek"][k] for k in fields)
            or any(k in provider for k in ("auth", "experimental_bearer_token", "env_http_headers"))
            or provider.get("requires_openai_auth")):
        raise RuntimeError("DeepSeek 接口或认证配置有变化，已在输入密钥前停止。")


def main():
    print("DeepSeek V4 Pro   |   小米 Civi 4 Pro 适配", flush=True)
    if hashlib.sha256(CATALOG.read_bytes()).hexdigest() != "6cbd0c54ed16cf805e8e17e9bf693d4f874c23f8cc929d36e126b57d2df7ac45":
        raise RuntimeError("模型目录校验失败。")
    exe = find_cli()
    HOME.mkdir(exist_ok=True)
    path = HOME / "config.toml"
    if not path.exists():
        with path.open("x", encoding="utf-8") as f:
            f.write(CONFIG)
    validate(tomllib.loads(path.read_text(encoding="utf-8-sig")))
    env = dict(os.environ, CODEX_HOME=str(HOME))
    env.pop("DEEPSEEK_API_KEY", None)
    if sys.argv[1:] == ["-Check"]:
        result = subprocess.run([exe, "debug", "models"], env=env, cwd=ROOT,
                                stdout=subprocess.PIPE, timeout=25, check=True)
        data = json.loads(result.stdout)
        if MODEL not in {m["slug"] for m in (data["models"] if isinstance(data, dict) else data)}:
            raise RuntimeError("Codex 未识别 DeepSeek。")
        print("PASS: provider, catalog, Codex CLI")
        return 0
    if sys.argv[1:]:
        raise RuntimeError("请直接双击启动器，不要在命令行附加密钥。")
    if not sys.stdin.isatty():
        raise RuntimeError("请从资源管理器双击启动器，以便安全输入密钥。")
    print("下一步将调用 DeepSeek API，按用量付费。助手读取的项目上下文会发送给 DeepSeek。")
    print("请粘贴后按回车，输入时不显示字符。直接回车可取消。", flush=True)
    while True:
        key = getpass.getpass("DeepSeek API Key: ").strip()
        if not key:
            print("已取消，未调用 API。")
            return 0
        if key.startswith("sk-") and key.isascii() and not any(c.isspace() for c in key):
            break
        print("格式不正确，请粘贴 sk- 开头的 DeepSeek API Key。")
    env["DEEPSEEK_API_KEY"] = key
    return subprocess.call([exe, "-C", str(ROOT), "--sandbox", "workspace-write",
                            "--ask-for-approval", "on-request", PROMPT], cwd=ROOT, env=env)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (KeyboardInterrupt, EOFError):
        sys.exit(0)
    except Exception as exc:
        print(f"启动失败  {exc}", file=sys.stderr)
        sys.exit(1)
