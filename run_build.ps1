$base = "f:\MC\JAVAVS\knife_round_src"
$outDir = "$base\bin\Release\net7.0"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$rsp = "$base\build_net7.rsp"
$ref7 = "C:\Program Files\dotnet\packs\Microsoft.NETCore.App.Ref\7.0.20\ref\net7.0"
$nupkg = "C:\Users\Administrator\.nuget\packages"
$cssApi = "D:\steam\steamapps\common\Counter-Strike Global Offensive\game\csgo\addons\counterstrikesharp\api\CounterStrikeSharp.API.dll"
$loc = "$nupkg\microsoft.extensions.localization\10.0.0\lib\netstandard2.0\Microsoft.Extensions.Localization.dll"
$locAb = "$nupkg\microsoft.extensions.localization.abstractions\10.0.0\lib\netstandard2.0\Microsoft.Extensions.Localization.Abstractions.dll"
$logAb = "$nupkg\microsoft.extensions.logging.abstractions\10.0.0\lib\netstandard2.0\Microsoft.Extensions.Logging.Abstractions.dll"
$diAb = "$nupkg\microsoft.extensions.dependencyinjection.abstractions\10.0.0\lib\netstandard2.0\Microsoft.Extensions.DependencyInjection.Abstractions.dll"
$opt = "$nupkg\microsoft.extensions.options\10.0.0\lib\netstandard2.0\Microsoft.Extensions.Options.dll"
$prim = "$nupkg\microsoft.extensions.primitives\10.0.0\lib\netstandard2.0\Microsoft.Extensions.Primitives.dll"

