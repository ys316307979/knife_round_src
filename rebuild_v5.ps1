$sncRsp = "f:\MC\JAVAVS\_tmp_SNChatterBot_src\build_net10.rsp"
$base   = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net10.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$cleanRsp = "$base\build_clean.rsp"
$src    = "$base\src\KnifeRoundPlugin.cs"
$outDll = "$outDir\knife_round.dll"

Write-Host "Source: $src  (exists: $(Test-Path $src))"
Write-Host "Out:    $outDll"

$rawLines = Get-Content $sncRsp
$newLines = New-Object System.Collections.ArrayList

foreach ($line in $rawLines) {
    if ($line -like "*SNChatterBotPlugin.cs*") {
        # 替换为 KnifeRoundPlugin.cs
        [void]$newLines.Add( (('"' + $src + '"')) )
    } elseif ($line -like "*out:*SNChatterBot*") {
        [void]$newLines.Add( ('"/out:' + $outDll + '"') )
    } else {
        [void]$newLines.Add($line)
    }
}
Write-Host "newLines count=$($newLines.Count)"
Write-Host "  new /out line: $(($newLines | Where-Object { $_ -like '*out:*' } ))"
Write-Host "  new src  line: $(($newLines | Where-Object { $_ -like '*KnifeRound*' } ))"

[System.IO.File]::WriteAllLines($cleanRsp, [string[]]$newLines.ToArray([string]))

$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$cleanRsp" 2>&1 | Tee-Object -FilePath "$base\csc_net10.log"
Write-Host ""
Write-Host "Exit=$LASTEXITCODE"
if (Test-Path $outDll) {
    $fi = Get-Item $outDll
    Write-Host "Output: $outDll   size=$($fi.Length) bytes"
    # deps.json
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
    # markers
    $bytes = [System.IO.File]::ReadAllBytes($outDll)
    function Find-BytePattern($data, $pat) {
        for ($i=0; $i -lt $data.Length - $pat.Length; $i++) {
            $ok=$true
            for ($j=0; $j -lt $pat.Length; $j++) { if ($data[$i+$j] -ne $pat[$j]) { $ok=$false; break } }
            if ($ok) { return $i }
        }
        return -1
    }
    $p1 = [System.Text.Encoding]::UTF8.GetBytes("KnifeRoundPlugin")
    $p2 = [System.Text.Encoding]::UTF8.GetBytes("SNChatterBot")
    $f1 = Find-BytePattern $bytes $p1
    $f2 = Find-BytePattern $bytes $p2
    Write-Host "  KnifeRoundPlugin marker at=$f1   SNChatterBot marker at=$f2"
} else {
    Write-Host "BUILD FAILED. Last 25 lines log:"
    Get-Content "$base\csc_net10.log" -Tail 25
}
