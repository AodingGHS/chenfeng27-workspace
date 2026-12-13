# Read-only Android ADB sampling. Pass a new output path for each boot.
param([Parameter(Mandatory=$true)][string]$OutputFile)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $OutputFile) {throw 'Choose a new output file'}
if ((adb.exe -d shell getprop ro.product.device).Trim() -ne 'chenfeng') {throw 'Wrong model'}
$probe=@'
echo META
getprop ro.product.device
getprop ro.build.version.incremental
getprop ro.boot.slot_suffix
cat /sys/devices/soc0/soc_id
getconf PAGESIZE
uname -r
getprop sys.boot_completed
id -u
echo MEMINFO
grep -E "^(MemTotal|CmaTotal|CmaFree):" /proc/meminfo
echo ZONES
grep -E "zone +[A-Z]|^[[:space:]]+(present|managed|spanned|cma|start_pfn:) " /proc/zoneinfo
echo BLOCKS
ls -1 /sys/devices/system/memory | grep -E "^memory[0-9]+$"
echo ACCESS
for f in /proc/iomem /proc/device-tree/memory/reg /sys/devices/system/memory/block_size_bytes /sys/firmware/fdt /sys/firmware/efi/memmap; do if [ -r "$f" ]; then echo "$f readable"; else echo "$f unavailable"; fi; done
echo NODES
cd /sys/firmware/devicetree/base/reserved-memory || exit 2
for f in */; do echo "NODE ${f%/}"; ls -1 "$f" || exit 3; done
echo END
'@
$rows=adb.exe -d shell ($probe.Replace("`r",""))
if ($LASTEXITCODE -ne 0 -or $rows[-1].Trim() -ne 'END') {throw 'Incomplete capture'}
$rows | Set-Content -Encoding utf8 -LiteralPath $OutputFile
