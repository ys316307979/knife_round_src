using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Threading;
using CounterStrikeSharp.API;
using CounterStrikeSharp.API.Core;
using CounterStrikeSharp.API.Core.Attributes.Registration;
using CounterStrikeSharp.API.Modules.Commands;
using CounterStrikeSharp.API.Modules.Utils;

namespace KnifeRound
{
    public class KnifeRoundPlugin : BasePlugin
    {
        public override string ModuleName => "Knife Round";
        public override string ModuleVersion => "1.0.0";
        public override string ModuleAuthor => "knife_round";
        public override string ModuleDescription => "拼刀回合 + 胜方投票选阵营";

        // ===== 状态 =====
        private enum Phase { Off, Knife, Voting }
        private Phase _phase = Phase.Off;
        private int _winningTeam = 0;   // 2=T, 3=CT
        private int _losingTeam = 0;
        private readonly Dictionary<ulong, int> _votes = new Dictionary<ulong, int>();
        private int _ctVotes, _tVotes;
        private int _votesNeeded = 1;
        private int _voteTicksLeft;
        private ulong _lastVotePanelTick;
        private bool _knifeRoundUsedThisHalf;
        private int _lastHalfTotalRounds;
        private string _logPath = "";
        private string _errLogPath = "";

        // 多语言表
        private Dictionary<string, string> _lang = new Dictionary<string, string>();
        private static readonly Dictionary<char, char> ColorMap = new Dictionary<char, char>
        {
            {'1', ChatColors.Red},        {'2', ChatColors.Blue /* Cyan placeholder */},
            {'3', ChatColors.Blue},       {'4', ChatColors.Blue /* DarkBlue */},
            {'5', ChatColors.LightBlue},  {'6', ChatColors.Purple},
            {'7', ChatColors.Yellow},     {'8', ChatColors.Lime},
            {'9', ChatColors.Magenta},    {'A', ChatColors.Red /* Pink placeholder */},
            {'B', ChatColors.Grey},       {'C', ChatColors.LightRed /* Green placeholder */},
            {'D', ChatColors.Gold /* Orange placeholder */}
        };

        // ===== 构造/加载/卸载 =====
        public KnifeRoundPlugin()
        {
            _logPath = Path.Combine(ModuleDirectory, "logs.txt");
            _errLogPath = Path.Combine(ModuleDirectory, "errors.log");
            LoadLanguage();
            Log("构造完成，ModuleDirectory=" + ModuleDirectory);
        }

        public override void Load(bool hotReload)
        {
            try
            {
                RegisterListener<Listeners.OnMapStart>(OnMapStart);
                RegisterListener<Listeners.OnTick>(OnTick);
                AddCommand("css_knife", "手动开始拼刀回合", OnKnifeCommand);
                AddCommand("css_kr",    "手动开始拼刀回合", OnKnifeCommand);

                // 购买拦截 + 聊天投票拦截
                AddCommandListener("buy",       OnBuyCmd);
                AddCommandListener("buyammo1",  OnBuyCmd);
                AddCommandListener("buyammo2",  OnBuyCmd);
                AddCommandListener("say",       OnSayListener);
                AddCommandListener("say_team",  OnSayListener);

                Log("[Load] 模块注册成功：事件 + 命令监听器已挂载");
            }
            catch (Exception ex) { LogError("Load", ex); }
        }

        public override void Unload(bool hotReload)
        {
            try { Log($"[Unload] hotReload={hotReload}"); } catch (Exception ex) { LogError("Unload", ex); }
            base.Unload(hotReload);
        }

        // ===== 语言文件加载 =====
        private void LoadLanguage()
        {
            try
            {
                string langDir = Path.Combine(ModuleDirectory, "lang");
                string fall = Path.Combine(langDir, "en.json");
                string prim = Path.Combine(langDir, "zh-CN.json");
                if (!File.Exists(prim)) prim = Path.Combine(langDir, "zh-Hans.json");
                if (!File.Exists(prim)) prim = Path.Combine(langDir, "zh.json");
                if (File.Exists(fall)) _lang = ReadJsonDict(fall);
                if (File.Exists(prim))
                {
                    var pri = ReadJsonDict(prim);
                    foreach (var kv in pri) _lang[kv.Key] = kv.Value;
                }
                Log($"[Lang] 加载 {_lang.Count} 条翻译（prim={Path.GetFileName(prim)}）");
            }
            catch (Exception ex) { LogError("LoadLanguage", ex); }
        }

