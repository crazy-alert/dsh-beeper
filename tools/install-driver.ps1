# Installs the InpOutx64 kernel driver. Run elevated (UAC).
# ASCII only on purpose: Windows PowerShell 5.1 reads BOM-less .ps1 as ANSI.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$log = Join-Path $root 'install_log.txt'
$sysPath = Join-Path $env:SystemRoot 'System32\drivers\InpOutx64.sys'
$svc = 'inpoutx64'
$binPath = '\SystemRoot\System32\drivers\InpOutx64.sys'

function Log([string]$m) {
    $line = ('{0:HH:mm:ss} {1}' -f (Get-Date), $m)
    Add-Content -LiteralPath $log -Value $line -Encoding ASCII
    Write-Host $line
}

function Run([string]$exe, [string[]]$arguments) {
    $o = [IO.Path]::GetTempFileName()
    $e = [IO.Path]::GetTempFileName()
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
        Log 'ERROR: process is not elevated'
        exit 10
    }
    Log ("Running as " + $id.Name)

    # Defender exclusions (best effort): driver and tool folder.
    try {
        Add-MpPreference -ExclusionPath $sysPath -ErrorAction Stop
        Log "Defender: exclusion added $sysPath"
    } catch { Log ("Defender: driver exclusion failed: " + $_.Exception.Message) }
    try {
        Add-MpPreference -ExclusionPath $root -ErrorAction Stop
        Log "Defender: exclusion added $root"
    } catch { Log ("Defender: folder exclusion failed: " + $_.Exception.Message) }

    Copy-Item -LiteralPath (Join-Path $root 'InpOutx64.sys') -Destination $sysPath -Force -ErrorAction Stop
    Log "Driver copied: $sysPath"

    $q = Run 'sc.exe' @('query', $svc)
    if ($q.ExitCode -ne 0) {
        $c = Run 'sc.exe' @('create', $svc, 'type=', 'kernel', 'start=', 'auto', 'binPath=', $binPath, 'DisplayName=', 'InpOutx64')
        Log ("sc create exit=" + $c.ExitCode + " :: " + $c.Output)
        if ($c.ExitCode -ne 0) { Log 'ERROR: failed to create service'; exit 20 }
    } else {
        Log 'Service already exists, reconfiguring'
        $cf = Run 'sc.exe' @('config', $svc, 'start=', 'auto', 'binPath=', $binPath)
        Log ("sc config exit=" + $cf.ExitCode + " :: " + $cf.Output)
    }

    $s = Run 'sc.exe' @('start', $svc)
    Log ("sc start exit=" + $s.ExitCode + " :: " + $s.Output)

    $q2 = Run 'sc.exe' @('query', $svc)
    Log ("sc query exit=" + $q2.ExitCode + " :: " + $q2.Output)
    if ($q2.Output -notmatch 'RUNNING') {
        Log 'ERROR: service is not RUNNING'
        exit 21
    }
    Log 'DONE'
    exit 0
}
catch {
    Log ("ERROR: " + $_.Exception.Message)
    exit 99
}
