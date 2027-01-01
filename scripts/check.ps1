# 캐릭터 스튜디오 점검. 읽기만 한다(설정을 바꾸지 않고 인터넷에 아무것도 보내지 않는다).
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1
#   -Json      AI가 읽기 좋은 JSON 한 덩어리로 낸다
# 줄마다 [좋음] [주의] [문제] [정보]와 번호가 붙는다. 번호별로 할 일은 docs\troubleshooting.md에 있다.
# 끝나는 값: 문제가 있으면 1, 없으면 0
param([string]$Folder = '', [switch]$Json)
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # PowerShell 7에서 켠 프로그램(AI)이 5.1을 부르면 7의 모듈이 앞에 와서 기본 명령이 없어진다
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Output '[문제] 이 PC는 서명이 없는 스크립트를 막도록 되어 있어 점검할 수 없습니다. 회사나 학교 PC라면 다른 PC에서 쓰세요.'; exit 2 }
$ErrorActionPreference = 'Continue'; $ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
if (-not $Folder) { $Folder = Split-Path -Parent $PSScriptRoot; if (-not (Test-Path -LiteralPath (Join-Path $Folder 'installed.json'))) { foreach ($d in 'C:\CharacterStudio', (Join-Path $env:USERPROFILE 'CharacterStudio')) { if (Test-Path -LiteralPath (Join-Path $d 'installed.json')) { $Folder = $d; break } } } }
$Folder = [IO.Path]::GetFullPath($Folder).TrimEnd('\'); $R = New-Object Collections.ArrayList
function Hide-User($t) { "$t" -ireplace [regex]::Escape($env:USERPROFILE), '%USERPROFILE%' }      # 사용자 폴더에 설치한 PC에서 계정 이름이 글에 나오지 않게
$Log = New-Object Collections.ArrayList; function Out-Line($t) { [void]$Log.Add($t); if (-not $Json) { Write-Output $t } }
function Add($code, $state, $name, $say, $do = '') {
    # 되는 대로 한 줄씩 낸다. 모아서 내면 20초 동안 멈춘 것처럼 보인다
    [void]$R.Add([pscustomobject][ordered]@{ code = $code; state = $state; name = $name; say = $say; do = $do })
    $say = Hide-User $say; $do = Hide-User $do; Out-Line "  [$state] $code ${name}: $say"; if ($do) { Out-Line "         $(if ('문제', '주의' -contains $state) { '할 일' } else { '참고' }): $do" }
}
function Reg($p, $n) { try { (Get-ItemProperty -LiteralPath $p -ErrorAction Stop).$n } catch { $null } }
function Try-Run($exe, $a, $sec = 40) {
    # 창 없이 돌리고 끝나는 값과 글을 받는다. 실행이 막히면 -1
    try {
        $i = New-Object Diagnostics.ProcessStartInfo; $i.FileName = $exe; $i.Arguments = $a; $i.WorkingDirectory = $Folder; $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true; $i.StandardOutputEncoding = [Text.Encoding]::UTF8; $i.StandardErrorEncoding = [Text.Encoding]::UTF8
        $p = [Diagnostics.Process]::Start($i); $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit($sec * 1000)) { try { $p.Kill() } catch {}; return @(-2, "${sec}초 안에 끝나지 않음") }
        return @($p.ExitCode, (($o.Result + ' ' + $e.Result) -replace '\s+', ' ').Trim())
    } catch { return @(-1, $_.Exception.InnerException.Message) }
}
$NoAsk = $false      # 장치를 물을 수 없는 PC(관리 도구가 막힘)인가
function Names($class) { try { $d = @(Get-PnpDevice -Class $class -Status OK -ErrorAction Stop) } catch { $d = @(); if ("$($_.CategoryInfo.Category)" -ne 'ObjectNotFound') { $script:NoAsk = $true } }; @($d | ForEach-Object { $_.FriendlyName } | Where-Object { $_ } | Sort-Object -Unique) }

$shotDir = ''; $here = Test-Path -LiteralPath (Join-Path $Folder 'installed.json'); Out-Line "점검 결과 ($(Hide-User $Folder)), $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
if (-not $here) { Add 'F0' '문제' '설치' "설치된 캐릭터 스튜디오가 없습니다($Folder)." '설치를 먼저 하세요. 받은 폴더의 설치.cmd를 누르거나 AI에게 설치를 부탁합니다.' }

