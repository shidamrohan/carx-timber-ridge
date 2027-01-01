param([string]$Godot = "godot")
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
function Invoke-GameBuild {
    & $Godot --headless --path $stage @args
    if ($LASTEXITCODE -ne 0) { throw "Godot failed with exit code $LASTEXITCODE" }
}
# An isolated import keeps generated IDs and compressor choices out of the source tree.
$stage = Join-Path $PSScriptRoot (".godot/export-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stage | Out-Null
New-Item -ItemType Directory -Force -Path build | Out-Null
$files = git ls-files --cached --others --exclude-standard
if ($LASTEXITCODE -ne 0) { throw "Build from a Git checkout" }
foreach ($file in $files) {
    if ($file -notmatch '\.(gd|tscn|godot|glb|gdshader|gdshaderinc|png|jpg|wav|hdr|cfg)$' -or
        $file -match '^upgrade/.*png$|^test_|^evo_v/source/' -or
        ($file.EndsWith(".cfg") -and $file -ne "export_presets.cfg")) { continue }
    $dest = Join-Path $stage $file
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    Copy-Item -LiteralPath $file -Destination $dest
}
Invoke-GameBuild --import
Get-ChildItem "$stage/textures/*.import" | ForEach-Object {
    $profile = [IO.File]::ReadAllText($_.FullName).Replace("compress/mode=0","compress/mode=2").Replace("mipmaps/generate=false","mipmaps/generate=true")
    [IO.File]::WriteAllText($_.FullName,$profile)
}
Invoke-GameBuild --script bake_world.gd "--" "--bake"
foreach ($prefix in @("", "upgrade/")) {
    foreach ($part in @("surface","elevation","relief","junctions")) {
        if (!(Test-Path "$stage/$prefix$part.bake")) { throw "Missing $prefix$part.bake" }
    }
}
Invoke-GameBuild --export-release "Windows Desktop" "$PSScriptRoot/build/TimberRidge.exe"
