$cssApi = "D:\steam\steamapps\common\Counter-Strike Global Offensive\game\csgo\addons\counterstrikesharp\api\CounterStrikeSharp.API.dll"
$asm = [System.Reflection.Assembly]::LoadFile($cssApi)
Write-Host "=== Event types in CSS API ==="
$asm.GetTypes() | Where-Object { $_.Name -like "Event*" } | ForEach-Object { Write-Host "  $($_.FullName)" }
Write-Host ""
Write-Host "=== HookMode ==="
$asm.GetTypes() | Where-Object { $_.Name -like "*Hook*" } | Select-Object -First 30 | ForEach-Object { Write-Host "  $($_.FullName)" }
Write-Host ""
Write-Host "=== BasePlugin constructors sample (not all) ==="
$basePlugin = $asm.GetType("CounterStrikeSharp.API.Core.BasePlugin")
if ($basePlugin) {
    foreach ($c in $basePlugin.GetConstructors()) {
        $ps = $c.GetParameters() | ForEach-Object { "$($_.ParameterType.Name) $($_.Name)" }
        Write-Host "  ctor($($ps -join ', '))"
    }
    Write-Host "  Methods (Hook/Listener/Command related):"
    $basePlugin.GetMethods([System.Reflection.BindingFlags]::Public -bor [System.Reflection.BindingFlags]::Instance -bor [System.Reflection.BindingFlags]::DeclaredOnly) | Where-Object { $_.Name -match "Hook|Listener|AddCommand|Register" } | ForEach-Object {
        $ps = $_.GetParameters() | ForEach-Object { "$($_.ParameterType.Name) $($_.Name)" }
        Write-Host "    $($_.Name)($($ps -join ', '))"
    }
}
Write-Host ""
Write-Host "=== CsTeam, CsItem, TimerFlags, HookResult samples ==="
foreach ($n in @("CsTeam","CsItem","TimerFlags","HookResult","CommandUsage")) {
    $t = $asm.GetType("CounterStrikeSharp.API.Modules.Entities.Constants.$n") -as [Type]
    if (-not $t) { $t = $asm.GetType("CounterStrikeSharp.API.Core.$n") -as [Type] }
    if (-not $t) { $t = $asm.GetType("CounterStrikeSharp.API.Modules.Commands.$n") -as [Type] }
    if (-not $t) { $t = $asm.GetTypes() | Where-Object { $_.Name -eq $n } | Select-Object -First 1 }
    if ($t -and $t.IsEnum) {
        Write-Host "  ENUM $($t.FullName): $([string]::Join(', ', [Enum]::GetNames($t)))"
    } elseif ($t) {
        Write-Host "  TYPE $($t.FullName)"
    } else {
        Write-Host "  NOT FOUND: $n"
    }
}
