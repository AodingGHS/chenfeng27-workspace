# chenfeng27 离线复核附录 · 2026-12-15

返回 [交接主文档](HANDOFF-P09B.md)。以下各段分别从本机 WSL 的仓库根目录运行，A、B 按顺序使用。只需要本地文件，不需要手机或网络。A、B 已按所列命令在本机连跑，退出码为 0。C 为分项复跑方法。脚本会编译和写入临时目录，请预留空间。输出的 FAT 和解压文件只留在本机。不要用打包器重新生成的镜像替代待查成品。

前提包括主文档第 2 节文件、首轮 P0-9A 目录、本机三个 WSL 源码目录和指定 Git 对象，另需 GCC/G++、Python、EDK II 头文件、TianoCompress、mtools、fsck.fat 等。源文件、工具或摘要不同就先查差异。主机测试没有覆盖实际设备驱动和固件分配。

## A. 回读既有候选并复跑配对

`check.sh` 在独立临时目录重建测试所用的 60801 源码。导入 `pack.py` 的校验函数，不调用其打包入口。比较成品摘要、配对程序来源、两套解码器的 FAT、四个文件和四种组合。回放器的两个摘要供审计，差异见主文档第 4 节。

```bash
set -euo pipefail
T=$(mktemp -d)
echo "temporary output $T"
bash diagnostics/p08/check.sh > "$T/check.log" 2> "$T/check.stderr" || { tail -8 "$T/check.stderr"; exit 1; }
tail -4 "$T/check.log"
STAGE=$(tail -1 "$T/check.log" | cut -d' ' -f2)
python3 -B - "$STAGE" "$T" <<'PY'
from pathlib import Path
import sys,json,hashlib
sys.path.insert(0,'diagnostics/p09b')
import pack as p
from check import run,require,digest,compile_gate
s,t=map(Path,sys.argv[1:])
o=Path('out/p09b-jk_wxey4')
m=json.loads((o/'manifest.json').read_text())
img=o/m['image']
require(digest(img)==m['sha256']=='d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66','artifact')
p.check_sources()
require(digest(Path(p.__file__))==m['script_sha256'],'pack.py')
require(m['matrix']=={'before_before':'NO_SLOT', 'before_readback':'NO_SLOT',
                      'readback_before':'INVALID_BUNDLE','readback_readback':'ACCEPT'},'expected matrix')
for k in [p.A,p.T]: require(digest(p.SOURCE/Path(k).name)==m['payload'][k],k)
sys.path.insert(0,str(p.FORK/'scripts'))
from unixnu import vendor_boot as vb,ramdisk
base=vb.parse(p.STOCK.read_bytes())
require(compile_gate(s,t)==m['gate'],'60801 gate')
print('replay',digest(s/'host_replay'),'manifest',m['replay_sha256'])
for k,path in [('before',p.IMAGE),('readback',img)]:
 r=t/(k+'.ram')
 fat=t/(k+'.fat')
 if k=='readback':
  r.write_bytes(p.validate_layout(vb,base,path,m['layout']))
  require(digest(r)==m['packed_sha256'],'ram')
  ramdisk.decode(r,t/'other.fat',p.ROOT)
 else:
  r.write_bytes(vb.parse(path.read_bytes())['ramdisk'])
 print(run(s/'host_replay',r,fat).splitlines()[-1])
 p.inventory(fat,t/k,json.loads(p.MANIFEST.read_text())['original'] if k=='before' else m['payload'])
 if k=='readback': require(digest(fat)==digest(t/'other.fat')==m['fat_sha256'],'FAT')
 print(k,digest(fat))
for desc,expect in m['matrix'].items():
 a,b=desc.split('_')
 result=run(t/'gate',t/a/p.A,t/b/p.T)
 print(desc,result)
 require(result==expect,desc)
print('PASS',digest(img))
PY
```

两次 `chunks=96 failures=0`。旧 FAT 为 `5c4e40e8d5ac3682cbc74b3472b95b09b51dd10e4d943e48b0873ceda3da6a3f`，新 FAT 为 `681fb2699b29cec45543ae81da33a75d3580239c1554343a45a775c18112f3a7`。末行应为 `PASS d3d13fe632feccaa636abf757cf17bebfbd349319d6c1e36f48b4adafe7ebf66`。

## B. 复现旧模型失败和候选内存示例

先核对文件与 A 中清单相同。`l.main()` 使用历史布局 JSON。候选示例单独使用表中实际内核与两项文件长度，复用基线 C 代码中的 `ParseKernel` 和 `PlaceImage`，只改临时测试桩中集合的长度参数。这里用 Python 读取 ADT 并按源码指定默认值，跳过固件分配，不能替代完整的 60801 实机测试。旧检查器如有修改，先评估反例是否仍成立。

