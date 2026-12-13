param([switch]$Check)
$cmd = Join-Path $PSScriptRoot 'Start-DeepSeek.cmd'
if ($Check) { & $cmd -Check } else { & $cmd }
exit $LASTEXITCODE
