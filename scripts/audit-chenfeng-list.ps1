# Cross-check historical observations only. No access to the device.
param([UInt64]$List = 0xC22F1000L, [UInt64]$Bias = 0x800000000L)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$map = Join-Path $root 'chenfeng-mu/Platforms/Xiaomi/chenfengPkg/Library/MemoryMapLib/MemoryMapLib.c'
$file = Get-Content -Raw -Encoding UTF8 -LiteralPath $map
$history = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root 'STATUS.md')
$candidate = $List + $Bias
'Historical check only: UTRLBA=0x{0:X}, biased candidate=0x{1:X}' -f $List,$candidate
'MemoryMapLib.c SHA256 ' + (Get-FileHash $map).Hash
foreach ($region in [regex]::Matches($file,'\{"([^"]+)",\s*0x([0-9a-fA-F]+),\s*0x([0-9a-fA-F]+),([^}]+)\}')) {
    $start = [Convert]::ToUInt64($region.Groups[2].Value,16)
    $end = $start + [Convert]::ToUInt64($region.Groups[3].Value,16)
    if ($start -le $List -and $List -lt $end) {
        'Raw address in {0} [0x{1:X},0x{2:X}) {3}' -f $region.Groups[1].Value,$start,$end,$region.Groups[4].Value
    }
}
$samples = [regex]::Matches($history,'DARWINBOOT: ARM64 va=0x[0-9A-Fa-f]+ pa=0x([0-9A-Fa-f]+) args=0x([0-9A-Fa-f]+)\s+entry=0x[0-9A-Fa-f]+ owned=0x([0-9A-Fa-f]+)')
if (!$samples.Count) { throw 'No historical boot records' }
foreach ($record in $samples) {
    $base,$argAddress,$owned = foreach ($i in 1..3) { [Convert]::ToUInt64($record.Groups[$i].Value,16) }
    if ($argAddress -le $base -or $argAddress -ge $base+$owned) { throw 'Invalid boot record' }
    $overlap = ($candidate -ge $base -and $candidate+4096 -le $argAddress)
    'Before boot args [0x{0:X},0x{1:X}) contains candidate page: {2}' -f $base,$argAddress,$overlap
}
