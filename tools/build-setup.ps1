param(
    [Parameter(Mandatory=$true)][string]$AppExe,
    [Parameter(Mandatory=$true)][string]$CrtDir,
    [Parameter(Mandatory=$true)][string]$MakeNsis,
    [string]$Output = 'build\CaesarMusic-Setup-x64.exe',
    [switch]$Smoke
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$exe = (Resolve-Path -LiteralPath $AppExe).Path
$crt = (Resolve-Path -LiteralPath $CrtDir).Path
$compiler = (Resolve-Path -LiteralPath $MakeNsis).Path
$out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
$version = [regex]::Match((Get-Content -LiteralPath (Join-Path $project 'CMakeLists.txt') -Raw), 'project\(CaesarMusic VERSION ([\d.]+)').Groups[1].Value
if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid CaesarMusic version.' }
foreach ($name in 'msvcp140.dll','msvcp140_atomic_wait.dll','vcruntime140.dll','vcruntime140_1.dll','vcruntime140_threads.dll') {
    $dll = Join-Path $crt $name
    $sig = Get-AuthenticodeSignature -LiteralPath $dll
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch '(?:^|, )O=Microsoft Corporation(?:,|$)') {
        throw "Invalid Microsoft signature: $dll"
    }
    $bytes = [IO.File]::ReadAllBytes($dll)
    $machine = [BitConverter]::ToUInt16($bytes, [BitConverter]::ToInt32($bytes, 0x3c)+4)
    if ($machine -ne 0x8664) { throw "Not an x64 DLL: $dll" }
}
$argsList = @('/V3','/INPUTCHARSET','UTF8',"/DAPP_EXE=$exe","/DCRT_DIR=$crt",
    "/DSETUP_EXE=$out","/DVERSION=$version","/DAPP_ICON=$project\assets\CaesarMusic.ico")
if ($Smoke) { $argsList += '/DPRODUCT=CaesarMusic Setup Smoke' }
$argsList += Join-Path $PSScriptRoot 'CaesarMusic.nsi'
& $compiler @argsList
if ($LASTEXITCODE -ne 0) { throw "NSIS failed: $LASTEXITCODE" }
Get-Item -LiteralPath $out

