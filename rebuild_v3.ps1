$sncRsp = "f:\MC\JAVAVS\_tmp_SNChatterBot_src\build_net10.rsp"
$base   = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$newRsp = "$base\build_net10.rsp"
$src    = "$base\src\KnifeRoundPlugin.cs"
$outDll = "$outDir\knife_round.dll"
$lines  = [System.Collections.Generic.List[string]](Get-Content $sncRsp)

# 第 5 行 (index 4) = /out  -- 使用英文双引号，双引号在 rsp 里用 "" 转义
$lines[4] = '"/out:' + $outDll + '"'

# 最后一行 = source  -- 英文双引号
$last = $lines.Count - 1
$lines[$last] = '"' + $src + '"'

Set-Content -Path $newRsp -Value $lines -Encoding UTF8
Write-Host "Written rsp (lines=$($lines.Count))"
Write-Host "  out = $($lines[4])"
Write-Host "  src = $($lines[$last])"

# 编译
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$newRsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host ""
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path $outDll) {
    $fi = Get-Item $outDll
    Write-Host "SUCCESS -> $outDll   size=$($fi.Length) bytes"
    $deps = @'
{
  "runtimeTarget": { "name": ".NETCoreApp,Version=v10.0", "signature": "" },
  "compilationOptions": {},
  "targets": {
    ".NETCoreApp,Version=v10.0": {
      "knife_round/1.0.0": {
        "dependencies": { "CounterStrikeSharp.API": "1.0.371.0" },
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
    $bytes = [System.IO.File]::ReadAllBytes($outDll)
    $p1 = [System.Text.Encoding]::UTF8.GetBytes("KnifeRoundPlugin")
    $found = $false
    for ($i=0; $i -lt $bytes.Length - $p1.Length; $i++) {
        $ok=$true
        for ($j=0; $j -lt $p1.Length; $j++) { if ($bytes[$i+$j] -ne $p1[$j]) { $ok=$false; break } }
        if ($ok) { Write-Host "  binary check: KnifeRoundPlugin offset=$i"; $found=$true; break }
    }
    if (-not $found) { Write-Host "  WARNING: KnifeRoundPlugin not found in binary! Check if rsp included correct source." }
} else {
    Write-Host "BUILD FAILED -> $outDll not produced"
    Write-Host "--- last 30 lines of $base\csc_net10.log ---"
    if (Test-Path "$base\csc_net10.log") { Get-Content "$base\csc_net10.log" -Tail 30 }
}
