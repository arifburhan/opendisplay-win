# Build dist\OpenDisplay-Setup-<version>.exe on Windows: the release exes,
# the signed MTT Virtual Display Driver and Android's adb (both downloaded
# from pinned, checksum-verified URLs), docs and licences, wrapped by Inno
# Setup (packaging\installer\OpenDisplay.iss).
#
# Needs: rustup with target x86_64-pc-windows-gnullvm, llvm-mingw on PATH
# (or -LlvmMingw), Python 3, Inno Setup 6 (winget install JRSoftware.InnoSetup).
#
#   powershell -ExecutionPolicy Bypass -File scripts\build-installer.ps1
param(
    [string]$Suffix = "android.2",
    [string]$LlvmMingw = "",
    [string]$Iscc = ""
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$VddUrl = "https://github.com/VirtualDrivers/Virtual-Display-Driver/releases/download/25.7.23/VirtualDisplayDriver-x86.Driver.Only.zip"
$VddSha256 = "e24210692b442b39af763536330ce78b423f19342b7a7792c26de3944e418b3a"
$VddLicense = "https://raw.githubusercontent.com/VirtualDrivers/Virtual-Display-Driver/25.7.23/LICENSE"
$AdbUrl = "https://dl.google.com/android/repository/platform-tools_r37.0.3-win.zip"
$AdbSha256 = "89d108360a3bf2924d3bea837239edaccc22fd6ff5befd3787c4348a9fe4f09d"

function Get-Pinned([string]$Url, [string]$Sha256, [string]$Out) {
    if (-not (Test-Path $Out) -or (Get-FileHash $Out -Algorithm SHA256).Hash -ne $Sha256.ToUpper()) {
        Write-Host "downloading $Url"
        Invoke-WebRequest -Uri $Url -OutFile $Out -UseBasicParsing
    }
    $got = (Get-FileHash $Out -Algorithm SHA256).Hash
    if ($got -ne $Sha256.ToUpper()) { throw "checksum mismatch for ${Url}: $got" }
}

# Toolchain.
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
if ($LlvmMingw) { $env:Path = "$LlvmMingw\bin;$env:Path" }
if (-not (Get-Command x86_64-w64-mingw32-clang -ErrorAction SilentlyContinue)) {
    $found = Get-ChildItem "D:\Tools", "$env:LOCALAPPDATA" -Directory -Filter "llvm-mingw-*" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) { throw "llvm-mingw not found: pass -LlvmMingw <folder>" }
    $env:Path = "$($found.FullName)\bin;$env:Path"
}
if (-not $Iscc) {
    $Iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Iscc) { throw "Inno Setup 6 not found: winget install JRSoftware.InnoSetup" }
}

$cargoVersion = (Select-String -Path Cargo.toml -Pattern '^version = "(.*)"' | Select-Object -First 1).Matches[0].Groups[1].Value
$version = "$cargoVersion-$Suffix"
$suffixNumber = if ($Suffix -match '(\d+)$') { $Matches[1] } else { "0" }
$versionInfo = "$cargoVersion.$suffixNumber"
Write-Host "OpenDisplay for Windows $version"

cargo build --release
if ($LASTEXITCODE -ne 0) { throw "cargo build failed" }

$work = Join-Path $root "target\installer"
$dl = Join-Path $work "dl"
$stage = Join-Path $work "stage"
New-Item -ItemType Directory -Force $dl | Out-Null
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force "$stage\driver", "$stage\adb" | Out-Null

# Virtual display driver (signed by SignPath for VirtualDrivers).
Get-Pinned $VddUrl $VddSha256 "$dl\vdd.zip"
if (Test-Path "$dl\vdd") { Remove-Item "$dl\vdd" -Recurse -Force }
Expand-Archive "$dl\vdd.zip" "$dl\vdd"
foreach ($f in "MttVDD.inf", "MttVDD.dll", "mttvdd.cat") {
    Copy-Item "$dl\vdd\VirtualDisplayDriver\$f" "$stage\driver\"
}
Invoke-WebRequest -Uri $VddLicense -OutFile "$stage\driver\LICENSE.txt" -UseBasicParsing
python -I packaging\make_vdd_settings.py "$stage\driver\vdd_settings.xml"
if ($LASTEXITCODE -ne 0) { throw "make_vdd_settings.py failed" }

# adb: the exe, its two DLLs and Google's notice file.
Get-Pinned $AdbUrl $AdbSha256 "$dl\platform-tools.zip"
if (Test-Path "$dl\pt") { Remove-Item "$dl\pt" -Recurse -Force }
Expand-Archive "$dl\platform-tools.zip" "$dl\pt"
foreach ($f in "adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll", "NOTICE.txt") {
    Copy-Item "$dl\pt\platform-tools\$f" "$stage\adb\"
}

# App, docs, licence (CRLF for Notepad).
$rel = "target\x86_64-pc-windows-gnullvm\release"
Copy-Item "$rel\OpenDisplay.exe", "$rel\opendisplay-win.exe" $stage
foreach ($pair in @(@("packaging\installer\README.txt", "README.txt"), @("LICENSE", "LICENSE.txt"))) {
    $text = [IO.File]::ReadAllText((Join-Path $root $pair[0])) -replace "`r?`n", "`r`n"
    [IO.File]::WriteAllText((Join-Path $stage $pair[1]), $text)
}

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
& $Iscc /Q "/DStage=$stage" "/DAppVersion=$version" "/DVersionInfo=$versionInfo" "/DOutputDir=$dist" packaging\installer\OpenDisplay.iss
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed" }

$setup = Join-Path $dist "OpenDisplay-Setup-$version.exe"
$hash = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLower()
"$hash  OpenDisplay-Setup-$version.exe" | Set-Content -Encoding ascii "$setup.sha256"
Write-Host "built $setup"
Write-Host "sha256 $hash"
