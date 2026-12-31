# Prints the full path of Git Bash (bash.exe from Git for Windows), or nothing.
# Deliberately ignores C:\Windows\System32\bash.exe, which is WSL, not Git Bash.
$ErrorActionPreference = 'SilentlyContinue'

$candidates = New-Object System.Collections.Generic.List[string]

# 1) Next to git.exe found in PATH (Git\cmd\git.exe or Git\mingw64\bin\git.exe)
foreach ($git in @(Get-Command git.exe -All -ErrorAction SilentlyContinue)) {
    $dir = Split-Path $git.Source -Parent
    $candidates.Add((Join-Path $dir '..\bin\bash.exe'))
    $candidates.Add((Join-Path $dir '..\..\bin\bash.exe'))
}

# 2) Git for Windows install path from the registry
foreach ($key in 'HKLM:\SOFTWARE\GitForWindows', 'HKLM:\SOFTWARE\WOW6432Node\GitForWindows', 'HKCU:\SOFTWARE\GitForWindows') {
    $item = Get-ItemProperty -Path $key -Name InstallPath -ErrorAction SilentlyContinue
    if ($item -and $item.InstallPath) { $candidates.Add((Join-Path $item.InstallPath 'bin\bash.exe')) }
}

# 3) Common install locations
foreach ($root in $env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path "$env:LocalAppData" 'Programs')) {
    if ($root) { $candidates.Add((Join-Path $root 'Git\bin\bash.exe')) }
}

foreach ($c in $candidates) {
    if (Test-Path -LiteralPath $c -PathType Leaf) {
        [IO.Path]::GetFullPath($c)
        exit 0
    }
}
exit 1
