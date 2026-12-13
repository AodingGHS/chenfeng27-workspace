# Collect only memory attributes and boot-time reservation lines. No device writes.
param([Parameter(Mandatory=$true)][string]$OutputFile)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $OutputFile) { throw 'Choose a new output file' }
if ((adb.exe -d shell getprop ro.product.device) -ne 'chenfeng') { throw 'Expected chenfeng' }
$cmd=@'
set -e
[ "$(id -u)" = 0 ] || exit 5
[ "$(getprop ro.product.device)" = chenfeng ] || exit 6
echo META
getprop ro.product.device
getprop ro.build.version.incremental
getprop ro.boot.slot_suffix
cat /sys/devices/soc0/soc_id
getconf PAGESIZE
uname -r
getprop sys.boot_completed
id -u
cat /sys/devices/system/memory/block_size_bytes
echo MEMINFO
grep -E "^(MemTotal|CmaTotal|CmaFree):" /proc/meminfo
echo ZONES
grep -E "zone +[A-Z]|^[[:space:]]+(present|managed|spanned|cma|start_pfn:) " /proc/zoneinfo
echo IOMEM
grep -iE " : (System RAM|reserved|ramoops|cma)$" /proc/iomem
echo BOOTLOG
dmesg | grep -iE "^\[ *0\.0+\] (OF: (fdt: )?reserved mem|reserved memory: created CMA memory pool|cma: Reserved|early memory node ranges|  node +[0-9]+ +\[mem )" || :
echo PROPERTIES
cd /sys/firmware/devicetree/base
for f in "#address-cells" "#size-cells" memory/reg memory/ddr_size "reserved-memory/#address-cells" "reserved-memory/#size-cells" reserved-memory/*/reg reserved-memory/*/size reserved-memory/*/alignment reserved-memory/*/alloc-ranges reserved-memory/*/no-map reserved-memory/*/reusable; do
  echo "PROP $f"
  od -An -tx1 -v "$f"
done
echo END
'@
$rows=adb.exe -d shell ("su -c '"+$cmd.Replace("`r","")+"'")
if ($LASTEXITCODE -ne 0 -or $rows[0].Trim() -ne 'META' -or $rows[-1].Trim() -ne 'END') {throw 'Incomplete capture'}
$rows | Set-Content -Encoding utf8 -LiteralPath $OutputFile
