#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-116.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 116. 首次根启动镜像（不做签名验证）已就绪（2026-12-11 16:13）

### 116.1 改动：去掉根签名验证（首次启动专用）

项目里 `NativeUfs` 对 `vr_*` / `verified_root_*` 是**无条件引用**，直接删对象会链接失败。
改法：`scripts/build-native-ufs.sh` 编入一个**permissive 桩**（`build/native-ufs/boot_stub.c`）：

```c
const uint8_t verified_root_key[VR_KEY_BYTES];        // 全 0
const uint8_t verified_root_policies[32];
const uint32_t verified_root_policy_count = 0;
int vr_open(...)          { ...; return VR_OK; }      // 接受任何 envelope
int vr_open_header(...)   { return vr_open(...); }
int vr_verify_block(...)  { return VR_OK; }           // 接受任何块
```

同时从驱动编译命令里剔除 `-DNATIVE_VERIFIED_BLOCK=1`、`-DNATIVE_VERIFIED_BLOCK_MULTI_POLICY=1`、
`-DNATIVE_VERIFIED_POLICY_HANDOFF=1` 与 `kits/VerifiedRoot/include`。

### 116.2 产物

| 文件 | sha256 | 说明 |
|---|---|---|
| 内核 | `7b2464b0c9d47168…` | 含 permissive VerifiedRoot 桩 |
| `out/vendor_boot-chenfeng-ipad-firstboot.img` | `924ad979c4427103…` | 启动参数 `cpus=1 pmgr=2 native-ufs-root=1 native-ufs-dma=1` |
| `out/chenfeng/userdata/userdata-root.img` | 9,382,658,048 字节 | OS `e5634d04…` + SystemOS `b4908cde…`（第 115 节）|

### 116.3 首次启动的完整命令（待执行；第 3 步会清空 Android 数据）

```bash
fastboot flash userdata "E:\\新建文件夹 (2)\\out\\chenfeng\\userdata\\userdata-root.img"   # 8.74 GiB，破坏性
fastboot flash vendor_boot_a "E:\\新建文件夹 (2)\\out\\vendor_boot-chenfeng-ipad-firstboot.img"
fastboot boot "E:\\新建文件夹 (2)\\out\\Mu-chenfeng-crumb2.img"
```

⚠️ 第 1 条会覆盖设备 userdata（Android 全部数据），执行前必须确认。
"""
text = status.read_text(encoding='utf-8')
if '## 116. 首次根启动镜像（不做签名验证）' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 116')
else:
    print('already present')
PY
echo "STATUS_116_DONE"
