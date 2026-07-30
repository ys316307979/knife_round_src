$sncRsp = "f:\MC\JAVAVS\_tmp_SNChatterBot_src\build_net10.rsp"
$base   = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$newRsp = "$base\build_net10.rsp"
$src    = "$base\src\KnifeRoundPlugin.cs"
$outDll = "$outDir\knife_round.dll"
$lines  = [System.Collections.Generic.List[string]](Get-Content $sncRsp)

# 第 5 行 (0-index 4) = /out
$lines[4] = "`"$outDll`""          # 手动构造中文引号包裹的字符串
$lines[4] = [char]0x201C + "/out:" + $outDll + [char]0x201D

# 最后一行 = source
$last = $lines.Count - 1
$lines[$last] = [char]0x201C + $src + [char]0x201D

Set-Content -Path $newRsp -Value $lines -Encoding UTF8
Write-Host "Written rsp ($($lines.Count) lines):  out line = $($lines[4])"
Write-Host "src line = $($lines[$last])"

# 编译
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$newRsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host ""
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path $outDll) {
    $fi = Get-Item $outDll
    Write-Host "OK -> $outDll  $($fi.Length) bytes"
    # 生成 deps.json
    $deps = @'
{
  "runtimeTarget": { "name": ".NETCoreApp,Version=v10.0", "signature": "" },
  "compilationOptions": {},
  "targets": {
    ".NETCoreApp,Version=v10.0": {
      "knife_round/1.0.0": {
        "dependencies": {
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
'@
    Set-Content -Path "$outDir\knife_round.deps.json" -Value $deps -Encoding UTF8
    # 字节检查源类型
    $bytes = [System.IO.File]::ReadAllBytes($outDll)
    $p1 = [System.Text.Encoding]::UTF8.GetBytes("KnifeRoundPlugin")
    for ($i=0; $i -lt $bytes.Length - $p1.Length; $i++) {
        $ok=$true
        for ($j=0; $j -lt $p1.Length; $j++) { if ($bytes[$i+$j] -ne $p1[$j]) { $ok=$false; break } }
        if ($ok) { Write-Host "  KNIFE TYPE FOUND AT offset=$i"; break }
    }
} else {
    Write-Host "FAIL: $outDll missing, check log at $base\csc_net10.log"
}
