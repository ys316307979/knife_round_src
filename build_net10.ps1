$base = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$rsp = "$base\build_net10.rsp"
$ref10 = "C:\Program Files\dotnet\packs\Microsoft.NETCore.App.Ref\10.0.10\ref\net10.0"
$cssApi = "D:\steam\steamapps\common\Counter-Strike Global Offensive\game\csgo\addons\counterstrikesharp\api\CounterStrikeSharp.API.dll"

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("/nologo"); $lines.Add("/target:library"); $lines.Add("/langversion:latest"); $lines.Add("/o+"); $lines.Add("/out:`"$outDir\knife_round.dll`"")

# net10 refs 用 SNChatterBot 那份列表（顺序不重要，有就行）
$net10refs = Get-ChildItem $ref10 -Filter "*.dll" -ErrorAction SilentlyContinue
foreach ($f in $net10refs) { $lines.Add("/r:`"$($f.FullName)`"") }

$lines.Add("/r:`"$cssApi`"")
$lines.Add("`"$base\src\KnifeRoundPlugin.cs`"")

Set-Content -Path $rsp -Value $lines.ToArray() -Encoding UTF8
Write-Host "RSP lines=$($lines.Count)"

# 编译
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$rsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host ""
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path "$outDir\knife_round.dll") {
    $fi = Get-Item "$outDir\knife_round.dll"
    Write-Host "Produced: $($fi.Length) bytes  $($fi.FullName)"
}
