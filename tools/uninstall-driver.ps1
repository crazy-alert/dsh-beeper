# Removes the InpOutx64 kernel driver. Run elevated (UAC).
# ASCII only on purpose: Windows PowerShell 5.1 reads BOM-less .ps1 as ANSI.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$log = Join-Path $root 'uninstall_log.txt'
$sysPath = Join-Path $env:SystemRoot 'System32\drivers\InpOutx64.sys'
$svc = 'inpoutx64'

function Log([string]$m) {
    $line = ('{0:HH:mm:ss} {1}' -f (Get-Date), $m)
    Add-Content -LiteralPath $log -Value $line -Encoding ASCII
    Write-Host $line
}
function Run([string]$exe, [string[]]$arguments) {
    $o = [IO.Path]::GetTempFileName(); $e = [IO.Path]::GetTempFileName()
    $p = Start-Process -FilePath $exe -ArgumentList $arguments -Wait -PassThru -NoNewWindow `
        -RedirectStandardOutput $o -RedirectStandardError $e
    $out = Get-Content -LiteralPath $o -Raw -ErrorAction SilentlyContinue
    $err = Get-Content -LiteralPath $e -Raw -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $o, $e -ErrorAction SilentlyContinue
    return [pscustomobject]@{ ExitCode = $p.ExitCode; Output = (("$out`n$err").Trim()) }
}

Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
try {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    if (-not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Log 'ERROR: process is not elevated'; exit 10
    }
    Log ("Running as " + $id.Name)
    $st = Run 'sc.exe' @('stop', $svc)
    Log ("sc stop exit=" + $st.ExitCode + " :: " + $st.Output)
    Start-Sleep -Milliseconds 800
    $d = Run 'sc.exe' @('delete', $svc)
    Log ("sc delete exit=" + $d.ExitCode + " :: " + $d.Output)
    if (Test-Path -LiteralPath $sysPath) {
        Remove-Item -LiteralPath $sysPath -Force -ErrorAction Stop
        Log "Removed $sysPath"
    }
    try {
        Remove-MpPreference -ExclusionPath $sysPath -ErrorAction SilentlyContinue
        Remove-MpPreference -ExclusionPath $root -ErrorAction SilentlyContinue
        Log 'Defender exclusions removed (if present)'
    } catch { Log ("Defender: " + $_.Exception.Message) }
    Log 'DONE'
    exit 0
}
catch { Log ("ERROR: " + $_.Exception.Message); exit 99 }
