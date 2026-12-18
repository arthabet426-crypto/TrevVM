$ErrorActionPreference = 'Stop'

$processFile = Join-Path $env:LOCALAPPDATA 'TrevVM\qemu.pid'
if (-not (Test-Path -LiteralPath $processFile)) {
    Write-Host 'TrevVM is not running.'
    exit 0
}

$processId = [int](Get-Content -LiteralPath $processFile -Raw)
$process = Get-Process -Id $processId -ErrorAction SilentlyContinue
if (-not $process) {
    Remove-Item -LiteralPath $processFile -Force
    Write-Host 'TrevVM is not running.'
    exit 0
}
if ($process.ProcessName -ne 'qemu-system-x86_64') {
    throw "The recorded PID $processId is not QEMU. Remove the stale PID file before retrying."
}

$client = [System.Net.Sockets.TcpClient]::new()
try {
    $client.Connect('127.0.0.1', 4444)
    $stream = $client.GetStream()
    $writer = [System.IO.StreamWriter]::new($stream)
    $writer.AutoFlush = $true
    $writer.WriteLine('system_powerdown')
} finally {
    $client.Dispose()
}

if (-not $process.WaitForExit(60000)) {
    throw 'The guest did not shut down within 60 seconds. Leave the VM running and try again later.'
}

Remove-Item -LiteralPath $processFile -Force -ErrorAction SilentlyContinue
Write-Host 'TrevVM shut down cleanly.'
