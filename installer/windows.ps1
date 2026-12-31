# SoC CLI installer for Windows.
#   install   - adds the repository folder to the current user's PATH
#   uninstall - removes it again
# No administrator rights are needed: only HKCU\Environment is changed.
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('install', 'uninstall')]
    [string]$Action
)

$ErrorActionPreference = 'Stop'

$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\', '/')
$trim = [char[]]@('\', '/', ' ')

function Get-UserPathEntries {
    param($Key)
    if ($Key.GetValueNames() -notcontains 'Path') { return @() }
    # Read the raw value so entries such as %USERPROFILE%\bin stay unexpanded.
    $raw = [string]$Key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
    return @($raw.Split(';') | Where-Object { $_.Trim() -ne '' })
}

function Test-SamePath {
    param([string]$A, [string]$B)
    $a1 = [Environment]::ExpandEnvironmentVariables($A).Trim().TrimEnd($trim)
    return $a1 -ieq $B.TrimEnd($trim)
}

function Set-UserPath {
    param($Key, [string[]]$Entries)
    $kind = [Microsoft.Win32.RegistryValueKind]::ExpandString
    if ($Key.GetValueNames() -contains 'Path') { $kind = $Key.GetValueKind('Path') }
    $Key.SetValue('Path', ($Entries -join ';'), $kind)
}

Write-Host "SoC CLI - $Action"
Write-Host "Folder: $repo"
Write-Host ''

if ($Action -eq 'install') {
    if (-not (Test-Path -LiteralPath (Join-Path $repo 'soc')) -or -not (Test-Path -LiteralPath (Join-Path $repo 'soc.cmd'))) {
        Write-Host "[error] 'soc' or 'soc.cmd' is missing in $repo." -ForegroundColor Red
        Write-Host 'Run this installer from inside the downloaded SoC CLI folder.'
        exit 1
    }

    $bash = & (Join-Path $PSScriptRoot 'find-bash.ps1')
    if (-not $bash) {
        Write-Host '[error] Git Bash was not found.' -ForegroundColor Red
        Write-Host 'Install Git for Windows (https://gitforwindows.org/) and run this installer again.'
        exit 1
    }
    Write-Host "[ok] Git Bash: $bash"

    foreach ($tool in 'gh', 'jq') {
        if (Get-Command $tool -ErrorAction SilentlyContinue) {
            Write-Host "[ok] $tool found"
        } else {
            Write-Host "[warning] '$tool' was not found. SoC CLI needs it - see README.md." -ForegroundColor Yellow
        }
    }
}

$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
try {
    $entries = Get-UserPathEntries $key
    $others = @($entries | Where-Object { -not (Test-SamePath $_ $repo) })
    $present = $others.Count -ne $entries.Count

    if ($Action -eq 'install') {
        if ($present) {
            Write-Host '[ok] Folder is already in your PATH.'
        } else {
            Set-UserPath $key (@($others) + $repo)
            Write-Host '[ok] Folder added to your PATH.'
        }
    } else {
        if ($present) {
            Set-UserPath $key $others
            Write-Host '[ok] Folder removed from your PATH.'
        } else {
            Write-Host '[ok] Folder was not in your PATH - nothing to remove.'
        }
    }
    # Left behind by an earlier version of this installer.
    if ($key.GetValueNames() -contains 'SOC_CLI_HOME') { $key.DeleteValue('SOC_CLI_HOME') }
} finally {
    $key.Dispose()
}

# Tell Windows the environment changed. Explorer then re-reads PATH, so every
# terminal opened afterwards (from the Start menu, Win+R, ...) sees the change.
# Without this, Explorer can keep the old PATH until you sign out.
Add-Type -Namespace SocCli -Name Native -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
$ignored = [UIntPtr]::Zero
# HWND_BROADCAST = 0xffff, WM_SETTINGCHANGE = 0x1A, SMTO_ABORTIFHUNG = 0x2
$delivered = [SocCli.Native]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$ignored)
if ($delivered -eq [IntPtr]::Zero) {
    Write-Host '[warning] Windows was not notified of the change; sign out and back in if soc is not found or still found.' -ForegroundColor Yellow
}

Write-Host ''
if ($Action -eq 'install') {
    Write-Host 'Done. Open a NEW terminal (cmd, PowerShell or Git Bash) and type:  soc init' -ForegroundColor Green
    Write-Host 'Terminals inside VS Code need VS Code to be closed and reopened first.'
    Write-Host 'Do not move this folder; if you do, run install.bat again from the new place.'
} else {
    Write-Host 'Done. The soc command is gone in newly opened terminals.' -ForegroundColor Green
    Write-Host 'You can now delete this folder.'
}
exit 0
