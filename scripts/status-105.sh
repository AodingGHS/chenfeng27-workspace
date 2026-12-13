#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/status-105.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - <<'PY'
import pathlib
w = pathlib.Path('/mnt/e/新建文件夹 (2)')
status = w / 'STATUS.md'
add = """
## 105. 里程碑：UFS 控制器在真机上完全可访问（2026-12-11 06:49）

`native-ufs-probe=2` 真机输出（`NATIVE_UFS inspect`，`NativeUfs.cpp:231`）：

```
gdsc=f822f800   memphygdsc=f822f800
axi=00000001    ahb=00000001    unipro=00000001
txsym=00000001  rxsym=00000001  aux=00000001
hc_read=1  cap=d5c7031f  ver=00000400
is=00000400  hcs=00000001  hce=00000001  utrlba=c22f1000
```

逐项解读：

| 值 | 含义 |
|---|---|
| `gdsc=f822f800` | bit31=1 → GCC 的 UFS PHY 电源域 **PWR_ON**，bootloader 已上电 |
| `axi/ahb/unipro/txsym/rxsym/aux = 1` | 所有相关时钟分支**已使能**（CLK_OFF=0）|
| `hc_read=1` | 控制器 MMIO 映射成功并读出了寄存器 |
| `cap=d5c7031f` `ver=000400` | 合法的 **UFSHCI 4.0** 能力/版本寄存器 |
| `hcs=1` `hce=1` `utrlba=c22f1000` | 控制器已使能、请求队列已建立、链路已就绪（bootloader 留下的状态）|

**结论：控制器、时钟、电源、MMIO、链路全部正常** —— UFS 移植最大的一道坎跨过去了。此处 panic 是 `probe=2` 打完即停（有意）。

### 105.1 下一步：数据通路（probe=10）

用修完类名冲突的内核（`77c8dbd13838b8fd…`）重打了三个探针镜像：

| 文件 | sha256（前 24）| 参数 |
|---|---|---|
| `out/vendor_boot-chenfeng-ipad-ufsprobe10b.img` | `d42eaa6d1dba8c6dddd79297` | `native-ufs-probe=10`（bring-up + userdata GPT + 首块）|
| `out/vendor_boot-chenfeng-ipad-ufsprobe11b.img` | `ffc893141f803c34909b3408` | `native-ufs-probe=11`（根窗口 + GPT 签名）|
| `out/vendor_boot-chenfeng-ipad-ufsroot1b.img` | `fd3a544dd360ac71fc297be5` | `pmgr=2 native-ufs-root=1`（发布根卷）|
"""
text = status.read_text(encoding='utf-8')
if '## 105. 里程碑：UFS 控制器在真机上完全可访问' not in text:
    status.write_text(text.rstrip('\n') + '\n' + add, encoding='utf-8')
    print('appended section 105')
else:
    print('already present')
PY
echo "STATUS_105_DONE"
