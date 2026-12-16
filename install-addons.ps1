# Builds Subtitle Edit 5 from source with the add-ons you pick, and installs it over your
# Subtitle Edit installation. Settings, models and downloads in %AppData%\Subtitle Edit are not touched.
#
#   install-addons.cmd                    asks which add-ons, then builds + installs the newest SE 5
#   install-addons.cmd -Addons ai         AI review in Batch convert
#   install-addons.cmd -Addons timecodes  Improve time codes: batch mode, Accept all, Show filter, build prompt
#   install-addons.cmd -Addons both       both of the above
#   add -BuildOnly to build into .\publish without installing, -Force to rebuild an installed version,
#   -InstallDir 'folder' if Subtitle Edit is not in C:\Program Files\Subtitle Edit
#
# Needs: Windows, Git, and the .NET 10 SDK. Subtitle Edit must be closed.
param(
    [ValidateSet('ai', 'timecodes', 'both')]
    [string]$Addons,
    [switch]$Force,
    [switch]$BuildOnly,
    [string]$InstallDir = 'C:\Program Files\Subtitle Edit'
)
$ErrorActionPreference = 'Continue'
$root    = $PSScriptRoot
$src     = Join-Path $root 'subtitleedit-source'
$staging = Join-Path $root 'publish'
$backup  = Join-Path $root 'backup'
$stamp   = Join-Path $root 'installed-version.txt'
Start-Transcript -Path (Join-Path $root 'install.log') -Force | Out-Null

function Fail($message) {
    Write-Host ""
    Write-Host "STOPPED: $message" -ForegroundColor Red
    Stop-Transcript | Out-Null
    Read-Host "Press Enter to close"
    exit 1
}

if (-not $Addons) {
    Write-Host ""
    Write-Host "Which add-ons do you want in Subtitle Edit?"
    Write-Host "  1  AI review in Batch convert"
    Write-Host "  2  Improve time codes: batch mode, Accept all, Show filter, Crisp ASR build prompt"
    Write-Host "  3  Both"
    do { $choice = (Read-Host "Enter 1, 2 or 3").Trim() } until ($choice -in '1', '2', '3')
    $Addons = @{ '1' = 'ai'; '2' = 'timecodes'; '3' = 'both' }[$choice]
}
$patchName = @{ 'ai' = 'batch-ai-review.patch'; 'timecodes' = 'improve-time-codes.patch'; 'both' = 'both.patch' }[$Addons]
$label     = @{ 'ai' = 'AI review in Batch convert'; 'timecodes' = 'Improve time codes add-ons'; 'both' = 'AI review + Improve time codes add-ons' }[$Addons]
$patch     = Join-Path $root $patchName
if (-not (Test-Path $patch))                                 { Fail "$patchName is missing - keep all the .patch files next to this script." }
if (-not (Get-Command git -ErrorAction SilentlyContinue))    { Fail "Git is not installed (winget install Git.Git)." }
if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { Fail "The .NET 10 SDK is not installed (winget install Microsoft.DotNet.SDK.10)." }
if (-not $BuildOnly -and -not (Test-Path (Join-Path $InstallDir 'SubtitleEdit.exe'))) {
    Fail "Subtitle Edit was not found in '$InstallDir'. Install it normally first, or pass -InstallDir 'your folder'."
}
if (Get-Process SubtitleEdit -ErrorAction SilentlyContinue)  { Fail "Subtitle Edit is running. Close it (check the taskbar) and run this again." }

# 1. Get the source and find the newest Subtitle Edit 5 release or beta.
if (Test-Path (Join-Path $src '.git')) {
    Write-Host "Checking for a new version..."
    git -C $src fetch --quiet --tags origin main 2>&1 | Out-Host
} else {
    Write-Host "Downloading the Subtitle Edit source (first time only, a few minutes)..."
    git clone --quiet --filter=blob:none https://github.com/SubtitleEdit/subtitleedit $src 2>&1 | Out-Host
}
if ($LASTEXITCODE -ne 0) { Fail "Could not download the source." }
$version = git -C $src describe --tags --abbrev=0 --match 'v5*' origin/main
$commit  = git -C $src rev-list -n 1 $version
$wanted  = "$version $commit $Addons $((Get-FileHash $patch).Hash)"
Write-Host "Newest version: $version"

if (-not $Force -and -not $BuildOnly -and (Test-Path $stamp) -and ((Get-Content $stamp -Raw).Trim() -eq $wanted)) {
    Write-Host "Already installed - nothing to do." -ForegroundColor Green
    Stop-Transcript | Out-Null
    Read-Host "Press Enter to close"
    exit 0
}

# 2. Add the batch AI review function.
git -C $src checkout --quiet --force $commit 2>&1 | Out-Host
git -C $src clean --quiet -fdx 2>&1 | Out-Host
Write-Host "Adding: $label..."
git -C $src apply --3way $patch 2>&1 | Out-Host
if ($LASTEXITCODE -ne 0) { Fail "The patch no longer fits $version. Nothing was installed. See install.log." }
@'
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <packageSources>
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" protocolVersion="3" />
  </packageSources>
</configuration>
'@ | Set-Content (Join-Path $src 'nuget.config') -Encoding UTF8

# 3. Build it the same way the official installer does (framework-dependent, single file).
Write-Host "Building $version - this takes a few minutes..."
if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
Push-Location $src
dotnet publish src\ui\UI.csproj -c Release -r win-x64 --self-contained false `
    -p:PublishSingleFile=true -p:DebugSymbols=false -p:DebugType=none `
    -o $staging 2>&1 | Out-File (Join-Path $root 'build.log')
$buildExit = $LASTEXITCODE
Pop-Location
if ($buildExit -ne 0) { Fail "The build failed. Nothing was installed. See build.log." }
Get-ChildItem $staging -Filter *.pdb -Recurse -File | Remove-Item -Force
Remove-Item (Join-Path $staging 'libse.xml') -Force -ErrorAction SilentlyContinue

if ($BuildOnly) {
    Write-Host "Build OK: $version with $label is in $staging (nothing installed)." -ForegroundColor Green
    Stop-Transcript | Out-Null
    Read-Host "Press Enter to close"
    exit 0
}

# 4. Install (one Windows admin prompt). The current SubtitleEdit.exe is kept in backup\.
Write-Host "Installing - approve the Windows prompt..."
New-Item -ItemType Directory -Force $backup | Out-Null
$copy = @"
Copy-Item '$InstallDir\SubtitleEdit.exe' '$backup\SubtitleEdit-previous.exe' -Force
robocopy '$staging' '$InstallDir' /E /R:2 /W:2 /NJH /NJS /NP | Out-Null
exit [int](`$LASTEXITCODE -ge 8)
"@
try {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($copy))
    $p = Start-Process powershell -Verb RunAs -Wait -PassThru -WindowStyle Hidden `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded
} catch { Fail "The Windows prompt was declined. Nothing was installed." }
if ($p.ExitCode -ne 0) { Fail "Copying into $InstallDir failed. The previous SubtitleEdit.exe is in backup\." }

Set-Content $stamp $wanted
Write-Host "Done: $version with $label is installed." -ForegroundColor Green
Stop-Transcript | Out-Null
Start-Process (Join-Path $InstallDir 'SubtitleEdit.exe')