        private static Dictionary<string, string> ReadJsonDict(string path)
        {
            string json = File.ReadAllText(path);
            // 去掉 // 行注释（en.json 里有注释，不符合严格 JSON）
            var lines = json.Split('\n').Where(l => !l.TrimStart().StartsWith("//")).ToArray();
            json = string.Join("\n", lines);
            var opts = new JsonSerializerOptions { AllowTrailingCommas = true, ReadCommentHandling = JsonCommentHandling.Skip };
            return JsonSerializer.Deserialize<Dictionary<string, string>>(json, opts) ?? new Dictionary<string, string>();
        }

        private string L(string key, params string[] args)
        {
            if (!_lang.TryGetValue(key, out var raw)) raw = key;
            // {0} = ChatColors.Default，{1}~{D}=彩色，{14}=换行，{15}=CT图标，{16}=T图标，{17}=CT票，{18}=T票，{19}=需票，{20}=剩余秒，{21}/刀左，{22}/刀右
            string ReplaceIf(string pat, string val) => raw.Contains(pat) ? raw.Replace(pat, val) : raw;
            raw = ReplaceIf("{0}",  ChatColors.Default.ToString());
            raw = ReplaceIf("{14}", "\n");
            raw = ReplaceIf("{15}", "[CT]");
            raw = ReplaceIf("{16}", "[T] ");
            raw = ReplaceIf("{21}", "◇");
            raw = ReplaceIf("{22}", "◇");
            for (int i = 1; i <= 13; i++)
            {
                char c = i <= 9 ? (char)('0' + i) : (char)('A' + (i - 10));
                if (ColorMap.TryGetValue(c, out char col))
                    raw = ReplaceIf("{" + i + "}", col.ToString());
            }
            if (args.Length >= 4)
            {
                // args: ctVotes, tVotes, votesNeeded, secondsLeft
                raw = ReplaceIf("{17}", args[0]);
                raw = ReplaceIf("{18}", args[1]);
                raw = ReplaceIf("{19}", args[2]);
                raw = ReplaceIf("{20}", args[3]);
            }
            return raw;
        }

        // ===== 监听器 =====
        private void OnMapStart(string mapName)
        {
            _phase = Phase.Off;
            _knifeRoundUsedThisHalf = false;
            _lastHalfTotalRounds = 0;
            Log("[MapStart] " + mapName);
        }

        private void OnTick()
        {
            try
            {
                if (_phase == Phase.Voting)
                {
                    // 每 ~64 tick ≈ 1 秒。保守点用时间戳
                    ulong now = (ulong)DateTimeOffset.UtcNow.ToUnixTimeSeconds();
                    if (_lastVotePanelTick == 0) _lastVotePanelTick = now;
                    if (now > _lastVotePanelTick)
                    {
                        int delta = (int)(now - _lastVotePanelTick);
                        _lastVotePanelTick = now;
                        _voteTicksLeft -= delta;
                        bool announce = (_voteTicksLeft % 5 == 0) || (_voteTicksLeft <= 3);
                        if (announce && _voteTicksLeft >= 0) SendVotePanel();
                        if (_voteTicksLeft <= 0) FinalizeVote();
                    }
                }
            }
            catch (Exception ex) { LogError("OnTick", ex); }
        }

        // ===== 命令：!knife / !kr =====
        [CommandHelper(whoCanExecute: CommandUsage.CLIENT_AND_SERVER)]
        public void OnKnifeCommand(CCSPlayerController? caller, CommandInfo command)
        {
            try
            {
                if (_phase != Phase.Off)
                {
                    if (caller != null) caller.PrintToChat(L("Knife_Already_Active"));
                    return;
                }
                StartKnifeRound();
                PrintToChatAll(L("Knife_Started"));
            }
            catch (Exception ex) { LogError("OnKnifeCommand", ex); }
        }

        // ===== 购买拦截 =====
        public HookResult OnBuyCmd(CCSPlayerController? player, CommandInfo command)
        {
            if (_phase == Phase.Knife) return HookResult.Handled;
            return HookResult.Continue;
        }

