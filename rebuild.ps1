$sncRsp = "f:\MC\JAVAVS\_tmp_SNChatterBot_src\build_net10.rsp"
$base = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$newRsp = "$base\build_net10.rsp"
$src = "f:\MC\JAVAVS\knife_round_src\src\KnifeRoundPlugin.cs"
$out = "$outDir\knife_round.dll"

# 读取 SNChatterBot 正确的 rsp，只替换 /out 和最后一行 .cs
$lines = Get-Content $sncRsp
for ($i=0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -like "/out:*") {
        $lines[$i] = "/out:`"$out`""
    }
    if ($lines[$i] -like "*SNChatterBotPlugin.cs") {
        $lines[$i] = "`"$src`""
    }
}
Set-Content -Path $newRsp -Value $lines -Encoding UTF8
Write-Host "RSP written: $(@($lines).Count) lines -> $newRsp"
# 编译
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$newRsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path $out) {
    $fi = Get-Item $out
    Write-Host "Produced DLL: $($fi.Length) bytes"
    # 顺便生成 deps.json（和原插件结构匹配）
    $deps = @"
{
  "runtimeTarget": { "name": ".NETCoreApp,Version=v10.0", "signature": "" },
  "compilationOptions": {},
  "targets": {
    ".NETCoreApp,Version=v10.0": {
      "knife_round/1.0.0": {
        "dependencies": {
          "Microsoft.Extensions.Localization": "8.0.1",
          "CounterStrikeSharp.API": "1.0.371.0"
        },
        "runtime": { "knife_round.dll": {} }
      }
    }
  },
  "libraries": {
    "knife_round/1.0.0": { "type": "project", "serviceable": false, "sha512": "" },
    "CounterStrikeSharp.API/1.0.371.0": { "type": "reference", "serviceable": false, "sha512": "" }
  }
}
"@
    Set-Content -Path "$outDir\knife_round.deps.json" -Value $deps -Encoding UTF8
    Write-Host "Generated deps.json also at $outDir"
}