# 윈도우
$cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $build = [int](Reg $cv 'CurrentBuildNumber'); $ver = Reg $cv 'DisplayVersion'
if ($build -lt 22000) { Add 'W1' '문제' '윈도우' "윈도우 11이 아닙니다(빌드 $build). 윈도우 10에서 제대로 도는지는 확인하지 못했습니다." '윈도우 11로 올린 다음 쓰세요.' }
elseif ($build -lt 26100) { Add 'W1' '주의' '윈도우' "윈도우 11 $ver (빌드 $build). 쓸 수 있지만, 15분 넘게 방송하면 시청자에게 게임 소리가 지직거릴 수 있습니다." 'Windows 업데이트로 24H2(빌드 26100) 이상을 권합니다.' }
else { Add 'W1' '좋음' '윈도우' "윈도우 11 $ver (빌드 $build)" }
$sac = Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' 'VerifiedAndReputablePolicyState'
if ($sac -eq 1) { Add 'W2' '문제' '스마트 앱 컨트롤' '켜져 있습니다. 이 프로그램에는 유료 서명이 없어서 윈도우가 막을 수 있습니다.' 'guide\잘 안 될 때.html(AI는 docs\troubleshooting.md)의 "프로그램이 막힐 때"를 읽고 직접 정하세요. AI가 대신 끄지 않습니다.' }
elseif ($sac -eq 2) { Add 'W2' '주의' '스마트 앱 컨트롤' '평가 중입니다. 윈도우가 스스로 켜면 프로그램이 막힐 수 있습니다.' '지금은 할 일이 없습니다. 어느 날 갑자기 안 열리면 여기부터 봅니다.' }
else { Add 'W2' '좋음' '스마트 앱 컨트롤' '꺼져 있어 막지 않습니다.' }
if (Test-Path "$env:SystemRoot\System32\mfplat.dll") { Add 'W3' '좋음' '미디어 기능' '있습니다.' } else { Add 'W3' '문제' '미디어 기능' '윈도우 미디어 기능이 없습니다(N 에디션).' '윈도우 설정에서 "선택적 기능"을 찾아 "미디어 기능 팩"을 추가하고 다시 시작하세요.' }

# 파일과 모델
if ($here) {
$list = Join-Path $Folder 'scripts\list.json'; $info = $null; $ij = Join-Path $Folder 'installed.json'
if (Test-Path -LiteralPath $ij) { try { $info = [IO.File]::ReadAllText($ij, [Text.Encoding]::UTF8) | ConvertFrom-Json } catch {} }
if (Test-Path -LiteralPath $list) {
    $L = [IO.File]::ReadAllText($list, [Text.Encoding]::UTF8) | ConvertFrom-Json; $bad = @()
    foreach ($f in $L.engine) { $p = Join-Path $Folder $f.path; if (-not (Test-Path -LiteralPath $p)) { $bad += "$($f.path) 없음" } elseif ((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ine $f.sha256) { $bad += "$($f.path) 다름" } }
    if ($bad) { Add 'F1' '문제' '엔진 파일' ('빠지거나 달라진 파일: ' + ($bad -join ', ')) '설치를 한 번 더 하세요. 다시 사라지면 백신이 지운 것이니 백신의 기록을 봅니다.' } else { Add 'F1' '좋음' '엔진 파일' "$(@($L.engine).Count)개 모두 온전합니다(버전 $($L.version))." }
} else { Add 'F1' '문제' '엔진 파일' '파일 목록이 없습니다.' '설치를 다시 하세요.' }
$pj = Join-Path $Folder 'scripts\models.json'; $PK = if (Test-Path -LiteralPath $pj) { try { [IO.File]::ReadAllText($pj, [Text.Encoding]::UTF8) | ConvertFrom-Json } catch {} }
function Broken($n) { foreach ($v in @($PK.models | Where-Object { $_.name -eq $n })) { foreach ($f in $PK.files) { $d, $b = $f.path -split '\\', 2; if ('common', $v.folder -contains $d) { $q = Join-Path (Join-Path (Join-Path $Folder 'models') $n) $b; if (-not (Test-Path -LiteralPath $q) -or (Get-FileHash -LiteralPath $q -Algorithm SHA256).Hash -ine $f.sha256) { $b } } } } }
if ($info -and $info.version) { Add 'I1' '정보' '설치' "버전 $($info.version), 캐릭터 $(if ($info.model) { $info.model } else { '추가 전' }). $($info.installed)에 $($info.how) 설치했습니다. 바탕 화면의 바로 가기 이름: $("$($info.link)" -replace '\.lnk$', '')" }
$names = @(Get-ChildItem -LiteralPath (Join-Path $Folder 'models') -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'model.json') } | ForEach-Object { $_.Name })
foreach ($v in @($PK.models)) { if ($v.name -and $names -notcontains $v.name) { Add 'F2' '문제' "모델 $($v.name)" '캐릭터 폴더가 없거나 비어 있습니다.' '설치를 한 번 더 하세요.' } }
if (-not $names -and -not $PK) {
    if ($info.model) { Add 'F2' '문제' '모델' '설치된 모델을 찾을 수 없습니다.' '엔진의 업데이트 화면에서 모델을 다시 받으세요.' }
    else { Add 'F2' '정보' '모델' '엔진 설치가 끝났습니다. 아직 모델이 없습니다.' 'engine.exe를 켜고 업데이트 화면에서 받은 모델 키를 직접 입력하세요.' }
}
foreach ($n in $names) {
    $x = Try-Run (Join-Path $Folder 'dvcheck.exe') ('validate "' + (Join-Path (Join-Path $Folder 'models') $n) + '"')
    $br = @(Broken $n)
    if ($x[0] -eq 0 -and $br) { Add 'F2' '문제' "모델 $n" "빠지거나 달라진 파일: $($br -join ', ')" '설치를 한 번 더 하세요.' }
    elseif ($x[0] -eq 0) { Add 'F2' '좋음' "모델 $n" '열 수 있습니다.' } elseif ($x[0] -eq -1) { Add 'F2' '문제' "모델 $n" "검사 프로그램이 실행되지 않습니다: $($x[1])" 'guide\잘 안 될 때.html(AI는 docs\troubleshooting.md)의 "프로그램이 막힐 때"를 보세요.' } else { Add 'F2' '문제' "모델 $n" "모델을 읽지 못했습니다: $($x[1])" '설치를 다시 하세요.' }
}