        // ===== 聊天投票 =====
        public HookResult OnSayListener(CCSPlayerController? player, CommandInfo command)
        {
            try
            {
                if (_phase != Phase.Voting) return HookResult.Continue;
                if (player == null || !player.IsValid || player.IsBot) return HookResult.Continue;
                if (player.TeamNum != _winningTeam) return HookResult.Continue; // 只有胜方能投

                string text = (command.ArgByIndex(1) ?? "").Trim().TrimStart('/').TrimStart('!').TrimStart('.').ToLowerInvariant();
                if (text.StartsWith("\"")) text = text.Trim('"').Trim().ToLowerInvariant();
                // 取第一个词
                string first = text.Split(new[]{' '}, StringSplitOptions.RemoveEmptyEntries).FirstOrDefault() ?? "";

                int pick = 0;
                if (first == "ct") pick = 3;
                else if (first == "t" || first == "terrorist") pick = 2;
                if (pick == 0) return HookResult.Continue;

                ulong sid = player.SteamID;
                if (_votes.TryGetValue(sid, out int prev))
                {
                    if (prev == 3) _ctVotes--;
                    else if (prev == 2) _tVotes--;
                }
                _votes[sid] = pick;
                if (pick == 3) _ctVotes++;
                else _tVotes++;

                SendVotePanel();
                if (_ctVotes >= _votesNeeded || _tVotes >= _votesNeeded) FinalizeVote();
            }
            catch (Exception ex) { LogError("OnSayListener", ex); }
            return HookResult.Continue;
        }

        // ===== 回合事件 =====
        [GameEventHandler(HookMode.Pre)]
        public HookResult OnRoundStart(EventRoundStart @event, GameEventInfo info)
        {
            try
            {
                // 半场判断：总回合超过之前记录，并且是偶数对切换（T/CT 换边）
                var grProxy = Utilities.FindAllEntitiesByDesignerName<CCSGameRulesProxy>("cs_gamerules").FirstOrDefault();
                int totRounds = 0;
                bool warmup = true;
                if (grProxy?.GameRules != null)
                {
                    totRounds = (int)grProxy.GameRules.TotalRoundsPlayed;
                    warmup = grProxy.GameRules.WarmupPeriod;
                }

                // 换边检测: 每过 12/15/16 回合切换，我们简单地用 totRounds >= _lastHalfTotalRounds + 15 重置一次
                if (_lastHalfTotalRounds == 0) _lastHalfTotalRounds = totRounds;
                if (totRounds >= _lastHalfTotalRounds + 15)
                {
                    _knifeRoundUsedThisHalf = false;
                    _lastHalfTotalRounds = totRounds;
                }

                // 非热身、本场次尚未用拼刀 → 触发
                if (!warmup && !_knifeRoundUsedThisHalf && _phase == Phase.Off)
                {
                    StartKnifeRound();
                }

                if (_phase == Phase.Knife) EnforceKnifeRoundRules();
            }
            catch (Exception ex) { LogError("OnRoundStart", ex); }
            return HookResult.Continue;
        }

        [GameEventHandler(HookMode.Pre)]
        public HookResult OnRoundEnd(EventRoundEnd @event, GameEventInfo info)
        {
            try
            {
                if (_phase != Phase.Knife) return HookResult.Continue;

                int winner = @event.Winner; // 2=T, 3=CT
                _winningTeam = winner;
                _losingTeam = winner == 3 ? 2 : 3;
                _phase = Phase.Voting;
                _votes.Clear(); _ctVotes = 0; _tVotes = 0;

                var winners = new List<CCSPlayerController>();
                foreach (var p in Utilities.GetPlayers())
                {
                    if (p == null || !p.IsValid || p.IsBot || p.IsHLTV) continue;
                    if (p.TeamNum == _winningTeam) winners.Add(p);
                }
                int winCount = Math.Max(1, winners.Count);
                _votesNeeded = (winCount / 2) + 1;

                // 给败方提示
                AddTimer(0.2f, () =>
                {
                    string loserMsg = _losingTeam == 2
                        ? L("When_T_Lose")
                        : L("When_CT_Lose");
                    PrintToChatAll(loserMsg);
                }, CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);

                // 投票面板启动
                _voteTicksLeft = 30;
                _lastVotePanelTick = 0;
                SendVotePanel();
            }
            catch (Exception ex) { LogError("OnRoundEnd", ex); }
            return HookResult.Continue;
        }

        // ===== 拼刀回合核心 =====
        private void StartKnifeRound()
        {
            _phase = Phase.Knife;
            _knifeRoundUsedThisHalf = true;
            _winningTeam = 0; _losingTeam = 0;
            _votes.Clear(); _ctVotes = 0; _tVotes = 0;

            AddTimer(0.25f, EnforceKnifeRoundRules, CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);
            AddTimer(1.5f,  () => PrintToChatAll(L("Knife_Start_Message")), CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);
            Log("[KnifeRound] 拼刀回合启动");
        }