$lines = @("/nologo","/target:library","/langversion:latest","/o+","`"/out:$outDir\knife_round.dll`"")
# 先加必需的 net7.0 refs（只加源码真正用到的，避免冲突）
$needed = @(
"System.Runtime.dll","System.Private.CoreLib.dll","System.Console.dll","System.Collections.dll","System.Collections.Concurrent.dll",
"System.Linq.dll","System.Linq.Expressions.dll","System.Memory.dll","System.Net.Primitives.dll","System.ObjectModel.dll",
"System.Reflection.dll","System.Reflection.Emit.dll","System.Reflection.Emit.ILGeneration.dll","System.Reflection.Emit.Lightweight.dll",
"System.Reflection.Extensions.dll","System.Reflection.Metadata.dll","System.Reflection.Primitives.dll","System.Reflection.TypeExtensions.dll",
"System.Resources.Reader.dll","System.Resources.ResourceManager.dll","System.Resources.Writer.dll",
"System.Runtime.CompilerServices.Unsafe.dll","System.Runtime.CompilerServices.VisualC.dll",
"System.Runtime.Extensions.dll","System.Runtime.Handles.dll","System.Runtime.InteropServices.dll","System.Runtime.InteropServices.RuntimeInformation.dll",
"System.Runtime.Intrinsics.dll","System.Runtime.Loader.dll","System.Runtime.Numerics.dll",
"System.Security.AccessControl.dll","System.Security.Claims.dll","System.Security.Cryptography.dll","System.Security.Cryptography.Algorithms.dll",
"System.Security.Cryptography.Encoding.dll","System.Security.Cryptography.Primitives.dll","System.Security.Cryptography.X509Certificates.dll",
"System.Security.Principal.dll","System.Security.Principal.Windows.dll","System.Text.Encoding.dll","System.Text.Encoding.CodePages.dll",
"System.Text.Encoding.Extensions.dll","System.Text.Json.dll","System.Text.RegularExpressions.dll",
"System.Threading.dll","System.Threading.Channels.dll","System.Threading.Overlapped.dll","System.Threading.Tasks.dll",
"System.Threading.Tasks.Dataflow.dll","System.Threading.Tasks.Extensions.dll","System.Threading.Tasks.Parallel.dll",
"System.Threading.Thread.dll","System.Threading.ThreadPool.dll","System.Threading.Timer.dll",
"System.ValueTuple.dll","System.Web.HttpUtility.dll","System.Xml.dll","System.Xml.Linq.dll","System.Xml.ReaderWriter.dll",
"System.Xml.Serialization.dll","System.Xml.XDocument.dll","System.Xml.XmlDocument.dll","System.Xml.XmlSerializer.dll",
"System.Xml.XPath.dll","System.Xml.XPath.XDocument.dll","netstandard.dll","mscorlib.dll",
"Microsoft.CSharp.dll","System.Buffers.dll","System.Collections.Immutable.dll","System.Collections.NonGeneric.dll","System.Collections.Specialized.dll",
"System.ComponentModel.dll","System.ComponentModel.Annotations.dll","System.ComponentModel.DataAnnotations.dll","System.ComponentModel.EventBasedAsync.dll",
"System.ComponentModel.Primitives.dll","System.ComponentModel.TypeConverter.dll","System.Configuration.dll",
"System.Data.Common.dll","System.Data.DataSetExtensions.dll","System.Data.dll",
"System.Diagnostics.Debug.dll","System.Diagnostics.DiagnosticSource.dll","System.Diagnostics.FileVersionInfo.dll","System.Diagnostics.Process.dll",
"System.Diagnostics.StackTrace.dll","System.Diagnostics.TextWriterTraceListener.dll","System.Diagnostics.Tools.dll","System.Diagnostics.TraceSource.dll",
"System.Diagnostics.Tracing.dll","System.dll","System.Drawing.Primitives.dll","System.Dynamic.Runtime.dll",
"System.Formats.Asn1.dll","System.Formats.Tar.dll","System.Globalization.dll","System.Globalization.Calendars.dll","System.Globalization.Extensions.dll",
"System.IO.Compression.dll","System.IO.Compression.Brotli.dll","System.IO.Compression.FileSystem.dll","System.IO.Compression.ZipFile.dll",
"System.IO.dll","System.IO.FileSystem.AccessControl.dll","System.IO.FileSystem.dll","System.IO.FileSystem.DriveInfo.dll",
"System.IO.FileSystem.Primitives.dll","System.IO.FileSystem.Watcher.dll","System.IO.IsolatedStorage.dll",
"System.IO.MemoryMappedFiles.dll","System.IO.Pipes.AccessControl.dll","System.IO.Pipes.dll",
"System.Linq.AsyncEnumerable.dll","System.Linq.Parallel.dll","System.Linq.Queryable.dll",
"System.Net.dll","System.Net.Http.dll","System.Net.Http.Json.dll","System.Net.HttpListener.dll","System.Net.Mail.dll",
"System.Net.NameResolution.dll","System.Net.NetworkInformation.dll","System.Net.Ping.dll","System.Net.Quic.dll","System.Net.Requests.dll",
"System.Net.Security.dll","System.Net.ServicePoint.dll","System.Net.Sockets.dll","System.Net.WebClient.dll","System.Net.WebHeaderCollection.dll",
"System.Net.WebProxy.dll","System.Net.WebSockets.Client.dll","System.Net.WebSockets.dll",
"System.Numerics.dll","System.Numerics.Vectors.dll","System.Reflection.DispatchProxy.dll",
"System.Runtime.Serialization.dll","System.Runtime.Serialization.Formatters.dll","System.Runtime.Serialization.Json.dll",
"System.Runtime.Serialization.Primitives.dll","System.Runtime.Serialization.Xml.dll",
"System.Security.Cryptography.Cng.dll","System.Security.Cryptography.Csp.dll","System.Security.Cryptography.OpenSsl.dll",
"System.Security.SecureString.dll","System.ServiceModel.Web.dll","System.ServiceProcess.dll",
"System.Text.Encodings.Web.dll","System.Transactions.dll","System.Transactions.Local.dll",
"System.AppContext.dll","System.Net.WebSockets.dll","System.Net.ServicePoint.dll",
"Microsoft.Win32.Primitives.dll","Microsoft.Win32.Registry.dll","Microsoft.VisualBasic.Core.dll","Microsoft.VisualBasic.dll",
"System.Core.dll","System.Drawing.dll","System.Windows.dll","WindowsBase.dll",
"System.IO.Pipelines.dll","System.IO.UnmanagedMemoryStream.dll","System.Net.ServerSentEvents.dll"
)
foreach ($d in $needed) {
    $p = Join-Path $ref7 $d
    if (Test-Path $p) { $lines += "`"/r:$p`"" }
}
# 加 Localization + 依赖
$extra = @($loc,$locAb,$logAb,$diAb,$opt,$prim,$cssApi)
foreach ($d in $extra) { if (Test-Path $d) { $lines += "`"/r:$d`"" } }
# 源码文件
$lines += "`"$base\src\KnifeRoundPlugin.cs`""
Set-Content -Path $rsp -Value $lines -Encoding UTF8
Write-Host "Written RSP: $rsp (lines $($lines.Count))"

# 执行编译
$csc = "C:\Program Files\dotnet\sdk\7.0.410\Roslyn\bincore\csc.dll"
& dotnet $csc "@$rsp" 2>&1 | Tee-Object -FilePath "$base\csc_out.log"
Write-Host ""
Write-Host "Exit code: $LASTEXITCODE"
if (Test-Path "$outDir\knife_round.dll") {
    $fi = Get-Item "$outDir\knife_round.dll"
    Write-Host "Produced DLL: $($fi.FullName)  $($fi.Length) bytes"
}