# 창을 띄우지 않고 엔진으로 한 장 그려 본다. 이 그림이 나오면 그래픽카드와 모델이 맞물려 도는 것이다
$main = if ($info -and $names -contains $info.main) { $info.main } elseif ($names) { $names[0] } else { '' }
$shotDir = Join-Path $Folder '점검 결과'
try { New-Item -ItemType Directory -Force -Path $shotDir -ErrorAction Stop | Out-Null; $q = Join-Path $shotDir "쓰기시험-$PID.tmp"; [IO.File]::WriteAllText($q, 'x'); Remove-Item -LiteralPath $q -Force } catch { $shotDir = Join-Path ([IO.Path]::GetTempPath()) 'CharacterStudio 점검 결과' }      # 이 폴더에 쓸 수 없을 때(AI의 샌드박스 같은 것)
$shot = Join-Path $shotDir '화면.png'
if ($main) {
    New-Item -ItemType Directory -Force -Path $shotDir -ErrorAction SilentlyContinue | Out-Null; if (Test-Path -LiteralPath $shot) { Remove-Item -LiteralPath $shot -Force }
    $x = Try-Run (Join-Path $Folder 'engine.exe') ('--preview "' + (Join-Path (Join-Path $Folder 'models') $main) + '" "' + $shot + '" start-lips-ask') 60
    if ($x[0] -eq 0 -and (Test-Path -LiteralPath $shot) -and (Get-Item -LiteralPath $shot).Length -gt 60000) { Add 'F3' '좋음' '그려 보기' "엔진이 캐릭터를 그렸습니다: $shot (그림 오른쪽에 보이는 설정은 견본이라 내 설정과 다릅니다)" } elseif ($x[0] -eq -1) { Add 'F3' '문제' '그려 보기' "engine.exe가 실행되지 않습니다: $($x[1])" 'guide\잘 안 될 때.html(AI는 docs\troubleshooting.md)의 "프로그램이 막힐 때"를 보세요.' } else { Add 'F3' '문제' '그려 보기' "엔진이 그림을 만들지 못했습니다(값 $($x[0])): $($x[1])" '그래픽카드 드라이버를 최신으로 올리고 다시 점검하세요.' }
}
}

