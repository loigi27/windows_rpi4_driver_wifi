[CmdletBinding()]
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'

# RPIQ ABI: raspberrypi/windows-drivers, commit 88ee238c9debecce810d208cac1e5f36add3d2a1,
# drivers/mailbox/bcm2836/rpiq.h. GET_CLOCK_RATE only; never SET_CLOCK_RATE.
function New-ClockRequest {
    $words = [uint32[]]@(32, 0, 0x30002, 8, 0, 1, 0, 0)
    $buffer = New-Object byte[] 32
    [Buffer]::BlockCopy($words, 0, $buffer, 0, 32)
    return ,$buffer
}
function Read-ClockResponse([byte[]]$Buffer, [uint32]$Returned) {
    if ($Returned -ne 32 -or $Buffer.Length -ne 32) { throw 'Resposta RPIQ com tamanho incorreto.' }
    $w = New-Object uint32[] 8
    [Buffer]::BlockCopy($Buffer, 0, $w, 0, 32)
    $success = [uint32]2147483648
    if ($w[0] -ne 32 -or $w[1] -ne $success -or $w[2] -ne 0x30002 -or
        $w[3] -ne 8 -or $w[4] -ne ($success + 8) -or $w[5] -ne 1 -or
        $w[6] -eq 0 -or $w[7] -ne 0) {
        throw 'Firmware nao retornou uma resposta GET_CLOCK_RATE EMMC valida.'
    }
    return $w[6]
}
if ($SelfTest) {
    $request = New-ClockRequest
    if ($request.Length -ne 32 -or [BitConverter]::ToUInt32($request, 8) -ne 0x30002) { throw 'Request test failed' }
    $valid = [uint32[]]@(32, 2147483648, 0x30002, 8, 2147483656, 1, 250000000, 0)
    $buffer = New-Object byte[] 32
    [Buffer]::BlockCopy($valid, 0, $buffer, 0, 32)
    if ((Read-ClockResponse $buffer 32) -ne 250000000) { throw 'Valid response test failed' }
    foreach ($index in 0..7) {
        $bad = $valid.Clone()
        $bad[$index] = if ($index -eq 7) { 1 } else { 0 }
        [Buffer]::BlockCopy($bad, 0, $buffer, 0, 32)
        $rejected = $false
        try { $null = Read-ClockResponse $buffer 32 } catch { $rejected = $true }
        if (-not $rejected) { throw "Malformed response accepted: field $index" }
    }
    [Buffer]::BlockCopy($valid, 0, $buffer, 0, 32)
    $rejected = $false
    try { $null = Read-ClockResponse $buffer 28 } catch { $rejected = $true }
    if (-not $rejected) { throw 'Truncated response accepted' }
    Write-Output 'RPIQ request/response tests passed. No device opened.'
    exit 0
}

$log = Join-Path $PSScriptRoot ('Clock-SDIO-{0}.txt' -f (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss-fff'))
$lines = New-Object 'System.Collections.Generic.List[string]'
$lines.Add('Consulta de clock SDIO - nao e driver Wi-Fi nem instalador.')
$lines.Add('GET_CLOCK_RATE, clock EMMC (ID 1). Nenhuma alteracao solicitada.')
$lines.Add(('Data: {0:o}' -f (Get-Date)))
$handle = $null
$code = 0
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class RpiClockNative {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern SafeFileHandle CreateFile(string name, uint access, uint share,
        IntPtr security, uint disposition, uint flags, IntPtr template);
    [DllImport("kernel32.dll", SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool DeviceIoControl(SafeFileHandle device, uint code,
        byte[] input, uint inputSize, [Out] byte[] output, uint outputSize,
        out uint returned, IntPtr overlapped);
}
'@
    $handle = [RpiClockNative]::CreateFile('\\.\RPIQ', 0x80000000L, 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
    if ($handle.IsInvalid) {
        $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        $lines.Add("CreateFile_Win32Error: $nativeError")
        throw (New-Object ComponentModel.Win32Exception($nativeError))
    }
    $request = New-ClockRequest
    $response = New-Object byte[] 32
    [uint32]$returned = 0
    $ok = [RpiClockNative]::DeviceIoControl($handle, 0x0B141F60, $request, 32, $response, 32, [ref]$returned, [IntPtr]::Zero)
    if (-not $ok) { throw (New-Object ComponentModel.Win32Exception([Runtime.InteropServices.Marshal]::GetLastWin32Error())) }
    $rate = Read-ClockResponse $response $returned
    $lines.Add("EMMC_Hz: $rate")
    $lines.Add(('EMMC_kHz: {0}' -f ($rate / 1000)))
    $lines.Add('Leitura concluida. Nao comprova enumeracao SDIO ou funcionamento WLAN.')
} catch {
    $code = 1
    $lines.Add(('ERRO: {0}' -f $_.Exception.Message))
    $lines.Add('Nenhuma frequencia presumida. Envie este TXT para analise.')
} finally {
    if ($null -ne $handle) { $handle.Dispose() }
    $lines | Set-Content -LiteralPath $log -Encoding UTF8
}
exit $code
