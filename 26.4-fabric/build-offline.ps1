param(
    [string]$McHome = (Join-Path $env:APPDATA '.minecraft'),
    [string]$McVersion = '26.4',
    [switch]$NoCopy
)

# 26.4 Fabric 离线构建：本机没有 26.4 的 fabric-api / loom 产物（maven.fabricmc.net 不通），
# 编译期先用已缓存的 fabric-api 0.166.2+26.3 当替身，只为验证源码能不能过 javac。
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$projectRoot = Split-Path -Parent $here

$javac = 'C:\Program Files\Java\jdk-25.0.5.0.2\bin\javac.exe'
$jarTool = Join-Path (Split-Path -Parent $javac) 'jar.exe'
if (-not (Test-Path -LiteralPath $javac)) { throw "找不到 javac：$javac" }

$verJar = Join-Path $McHome "versions\$McVersion\$McVersion.jar"
$verJson = Join-Path $McHome "versions\$McVersion\$McVersion.json"
if (-not (Test-Path -LiteralPath $verJar)) { throw "找不到 $verJar" }

$cp = New-Object System.Collections.Generic.List[string]
$cp.Add($verJar)

$json = Get-Content -LiteralPath $verJson -Raw | ConvertFrom-Json
foreach ($lib in $json.libraries) {
    if ($lib.downloads -and $lib.downloads.artifact -and $lib.downloads.artifact.path) {
        $p = Join-Path $McHome ('libraries\' + ($lib.downloads.artifact.path -replace '/', '\'))
        if (Test-Path -LiteralPath $p) { $cp.Add($p) }
    }
}

$mods = 'C:\Users\Administrator\.gradle\caches\modules-2\files-2.1'
$loader = Get-ChildItem (Join-Path $mods 'net.fabricmc\fabric-loader\0.20.1') -Recurse -Filter *.jar -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $loader) { throw '找不到 fabric-loader 0.20.1' }
$cp.Add($loader.FullName)

$api = Get-ChildItem (Join-Path $mods 'net.fabricmc.fabric-api\fabric-api\0.166.2+26.3') -Recurse -Filter *.jar -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $api) { throw '找不到 fabric-api 缓存' }
$nested = Join-Path $here 'build\fabric-api-nested'
if (Test-Path -LiteralPath $nested) { Remove-Item -LiteralPath $nested -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $nested | Out-Null
& $jarTool --extract --file $api.FullName -C $nested 'META-INF/jars'
foreach ($inner in (Get-ChildItem -LiteralPath (Join-Path $nested 'META-INF\jars') -Filter *.jar -ErrorAction SilentlyContinue)) {
    $cp.Add($inner.FullName)
}
if (-not (Get-ChildItem -LiteralPath (Join-Path $nested 'META-INF\jars') -Filter *.jar -ErrorAction SilentlyContinue)) { $cp.Add($api.FullName) }

$sponge = Get-ChildItem (Join-Path $mods 'net.fabricmc\sponge-mixin') -Recurse -Filter 'sponge-mixin-0.17.5*.jar' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($sponge) { $cp.Add($sponge.FullName) }

foreach ($asmName in @('asm', 'asm-tree', 'asm-analysis', 'asm-util', 'asm-commons')) {
    $asm = Get-ChildItem (Join-Path $mods "org.ow2.asm\$asmName") -Recurse -Filter '*.jar' -ErrorAction SilentlyContinue |
           Where-Object { $_.Name -notmatch 'sources|javadoc' } | Sort-Object Name -Descending | Select-Object -First 1
    if ($asm) { $cp.Add($asm.FullName) }
}

# 本地依赖（JLayer/JCodec）
$libDir = Join-Path $here 'libs'
$libJars = @()
if (Test-Path -LiteralPath $libDir) {
    $libJars = Get-ChildItem -LiteralPath $libDir -Filter *.jar | ForEach-Object { $_.FullName }
    foreach ($lj in $libJars) { $cp.Add($lj) }
}

Write-Host "[build] classpath 条目 = $($cp.Count)"

$classes = Join-Path $here 'build\classes'
if (Test-Path -LiteralPath $classes) { Remove-Item -LiteralPath $classes -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $classes | Out-Null

$srcDirs = @((Join-Path $here 'src\main\java'), (Join-Path $here '..\fabric-shared\src\main\java')) | Where-Object { Test-Path -LiteralPath $_ }
$sources = $srcDirs | ForEach-Object { Get-ChildItem -LiteralPath $_ -Recurse -Filter *.java } | ForEach-Object { $_.FullName }
Write-Host "[build] 源文件 $($sources.Count) 个"

function ToSlash([string]$p) { return $p -replace '\\', '/' }

$argFile = Join-Path $env:TEMP 'xl-264-fabric-javac.args'
$lines = @(
    '-encoding', 'UTF-8',
    '-proc:none',
    '-nowarn',
    '-d', ('"' + (ToSlash $classes) + '"'),
    '-cp', ('"' + (ToSlash ($cp -join ';')) + '"')
)
$lines += $sources | ForEach-Object { '"' + (ToSlash $_) + '"' }
$utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($argFile, ($lines -join "`r`n"), $utf8NoBom)

$log = Join-Path $here 'build\javac.log'
New-Item -ItemType Directory -Force -Path (Join-Path $here 'build') | Out-Null
$p = Start-Process -FilePath $javac -ArgumentList "@$argFile" -Wait -NoNewWindow -PassThru `
     -RedirectStandardOutput $log -RedirectStandardError (Join-Path $here 'build\javac.err.log')
if ($p.ExitCode -ne 0) {
    throw "javac 失败（退出码 $($p.ExitCode)）"
}

Copy-Item -Path (Join-Path $here 'src\main\resources\*') -Destination $classes -Recurse -Force
$sharedRes = Join-Path $here '..\fabric-shared\src\main\resources'
if (Test-Path -LiteralPath $sharedRes) { Copy-Item -Path (Join-Path $sharedRes '*') -Destination $classes -Recurse -Force }

foreach ($lj in $libJars) {
    $package = if ([System.IO.Path]::GetFileName($lj).StartsWith('jlayer-')) { 'javazoom' }
               elseif ([System.IO.Path]::GetFileName($lj).StartsWith('jcodec')) { 'org' }
               else { $null }
    if ($package) {
        & $jarTool --extract --file $lj -C $classes $package
        if ($LASTEXITCODE -ne 0) { throw "无法把本地依赖摊进产物：$lj" }
    }
}

$outJar = Join-Path $here 'build\xiaolizi-practical-mod-1.4.1-mc26.4-fabric.jar'
if (Test-Path -LiteralPath $outJar) { Remove-Item -LiteralPath $outJar -Force }
& $jarTool --create --file $outJar -C $classes .
if ($LASTEXITCODE -ne 0) { throw "jar 打包失败" }
Write-Host "[build] 产物：$outJar"

if (-not $NoCopy) {
    $modsDir = Join-Path $projectRoot 'mods'
    if (-not (Test-Path -LiteralPath $modsDir)) { New-Item -ItemType Directory -Force -Path $modsDir | Out-Null }
    Copy-Item -LiteralPath $outJar -Destination (Join-Path $modsDir ([System.IO.Path]::GetFileName($outJar))) -Force
    Write-Host "[build] 已复制到 mods/"
}