```bash
set -euo pipefail
PYTHONPATH=ios27 python3 -B - <<'PY'
from pathlib import Path
import hashlib,json,tempfile,subprocess as sp,shutil
import check_loader_header as h
import check_loader_layout as l
from check_adt_memory import chosen
d=Path('out/p09a-0hh8dkb6')
k=Path('out/firstboot/kernel.macho').resolve()
a=(d/'kernel.macho.adt').read_bytes()
tc=(d/'kernel.macho.trustcache').stat().st_size
m=json.loads(Path('out/p09b-jk_wxey4/manifest.json').read_text())
for f in (k,d/'kernel.macho.adt',d/'kernel.macho.trustcache'):
 if hashlib.sha256(f.read_bytes()).hexdigest()!=m['payload']['EFI/UniXNU/'+f.name]:
  raise ValueError(f'not the P09B input: {f}')
props=chosen(a)
print({key:hex(int.from_bytes(v,'little')) if len(v)<=8 else len(v) for key,v in props.items() if 'dram' in key or 'darwinboot' in key})
print('actual',k.stat().st_size,hashlib.sha256(k.read_bytes()).hexdigest())
mr=h.measure_mr3()
print('MR',mr['descriptor_start'],mr['descriptor_end_exclusive'],mr['first_android_reservation'])
with tempfile.TemporaryDirectory() as tmp:
 p=Path(tmp)
 shutil.copy(l.DEST/'kernel-macho-layout.json',p)
 l.DEST=p
 try: l.main()
 except ValueError as e:
  print('historical checker',e)
  if str(e)!='physBase + memSize exceeds the ADT dram range': raise
 else: raise ValueError('historical control changed')
 exe=h.compile_host(p)

 src=(h.IOS/'loader_header_host.cpp').read_text()
 if src.count(',0,0,0,0,&l);')!=1: raise ValueError('host changed')
 (p/'host.cpp').write_text(src.replace(',0,0,0,0,&l);',f',0,{tc},0,0,&l);'))
 sp.run(['g++','-std=c++17','-fsanitize=undefined','-fno-sanitize-recover=all',p/'host.cpp','-o',exe],check=True)
 fields=sp.check_output([exe,k,str(int(mr['descriptor_start'],16)),str(len(a))],text=True)
 va,end,entry,count,pa,args,tree,used=map(int,fields.split())
 print('layout',list(map(hex,[va,end,entry,pa,args,tree,used,pa+used])))
 db,ds=[int.from_bytes(props[x],'little') for x in ['dram-base','dram-size']]
 ws=int.from_bytes(props.get('darwinboot-memory-size',bytes(8)),'little') or 256<<20
 print('selected window',hex(ws),'reserve check',used<=ws-(2<<20),'args',hex(args),'tree',hex(tree),'tc',hex((tree+len(a)+4095)&~4095))
 print('entry and segments',hex(entry),count,'end',hex(pa+ws),'ADT end',hex(db+ds))
 if any(x in props for x in ('darwinboot-memory-size','darwinboot-memory-excluded')):
  raise ValueError('different window mode')
 if not (used<=ws-(2<<20) and db<=pa and pa+ws<=db+ds):
  raise ValueError('example outside bounds')
PY
```

旧模型预期出现 `physBase + memSize exceeds the ADT dram range`。本次示例 `selected window 0x10000000`，`reserve check True`，`end 0x8d0004000`，`ADT end 0xac0000000`。临时测试桩只适用于所列样本。

## C. 主机回归与失败复现

```bash
python3 -B -m unittest discover -s ios27 -p 'test_*.py'
```

分进程复现选择器、严格身份与旧 ADT 参考问题。此处 ADT 入口使用其诊断校验器，身份检查入口仍用严格模式。依次查看各自的退出码，不能将循环最后一条输出的成功当作全组成功。

```bash
T=$(mktemp -d); export TMPDIR="$T" PYTHONPATH=ios27
set +e
for mode in selection iphone adt; do
python3 -B - "$T" "$mode" >"$T/$mode.log" 2>&1 <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]);m=sys.argv[2]
if m=='selection':
 import check_selection as s
 r=s.main(destination=p/'selection.json')
 print(r['workflow_default_is_target'],r['negative'])
elif m=='iphone':
 import check_iphone as i
 i.main(destination=p/'iphone')
else:
 import check_adt_memory as a
 a.main(audit=a.audit, destination=p/'adt',validator=a.diagnostic_identity)
PY
echo "$mode rc=$?"
tail -6 "$T/$mode.log" | cut -c1-190
done
python3 -B ios27/derive_prelink_policy.py build-logs/ci-private/artifacts/unixnu-chenfeng27-logs-1/prelink.log | head -6
echo policy_exit=${PIPESTATUS[0]}
```