        private void EnforceKnifeRoundRules()
        {
            try
            {
                foreach (var p in Utilities.GetPlayers())
                {
                    if (p == null || !p.IsValid || p.IsBot) continue;
                    StripWeaponsGiveKnife(p);
                }
                // 移除场上的 C4
                try
                {
                    foreach (var ent in Utilities.FindAllEntitiesByDesignerName<CPlantedC4>("planted_c4")) ent?.Remove();
                } catch { /* ignore */ }
            }
            catch (Exception ex) { LogError("EnforceKnifeRoundRules", ex); }
        }

        private static void StripWeaponsGiveKnife(CCSPlayerController player)
        {
            if (!player.IsValid || !player.PawnIsAlive) return;
            var pawn = player.PlayerPawn.Value;
            if (pawn == null || !pawn.IsValid) return;

            // 去掉除刀之外的枪。CSS API 中武器实体直接 Remove() 即可从玩家身上消失，不必调用 RemoveWeapon。
            var weapons = pawn.WeaponServices?.MyWeapons;
            if (weapons != null)
            {
                for (int i = weapons.Count - 1; i >= 0; i--)
                {
                    var wpnHandle = weapons[i];
                    if (wpnHandle == null || !wpnHandle.IsValid || wpnHandle.Value == null) continue;
                    string def = wpnHandle.Value.DesignerName ?? "";
                    if (def.Contains("knife")) continue;
                    try
                    {
                        // C4 也拿掉
                        var ent = wpnHandle.Value;
                        ent?.Remove();
                    } catch { /* ignore */ }
                }
            }

            // 给一把刀（在 player 而非 pawn 上调用 GiveNamedItem）
            bool hasKnife = false;
            if (weapons != null)
            {
                foreach (var w in weapons)
                {
                    if (w != null && w.IsValid && w.Value != null && (w.Value.DesignerName ?? "").Contains("knife"))
                    { hasKnife = true; break; }
                }
            }
            if (!hasKnife)
            {
                try { player.GiveNamedItem("weapon_knife"); } catch { /* ignore */ }
            }
        }

        private void SendVotePanel()
        {
            PrintToChatAll(L("Winner_Message",
                _ctVotes.ToString(), _tVotes.ToString(), _votesNeeded.ToString(), _voteTicksLeft.ToString()));
        }

        private void FinalizeVote()
        {
            if (_phase != Phase.Voting) return;
            int chosen;
            if (_ctVotes > _tVotes) chosen = 3;
            else if (_tVotes > _ctVotes) chosen = 2;
            else chosen = _winningTeam; // 平票胜方不变

            bool needSwap = chosen != _winningTeam;
            _phase = Phase.Off;
            Log($"[Vote] CT={_ctVotes} T={_tVotes} 需={_votesNeeded} 选边={(chosen == 3 ? "CT" : "T")} 换边={needSwap}");

            if (needSwap)
            {
                AddTimer(0.35f, () =>
                {
                    Server.ExecuteCommand("mp_swapteams");
                    AddTimer(0.55f, () => Server.ExecuteCommand("mp_restartgame 1"),
                        CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);
                }, CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);
            }
            else
            {
                AddTimer(0.35f, () => Server.ExecuteCommand("mp_restartgame 1"),
                    CounterStrikeSharp.API.Modules.Timers.TimerFlags.STOP_ON_MAPCHANGE);
            }
        }

        // ===== 工具 =====
        private static void PrintToChatAll(string message)
        {
            foreach (var p in Utilities.GetPlayers())
            {
                if (p == null || !p.IsValid) continue;
                try { p.PrintToChat(message); } catch { /* ignore */ }
            }
        }

        private void Log(string msg)
        {
            try { File.AppendAllText(_logPath, $"[{DateTime.Now:yyyy-MM-dd HH:mm:ss}] INFO  {msg}{Environment.NewLine}"); } catch { }
        }
        private void LogError(string where, Exception ex)
        {
            try { File.AppendAllText(_errLogPath, $"[{DateTime.Now:yyyy-MM-dd HH:mm:ss}] ERROR [{where}] {ex.GetType().Name}: {ex.Message}{Environment.NewLine}   Stack: {ex.StackTrace}{Environment.NewLine}"); } catch { }
        }
    }
}
