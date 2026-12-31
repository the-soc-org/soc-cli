# Finds Git Bash (bash.exe from Git for Windows) and prints its full path.
# Exit code 0 = found, 1 = not found.
#   -List      print every candidate that was checked and where it came from (for debugging)
#   -GitRoot   only check this Git for Windows folder (used by the installer's folder picker)
#
# Prefers <Git>\bin\bash.exe: that launcher sets up the Git Bash environment (PATH with
# dirname, sed, awk, ...). <Git>\usr\bin\bash.exe is only a fallback.
# Never returns C:\Windows\System32\bash.exe, which is WSL, not Git Bash.
param(
    [switch]$List,
    [string]$GitRoot
)
$ErrorActionPreference = 'SilentlyContinue'

$roots = New-Object System.Collections.Generic.List[object]
function Add-Root([string]$Path, [string]$Source) {
    if (-not $Path) { return }
    $Path = $Path.Trim().Trim('"').TrimEnd('\', '/')
    # Only absolute paths: an unset variable must not turn into a folder relative to here.
    if ($Path -notmatch '^[A-Za-z]:\\|^\\\\') { return }
    $roots.Add([pscustomobject]@{ Path = $Path; Source = $Source })
}

if ($GitRoot) {
    Add-Root $GitRoot 'chosen folder'
} else {
    # 1) Explicit choice: SOC_BASH points at bash.exe (or at the Git folder)
    if ($env:SOC_BASH) {
        if ($env:SOC_BASH -match '\.exe$') { Add-Root (Split-Path (Split-Path $env:SOC_BASH)) 'SOC_BASH' }
        else { Add-Root $env:SOC_BASH 'SOC_BASH' }
    }

    # 2) git.exe in PATH: ask git itself, then walk up from git.exe
    foreach ($git in @(Get-Command git.exe -All)) {
        $exec = & $git.Source --exec-path 2>$null # e.g. C:/Program Files/Git/mingw64/libexec/git-core
        if ($exec) { Add-Root (Split-Path (Split-Path (Split-Path $exec))) 'git --exec-path' }
        $dir = Split-Path $git.Source
        Add-Root (Split-Path $dir) 'git.exe in PATH'             # <Git>\cmd or <Git>\bin
        Add-Root (Split-Path (Split-Path $dir)) 'git.exe in PATH' # <Git>\mingw64\bin
    }

    # 3) Registry entries written by the Git for Windows installer
    foreach ($hive in 'HKLM:\SOFTWARE', 'HKLM:\SOFTWARE\WOW6432Node', 'HKCU:\SOFTWARE') {
        Add-Root (Get-ItemProperty "$hive\GitForWindows").InstallPath 'registry GitForWindows'
        Add-Root (Get-ItemProperty "$hive\Microsoft\Windows\CurrentVersion\Uninstall\Git_is1").InstallLocation 'registry uninstall entry'
    }

    # 4) What opens .sh files (Git for Windows registers git-bash.exe for them)
    $assoc = (Get-ItemProperty 'Registry::HKEY_CLASSES_ROOT\sh_auto_file\shell\open\command').'(default)'
    if ($assoc -match '^\s*"?([^"]+?\\)git-bash\.exe') { Add-Root $Matches[1] '.sh file association' }

    # 5) Usual folders, including package managers and portable copies, on every local drive
    Add-Root "$env:ProgramFiles\Git" 'common folder'
    Add-Root "$env:ProgramW6432\Git" 'common folder'
    Add-Root "${env:ProgramFiles(x86)}\Git" 'common folder'
    Add-Root "$env:LocalAppData\Programs\Git" 'common folder'
    Add-Root "$env:USERPROFILE\scoop\apps\git\current" 'Scoop'
    Add-Root "$env:SCOOP\apps\git\current" 'Scoop'
    Add-Root "$env:SCOOP_GLOBAL\apps\git\current" 'Scoop'
    Add-Root "$env:ProgramData\scoop\apps\git\current" 'Scoop'
    foreach ($drive in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
        foreach ($sub in 'Git', 'Git\Git', 'Program Files\Git', 'PortableGit', 'Tools\Git', 'Programs\Git') {
            Add-Root (Join-Path $drive.RootDirectory.FullName $sub) 'folder on drive'
        }
    }
}

# Check every root: launcher first, then the raw shell.
$checked = @{}
foreach ($r in $roots) {
    foreach ($rel in 'bin\bash.exe', 'usr\bin\bash.exe') {
        try { $full = [IO.Path]::GetFullPath((Join-Path $r.Path $rel)) } catch { continue }
        if (-not $List -and $checked.ContainsKey($full)) { continue }
        $exists = Test-Path -LiteralPath $full -PathType Leaf
        $checked[$full] = $true
        if ($List) { '{0,-5} {1,-26} {2}' -f $(if ($exists) { 'FOUND' } else { '-' }), $r.Source, $full }
        elseif ($exists) { $full; exit 0 }
    }
}

# 6) Last resort: a bash.exe someone put in PATH, as long as it is not WSL's.
if (-not $GitRoot) {
    foreach ($b in @(Get-Command bash.exe -All)) {
        $p = $b.Source
        if ($p -match '\\(System32|SysWOW64|Sysnative|WindowsApps)\\') { continue }
        if ($List) { 'FOUND {0,-26} {1}' -f 'bash.exe in PATH', $p }
        else { $p; exit 0 }
    }
}

if ($List) { exit 0 }
exit 1