# 그래픽카드와 얼굴 추적
$gpu = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'NVIDIA|GeForce|RTX|Radeon|AMD|Intel|Arc' })
foreach ($g in $gpu) {
    # NVIDIA 드라이버는 윈도우에 32.0.15.7283처럼 적힌다. 끝 다섯 자리가 흔히 말하는 572.83이다
    $dv = "$($g.DriverVersion)"; if ($g.Name -match 'NVIDIA') { $t = $dv -replace '\D', ''; if ($t.Length -ge 5) { $dv = $t.Substring($t.Length - 5, 3) + '.' + $t.Substring($t.Length - 2) } }
    Add 'G1' '정보' '그래픽카드' "$($g.Name), 드라이버 $dv"
}
$ar = "$env:ProgramFiles\NVIDIA Corporation\NVIDIA AR SDK\nvARPose.dll"; $arv = if (Test-Path -LiteralPath $ar) { "$((Get-Item -LiteralPath $ar).VersionInfo.FileVersion)" } else { '' }; $sdk = $arv -like '0.8.7*'      # 엔진은 이 버전만 쓴다
$rtx = $gpu | Where-Object { $_.Name -match 'RTX\s*(20|30|40|50)\d\d' } | Select-Object -First 1
$x = if ($here) { Try-Run (Join-Path $Folder 'tracker.exe') '--version' 15 } else { @(0, '') }
if (-not $here) {} elseif ($x[0] -ne 0) { Add 'T1' '문제' '얼굴 추적' "tracker.exe가 실행되지 않습니다: $($x[1])" 'guide\잘 안 될 때.html(AI는 docs\troubleshooting.md)의 "프로그램이 막힐 때"를 보세요.' }
elseif ($sdk) { Add 'T1' '좋음' '얼굴 추적' 'NVIDIA 추적기가 있어 그쪽을 먼저 씁니다(더 정밀합니다). 안 되면 기본 방식으로 저절로 바뀝니다.' }
elseif ($arv) { Add 'T1' '좋음' '얼굴 추적' "기본 방식(MediaPipe)을 씁니다. NVIDIA 얼굴 추적기가 있지만 버전($arv)이 0.8.7이 아닙니다." 'NVIDIA 방식을 쓰려면 0.8.7을 설치합니다(선택). guide\얼굴 추적.html에 있습니다.' }
elseif ($rtx) { Add 'T1' '좋음' '얼굴 추적' '기본 방식(MediaPipe)을 씁니다. 바로 쓸 수 있습니다.' 'RTX 그래픽카드라 NVIDIA 방식을 더하면 고개와 눈썹이 더 정밀해집니다(선택). guide\얼굴 추적.html에 있습니다.' }
else { Add 'T1' '좋음' '얼굴 추적' '기본 방식(MediaPipe)을 씁니다. 바로 쓸 수 있습니다.' '화면에 "NVIDIA 추적을 쓰려면"으로 시작하는 글이 나와도 할 일이 없습니다. 그 방식은 RTX 그래픽카드에서만 됩니다.' }