预期 selection 成功，iphone 和 adt 各自失败，prelink 策略样本成功。不要从正式输出目录运行写入参考的刷新流程。

以下为 NativeUfs 主机测试的简化复跑命令，在本机 GCC、VerifiedRoot 源码及 OpenSSL 环境使用。两项 QEMU 原始入口另列。

```bash
set -euo pipefail
ulimit -c 0
T=$(mktemp -d); V=~/UniXNU-fork/kits/VerifiedRoot
cd chenfeng-m1/NativeUfs/tests || exit 1
g++ --version | head -1; qemu-system-aarch64 --version | head -1
flags=(-fsanitize=address,undefined -fno-sanitize-recover=all -O1 -g)
gcc -c -std=c11 "${flags[@]}" -I"$V/include" "$V/src/verified_root.c" -o "$T/vr.o"
for f in CompletionWait RootLayout RootWindowRead RootDiagnostics RootPublication SmmuTakeover TransferPoll ChenfengM1 RootCommands VerifiedTableCache; do
  extra=(); if [ "$f" = VerifiedTableCache ]; then extra=(-I"$V/include" "$T/vr.o"); fi
  g++ -std=c++17 "${flags[@]}" "$f.cpp" "${extra[@]}" -o "$T/$f" -lcrypto -pthread
  timeout 60 "$T/$f"
  echo "$f PASS"
done
python3 -B check_legacy_descriptors.py --output "$T/legacy" --compiler g++
```

单独复现原始入口。第一条预期在 ARM64 测试桩编译阶段失败，第二条预期在 Linux 编译动态库时失败。临时对照用过的变化见主文档第 5 节，未写回仓库。

```bash
T=$(mktemp -d)
V=~/UniXNU-fork/kits/VerifiedRoot
cd chenfeng-m1/NativeUfs/tests || exit 1
timeout 115 python3 -B check_arm64_root_commands.py --output "$T/arm"
echo "arm rc=$?"
timeout 115 python3 -B check_qemu_root_commands.py --output "$T/root" --verified-root "$V" --openssl-prefix /usr
echo "root rc=$?"
```

## D. 核对工作区源码身份

Windows PowerShell 从仓库根目录运行下段。主仓与三个板仓各自读取已跟踪和未忽略的新文件。仅对列出的后缀做摘要，包含归档中的代码，排除 Markdown、日志、无后缀配置、忽略目录和 WSL 外部源码。摘要受工作区字节与 Windows 路径排序影响。另做的 JSON 解析独立于这组后缀。

```powershell
@'
import hashlib, subprocess
from pathlib import Path
suffixes = set('.py .sh .ps1 .cpp .c .h .S .inc .cmd .mk .patch .toml .dts .dtsi .inf .dsc .fdf .dec .pyw .yaml .yml'.split())
for w in [Path('.'), *sorted(Path('device-repos').glob('UniXNU-*'))]:
    paths = subprocess.check_output(['git', '-C', str(w), 'ls-files', '-z',
                                     '--cached', '--others', '--exclude-standard'])
    files = [w / f for f in paths.decode().split('\0') if f]
    files = sorted(p for p in files if p.is_file() and p.suffix in suffixes)
    digest = hashlib.sha256()
    for p in files:
        digest.update(p.as_posix().encode() + b'\0' + hashlib.sha256(p.read_bytes()).digest())
    print(w, len(files), digest.hexdigest())
'@ | python -B -
```

| 仓 | 文件数 | 复核时的 SHA-256 |
|---|---:|---|
| 主仓 | 1,747 | `b49a9df614d2d9eec9b72d67b40f8a4e99dc3528a9a503ee344799b077c5e31d` |
| UniXNU-chenfeng27 | 13 | `e1496052ff6f23921a17130b84bf7d0f952d09c1a963e132a75b6e2f07a8cdd7` |
| UniXNU-chenfeng27-probe | 9 | `a96c76566701661e0b1744f8eadb47f626b712056a59eebb191fe43b5e3c5584` |
| UniXNU-sm8635-common | 4 | `5192cebc2a80c53c96684b97162c016efcaa1ca6467dd6775cbd3f3305fb6b12` |
