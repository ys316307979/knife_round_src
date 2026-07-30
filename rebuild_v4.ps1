$sncRsp = "f:\MC\JAVAVS\_tmp_SNChatterBot_src\build_net10.rsp"
$base   = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$cleanRsp = "$base\build_clean.rsp"
$src    = "$base\src\KnifeRoundPlugin.cs"
$outDll = "$outDir\knife_round.dll"

# === 构造干净的 rsp：复制 SNChatterBot 的，但排除 SNChatterBotPlugin.cs + 替换 /out ===
$raw = Get-Content $sncRsp
$clean = New-Object System.Collections.Generic.List[string]
foreach ($line in $raw) {
    if ($line -match "SNChatterBotPlugin\.cs") { continue }   # 剔除原源文件
    if ($line -match "/out:") {
        $clean.Add(('"/out:' + $outDll + '"'))
    } else {
        $clean.Add($line)
    }
}
# 加我们的源文件到最后
$clean.Add(('"' + $src + '"'))
Set-Content -Path $cleanRsp -Value $clean.ToArray() -Encoding UTF8
Write-Host "Clean rsp -> lines=$($clean.Count)"
Write-Host "  Last line: $($clean[$clean.Count - 1])"

# === 编译 ===
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$cleanRsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host ""
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path $outDll) {
    $fi = Get-Item $outDll
    Write-Host "OK -> $outDll   size=$($fi.Length) bytes"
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
    # 字节检查
    $bytes = [System.IO.File]::ReadAllBytes($outDll)
    $p1 = [System.Text.Encoding]::UTF8.GetBytes("KnifeRoundPlugin")
    $p2 = [System.Text.Encoding]::UTF8.GetBytes("SNChatterBot")
    function Find-BytePattern($data, $pat) {
        for ($i=0; $i -lt $data.Length - $pat.Length; $i++) {
            $ok=$true
            for ($j=0; $j -lt $pat.Length; $j++) { if ($data[$i+$j] -ne $pat[$j]) { $ok=$false; break } }
            if ($ok) { return $i }
        }
        return -1
    }
    $f1 = Find-BytePattern $bytes $p1
    $f2 = Find-BytePattern $bytes $p2
    Write-Host "  KnifeRoundPlugin marker: $f1"
    Write-Host "  SNChatterBot   marker: $f2"
} else {
    Write-Host "BUILD FAILED. Last 25 lines of log:"
    Get-Content "$base\csc_net10.log" -Tail 25
}
