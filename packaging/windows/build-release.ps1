[CmdletBinding()]
param([string]$InnoCompiler = '')

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if (!$InnoCompiler) {
    $InnoCompiler = (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
    if (!$InnoCompiler) {
        $InnoCompiler = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
    }
}
$InnoCompiler = (Resolve-Path -LiteralPath $InnoCompiler).Path

Push-Location $root
$oldCpu = $env:BLOOD_CPU
try {
    $env:BLOOD_CPU = 'x86-64'
    & blood build -o build/hound.exe
    if ($LASTEXITCODE -ne 0) { throw "Blood release build failed (exit $LASTEXITCODE)." }

    $banner = & .\build\hound.exe --version
    if ($LASTEXITCODE -ne 0 -or $banner -notmatch '^Bloodhound ([0-9]+\.[0-9]+\.[0-9]+)$') {
        throw 'Could not read the version from hound.exe.'
    }
    $version = $Matches[1]
    if ((Get-Content -LiteralPath package.blood -Raw) -notmatch ('(?m)^\s*version:\s*"' + [regex]::Escape($version) + '"')) {
        throw 'The executable version does not match package.blood.'
    }
    if ($env:GITHUB_REF_TYPE -eq 'tag' -and $env:GITHUB_REF_NAME -cne "v$version") {
        throw "Tag $env:GITHUB_REF_NAME does not match v$version."
    }

    if ((& .\build\hound.exe browse --help | Out-String) -notmatch '--palette') {
        throw 'The packaged executable is missing the browser command palette option.'
    }

    & $InnoCompiler "/DReleaseVersion=$version" (Join-Path $PSScriptRoot 'Bloodhound.iss')
    if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed (exit $LASTEXITCODE)." }

    $output = Join-Path $root 'build/release'
    $portable = Join-Path $output "Bloodhound-$version-Windows-x64-Portable.zip"
    Compress-Archive -LiteralPath @('build/hound.exe', 'README.md') -DestinationPath $portable -Force
    $artifacts = @((Join-Path $output "Bloodhound-$version-Windows-x64-Setup.exe"), $portable)
    $hashes = foreach ($artifact in $artifacts) {
        $hash = Get-FileHash -Algorithm SHA256 -LiteralPath $artifact
        '{0}  {1}' -f $hash.Hash.ToLowerInvariant(), [IO.Path]::GetFileName($artifact)
    }
    $hashes | Set-Content -Encoding ascii -LiteralPath (Join-Path $output 'SHA256SUMS.txt')
    Get-ChildItem -LiteralPath $output -File | Select-Object Name, Length
} finally {
    $env:BLOOD_CPU = $oldCpu
    Pop-Location
}
