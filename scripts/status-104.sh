#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-104.sh.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 104. 真机首个 UFS 相关 panic：类名重复（2026-12-11 06:43）

### 104.1 现象

真机刷 UFS 镜像后：

```
OSMetaClass:: Kext com.apple.iokit.IOStorageFamily class IOBlockStorageDriver
device is a duplicate: ktext __kernel__ already has a class by that name   OSMetaClass.cpp:896
```

### 104.2 根因与解法

我们把 `refer/IOStorageFamily/IOBlockStorageDevice.cpp` 编进内核时，它用
`OSDefineMetaClassAndAbstractStructors(IOBlockStorageDevice, IOService)` 以原名注册；
而原始 IOStorageFamily kext 仍在 kernel collection 里（APFS 依赖它，删 prelink root 也去不掉），于是类名冲突。

参考实现 `scripts/build-sheng-source-storage.py:171-182` 的做法正是**编译前改写注册宏**，把类注册成
`UniXNUBlockStorageDevice`：

```cpp
OSDefineMetaClassWithInit(IOBlockStorageDevice, IOService, )
IOBlockStorageDevice::MetaClass::MetaClass()
    : OSMetaClass("UniXNUBlockStorageDevice", IOService::metaClass, sizeof(IOBlockStorageDevice)) {}
OSDefineAbstractStructors(IOBlockStorageDevice, IOService)
OSDefineOperatorMethods(IOBlockStorageDevice)
```

已把同样的改写加进 `scripts/build-native-ufs.sh`（另加 `-DNATIVE_UFS_SOURCE_API=1`、
`-DNATIVE_VERIFIED_POLICY_HANDOFF=1`，与参考一致）。

### 104.3 产物

| 文件 | sha256 |
|---|---|
| 内核 | `77c8dbd13838b8fd9274bd82…`（`UniXNUBlockStorageDevice` 1 处、`NativeUfs` 199 处）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe2-b.img` | `33b8f79392537641…`（`native-ufs-probe=2`）|

```bash
fastboot flash vendor_boot "E:\\新建文件夹 (2)\\out\\vendor_boot-chenfeng-ipad-ufsprobe2-b.img"
fastboot boot "E:\\新建文件夹 (2)\\out\\Mu-chenfeng-crumb2.img"
```

`probe=2` 只读：打印 GCC 的 GDSCR/AXI/AHB 门控与控制器 ID/CAP/VER，不写任何寄存器。
"""
text = status.read_text(encoding='utf-8')
if '## 104. 真机首个 UFS 相关 panic' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 104')
else:
    print('already present')
PY
echo "STATUS_104_DONE"