# 카메라와 마이크. '데스크톱 앱이 접근하도록 허용'이 꺼져 있으면 까만 화면이나 '카메라 없음'이 된다
$cs = 'Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore'
function Blocked($what, $exe) {
    # 전체, 이 사용자, 데스크톱 앱 전체, 이 프로그램 하나의 차례로 본다
    ((Reg "HKLM:\SOFTWARE\$cs\$what" 'Value') -eq 'Deny') -or ((Reg "HKCU:\Software\$cs\$what" 'Value') -eq 'Deny') -or ((Reg "HKCU:\Software\$cs\$what\NonPackaged" 'Value') -eq 'Deny') -or ((Reg ("HKCU:\Software\$cs\$what\NonPackaged\" + (Join-Path $Folder $exe).Replace('\', '#')) 'Value') -eq 'Deny')
}
# 옛 웹캠은 '이미징 장치'로 잡힌다. 스캐너와 섞이지 않게 웹캠 드라이버를 쓰는 것만 센다
$cam = @((Names 'Camera') + @(Get-PnpDevice -Class Image -Status OK -ErrorAction SilentlyContinue | Where-Object { $_.Service -eq 'usbvideo' } | ForEach-Object { $_.FriendlyName }) | Where-Object { $_ } | Sort-Object -Unique)
if (-not $cam -and $NoAsk) { Add 'C1' '주의' '카메라' '이 PC에서는 장치 목록을 볼 수 없어 확인하지 못했습니다.' '캐릭터 스튜디오에서 카메라 시작을 눌러 확인하세요.' }
elseif (-not $cam) { Add 'C1' '문제' '카메라' '연결된 카메라가 없습니다.' '웹캠을 꽂고 다시 점검하세요. 휴대폰을 웹캠으로 쓰는 앱도 됩니다.' }
elseif (Blocked 'webcam' 'tracker.exe') { Add 'C1' '문제' '카메라' ('윈도우가 앱의 카메라 사용을 막고 있습니다. 카메라: ' + ($cam -join ', ')) '설정 → 개인 정보 및 보안 → 카메라에서 "카메라 액세스", "앱에서 카메라에 액세스하도록 허용", "데스크톱 앱이 카메라에 액세스하도록 허용"을 위에서부터 모두 켜세요. 그 아래 목록에 engine이나 tracker가 있으면 그것도 켭니다.' }
else { Add 'C1' '좋음' '카메라' ($cam -join ', ') }
# 소리 장치. 기본으로 쓰는 장치는 윈도우에 직접 묻고, 물을 수 없는 PC에서는 표시만 빠진다
$mm = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio'
function Default-Ends {
    try {
        if (-not ('CS.Sound' -as [type])) {
            Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
namespace CS {
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class Devices {}
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("A95664D2-9614-4F35-A746-DE8DB63617E6")] interface IDevices { [PreserveSig] int EnumAudioEndpoints(int flow, int mask, out IntPtr all); [PreserveSig] int GetDefaultAudioEndpoint(int flow, int role, out IDevice one); }
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("D666063F-1587-4E43-81F1-B948E807363F")] interface IDevice { [PreserveSig] int Activate(ref Guid id, int ctx, IntPtr p, out IntPtr o); [PreserveSig] int OpenPropertyStore(int mode, out IntPtr store); [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id); }
public static class Sound { public static string[] Defaults() { var r = new List<string>(); var all = (IDevices)new Devices(); for (int flow = 0; flow < 2; ++flow) for (int role = 0; role < 3; ++role) { IDevice d; string id; if (all.GetDefaultAudioEndpoint(flow, role, out d) == 0 && d != null && d.GetId(out id) == 0) r.Add((role == 2 ? "call" : "main") + id.Substring(id.LastIndexOf('.') + 1).ToLowerInvariant()); } return r.ToArray(); } }
}
'@ -ErrorAction Stop
        }
        return [CS.Sound]::Defaults()
    } catch { return @() }
}
$now = @(Default-Ends)
function Ends($kind) {
    @(Get-ChildItem "$mm\$kind" -ErrorAction SilentlyContinue | Where-Object { (Reg $_.PSPath 'DeviceState') -eq 1 } | ForEach-Object {
        $q = Get-ItemProperty -LiteralPath ($_.PSPath + '\Properties') -ErrorAction SilentlyContinue; $a = $q.'{a45c254e-df1c-4efd-8020-67d146a850e0},2'; $b = $q.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'
        if ($a) { $id = $_.PSChildName.ToLowerInvariant(); $m = $now -contains "main$id"; $c = $now -contains "call$id"; [pscustomobject]@{ name = "$a ($b)$(if ($m) { ' [지금 기본]' } elseif ($c) { ' [통화 기본]' })"; def = ($m -or $c); screen = ($q.'{1da5d803-d492-4edd-8c23-e0c0ffee7f0e},0' -eq 9); steam = ("$b" -match 'Steam Streaming Speakers') } }
    })
}
$mic = @(Ends 'Capture'); $out = @(Ends 'Render'); $mics = ($mic | ForEach-Object { $_.name }) -join ', '
if (-not $mic) { Add 'M1' '주의' '마이크' '켜진 마이크를 찾지 못했습니다.' '립싱크와 디스코드 통화에 필요합니다. 마이크나 헤드셋을 꽂으세요.' }
elseif (Blocked 'microphone' 'engine.exe') { Add 'M1' '주의' '마이크' "윈도우가 앱의 마이크 사용을 막고 있습니다. 마이크: $mics" '설정 → 개인 정보 및 보안 → 마이크에서 "마이크 액세스", "앱에서 마이크에 액세스하도록 허용", "데스크톱 앱이 마이크에 액세스하도록 허용"을 위에서부터 모두 켜세요.' }
else { Add 'M1' '좋음' '마이크' $mics }

# 게임 소리를 방송에 싣는 길. 고르는 차례는 엔진과 같다: 스팀의 가상 스피커, 그다음은 기본으로 쓰지 않는 모니터 출력
$steam = Reg 'HKCU:\Software\Valve\Steam' 'SteamPath'; if (-not $steam) { $steam = Reg 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' 'InstallPath' }
$vs = @($out | Where-Object { $_.steam }); $scr = @($out | Where-Object { $_.screen -and -not $_.def })
if ($vs) { Add 'S1' '좋음' '게임 소리' "가상 스피커가 있어 할 일이 없습니다: $($vs[0].name)" }
elseif ($scr) { Add 'S1' '좋음' '게임 소리' "소리를 듣지 않는 모니터 출력으로 보낼 수 있어 할 일이 없습니다: $($scr[0].name)" }
elseif ($steam) { Add 'S1' '정보' '게임 소리' '게임 소리를 함께 보내려면 가상 스피커가 필요합니다. 스팀이 있어 엔진 안의 버튼으로 설치할 수 있습니다.' '방송 탭 → 게임 소리도 함께 보내기 → 게임 소리 자세히 → 가상 스피커 설치. 관리자 확인은 직접 누릅니다.' }
else { Add 'S1' '정보' '게임 소리' '게임 소리를 함께 보내려면 가상 스피커가 필요한데, 그 드라이버가 든 스팀이 없습니다.' '게임 소리까지 보낼 때만 스팀을 설치하고 한 번 켭니다. 화면과 캐릭터만 보내면 필요 없습니다.' }
Add 'S2' '정보' '소리 나는 장치' $(if ($out) { ($out | ForEach-Object { $_.name }) -join ', ' } else { '없음' })

# 디스코드
$dc = @('Discord', 'DiscordPTB', 'DiscordCanary') | ForEach-Object { $d = Join-Path $env:LOCALAPPDATA $_; Get-ChildItem -LiteralPath $d -Directory -Filter 'app-*' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 | ForEach-Object { "$(Split-Path -Leaf $d) $($_.Name.Substring(4))" } }
if ($dc) { Add 'D1' '좋음' '디스코드' ($dc -join ', ') } elseif (Get-Process Discord -ErrorAction SilentlyContinue) { Add 'D1' '좋음' '디스코드' '켜져 있습니다.' } else { Add 'D1' '주의' '디스코드' 'PC용 디스코드를 찾지 못했습니다.' '인터넷 창에서 쓰는 디스코드는 소리 공유가 다릅니다. PC용 앱을 쓰세요.' }
$on = @(Get-Process engine -ErrorAction SilentlyContinue | Where-Object { try { $_.Path.StartsWith("$Folder\", [StringComparison]::OrdinalIgnoreCase) } catch { $false } }); $far = @(Get-Process engine -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Path } catch {} } | Where-Object { $_ -and -not $_.StartsWith("$Folder\", [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $_) 'dvcheck.exe')) })
if ($far) { Add 'E1' '주의' '지금 상태' "다른 폴더의 캐릭터 스튜디오가 켜져 있습니다: $($far[0])" '한 번에 하나만 켜집니다. 그 창을 닫고 켜세요.' } else { Add 'E1' '정보' '지금 상태' $(if ($on) { '캐릭터 스튜디오가 켜져 있습니다.' } else { '캐릭터 스튜디오가 꺼져 있습니다.' }) }

$n = @{}; foreach ($s in '문제', '주의', '좋음') { $n[$s] = @($R | Where-Object { $_.state -eq $s }).Count }
foreach ($q in $R) { $q.say = Hide-User $q.say; $q.do = Hide-User $q.do }
$J = [ordered]@{ folder = $Folder; engine = $(if ($L) { $L.version }); model = $(if ($info) { $info.model }); problems = $n['문제']; warnings = $n['주의']; items = $R } | ConvertTo-Json -Depth 5
Out-Line "  문제 $($n['문제'])개, 주의 $($n['주의'])개"
if ($n['문제']) { Out-Line "  [문제] 줄의 할 일을 먼저 하고, 설치한 폴더의 '점검'을 다시 누르세요. 어려우면 이 글을 AI나 이 프로그램을 준 사람에게 보여 주세요." } elseif ($n['주의']) { Out-Line '  주의는 그대로 써도 됩니다.' }
# 같은 내용을 파일로도 남긴다. 화면의 글자가 깨지는 창에서도 읽을 수 있다
if ($shotDir -and (Test-Path -LiteralPath $shotDir)) { try { [IO.File]::WriteAllText((Join-Path $shotDir '점검.txt'), ($Log -join "`r`n"), (New-Object Text.UTF8Encoding $true)); [IO.File]::WriteAllText((Join-Path $shotDir '점검.json'), $J, (New-Object Text.UTF8Encoding $false)) } catch {} }
if ($Json) { $J }
exit $(if ($n['문제']) { 1 } else { 0 })
