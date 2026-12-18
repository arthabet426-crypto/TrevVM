param(
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
$qemu = Join-Path $root 'qemu\qemu-system-x86_64.exe'
$disk = Join-Path $root 'trevvm.qcow2'
$firmwareDirectory = Join-Path $root 'firmware'
$firmwareCode = Join-Path $firmwareDirectory 'OVMF_CODE_4M.fd'
$firmwareVarsTemplate = Join-Path $firmwareDirectory 'OVMF_VARS_4M.fd'
$stateDirectory = Join-Path $env:LOCALAPPDATA 'TrevVM'
$vars = Join-Path $stateDirectory 'OVMF_VARS.fd'
$serialLog = Join-Path $stateDirectory 'qemu-serial.log'
$processFile = Join-Path $stateDirectory 'qemu.pid'

foreach ($requiredFile in @($qemu, $disk, $firmwareCode, $firmwareVarsTemplate)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required TrevVM file is missing: $requiredFile"
    }
}

if (Test-Path -LiteralPath $processFile) {
    $previousPid = [int](Get-Content -LiteralPath $processFile -Raw)
    $previousProcess = Get-Process -Id $previousPid -ErrorAction SilentlyContinue
    if ($previousProcess -and $previousProcess.ProcessName -eq 'qemu-system-x86_64') {
        throw "TrevVM is already running (PID $previousPid). Use Stop-TrevVM.ps1 first."
    }
    Remove-Item -LiteralPath $processFile -Force
}

foreach ($port in @(3000, 4444)) {
    $listener = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if ($listener) {
        throw "Port $port is already in use. Close the other application and try again."
    }
}

New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null
if (-not (Test-Path -LiteralPath $vars)) {
    Copy-Item -LiteralPath $firmwareVarsTemplate -Destination $vars
}

$diskArgument = 'file="{0}",if=virtio,format=qcow2' -f $disk
$serialArgument = 'file:"{0}"' -f $serialLog
$arguments = @(
    '-machine', 'q35,accel=tcg,usb=off',
    '-m', '4096',
    '-smp', '2',
    '-drive', "if=pflash,format=raw,unit=0,file=$firmwareCode,readonly=on",
    '-drive', "if=pflash,format=raw,unit=1,file=$vars",
    '-drive', $diskArgument,
    '-netdev', 'user,id=net0,hostfwd=tcp:127.0.0.1:3000-:6080',
    '-device', 'virtio-net-pci,netdev=net0',
    '-display', 'none',
    '-serial', $serialArgument,
    '-monitor', 'tcp:127.0.0.1:4444,server,nowait',
    '-no-reboot'
)

$quotedArguments = foreach ($argument in $arguments) {
    '"' + ([regex]::Replace($argument, '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
}
$argumentLine = $quotedArguments -join ' '
$process = Start-Process -FilePath $qemu -ArgumentList $argumentLine -PassThru -WindowStyle Hidden
Set-Content -LiteralPath $processFile -Value $process.Id

Write-Host 'Starting TrevVM. The first boot may take a few minutes.'
$deadline = (Get-Date).AddMinutes(5)
$ready = $false
$lastConnectionError = $null
while ((Get-Date) -lt $deadline) {
    if (-not (Get-Process -Id $process.Id -ErrorAction SilentlyContinue)) {
        Remove-Item -LiteralPath $processFile -Force -ErrorAction SilentlyContinue
        $serialOutput = if (Test-Path -LiteralPath $serialLog) {
            (Get-Content -LiteralPath $serialLog -Raw).Trim()
        } else {
            'No serial output was captured.'
        }
        throw "QEMU exited during startup. Check $serialLog for details. Serial output: $serialOutput"
    }

    $client = [System.Net.Sockets.TcpClient]::new()
    $connect = $null
    try {
        $connect = $client.BeginConnect('127.0.0.1', 3000, $null, $null)
        if ($connect.AsyncWaitHandle.WaitOne(1000)) {
            $client.EndConnect($connect)
            $ready = $true
            break
        }
    } catch [System.Net.Sockets.SocketException] {
        $lastConnectionError = $_.Exception.Message
    } finally {
        if ($connect) {
            $connect.AsyncWaitHandle.Dispose()
        }
        $client.Dispose()
    }
    Start-Sleep -Seconds 2
}

if (-not $ready) {
    $detail = if ($lastConnectionError) { " Last connection error: $lastConnectionError" } else { '' }
    throw "TrevVM did not become ready. It may still be booting; check $serialLog before stopping it.$detail"
}

if (-not $NoBrowser) {
    Start-Process 'http://127.0.0.1:3000/vnc.html?autoconnect=true&resize=remote'
}
Write-Host 'TrevVM is open at http://127.0.0.1:3000'
Write-Host 'Keep this folder in place; the VM disk stores your changes.'
