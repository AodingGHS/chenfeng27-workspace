param([string]$Path = 'C:\cf\userdata.img')
$ErrorActionPreference = 'Stop'
$stream = [IO.File]::OpenRead($Path)
$sha = [Security.Cryptography.SHA256]::Create()
function ConvertTo-WindowDigest([byte[]]$Bytes) {
    return [BitConverter]::ToString($Bytes).Replace('-', '').ToLowerInvariant()
}
try {
    $m = New-Object byte[] 4096
    if ($stream.Read($m,0,4096) -ne 4096 -or [Text.Encoding]::ASCII.GetString($m,0,8) -cne 'SHNGROOT' -or
        [BitConverter]::ToUInt32($m,8) -ne 1 -or [BitConverter]::ToUInt32($m,12) -ne 2 -or
        [BitConverter]::ToUInt64($m,16) -ne $stream.Length) { throw 'Unexpected SHNGROOT layout' }
    if ((ConvertTo-WindowDigest $sha.ComputeHash($m,0,4064)) -ne (ConvertTo-WindowDigest $m[4064..4095])) {
        throw 'Manifest SHA-256 mismatch'
    }
    $buf = New-Object byte[] (4MB)
    $last = 1MB
    for ($i=0; $i -lt 2; $i++) {
        $e = 24+128*$i
        $name = [Text.Encoding]::ASCII.GetString($m,$e,32).TrimEnd([char]0)
        $offset = [BitConverter]::ToUInt64($m,$e+32)
        $size = [BitConverter]::ToUInt64($m,$e+40)
        $expected = ConvertTo-WindowDigest $m[($e+56)..($e+87)]
        if ($name -cne @('OS','SystemOS')[$i] -or $offset -lt $last -or $offset -gt $stream.Length -or
            $size -eq 0 -or $size -gt ($stream.Length-$offset) -or $offset%4096 -or $size%512) { throw "Bad window $i" }
        $stream.Position = $offset
        $last = $offset+$size
        $sha.Initialize()
        while ($stream.Position -lt $last) {
            $n = $stream.Read($buf,0,[Math]::Min([long]$buf.Length,[long]($last-$stream.Position)))
            if (!$n) { throw "Short read $name" }
            [void]$sha.TransformBlock($buf,0,$n,$null,0)
        }
        [void]$sha.TransformFinalBlock($buf,0,0)
        $digest = ConvertTo-WindowDigest $sha.Hash
        if ($digest -ne $expected) { throw "$name SHA-256 $digest expected $expected" }
        "PASS $name offset=$offset bytes=$size SHA256=$digest"
    }
} finally {
    $sha.Dispose()
    $stream.Dispose()
}
