# 캐릭터 스튜디오 설치. 관리자 권한이 필요 없고, 설치 폴더와 바탕 화면의 바로 가기 하나만 만든다.
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install.ps1
#   -To <폴더>        설치할 곳. 안 적으면 C:\CharacterStudio
#   -Desktop <폴더>   바로 가기를 둘 곳. 안 적으면 바탕 화면, '없음'이면 만들지 않는다
#   -NoGuide          끝난 뒤 안내 페이지를 열지 않는다(AI나 자동 실행에서 쓴다)
# 다시 돌리면 새 판으로 바꾼다. 사용자가 맞춰 둔 설정(state 폴더)과 직접 넣은 모델은 그대로 둔다.
# 업데이트 세트(files\list.json에 update가 적힌 것)에서는 설치된 곳을 찾아 바뀐 엔진과 설명서만 바꾼다. 캐릭터는 건드리지 않으므로 열쇠를 묻지 않는다.
# 끝나는 값: 0 다 됨, 3 설치는 됐지만 점검에 문제가 있음, 2 설치하지 않음. 1은 쓰지 않는다(파워셸이 스크립트를 열지 못했을 때 스스로 내는 값이다)
param([string]$To = 'C:\CharacterStudio', [string]$Desktop = '', [switch]$NoGuide)
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # PowerShell 7에서 켠 프로그램(AI)이 5.1을 부르면 7의 모듈이 앞에 와서 기본 명령이 없어진다
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Output '[설치하지 않음] 이 PC는 서명이 없는 스크립트와 프로그램을 막도록 되어 있습니다(스마트 앱 컨트롤, 회사나 학교의 정책).'
    Write-Output '  할 일: 이 글을 이 프로그램을 준 사람에게 보내 주세요. 회사나 학교 PC라면 다른 PC에서 쓰세요.'
    exit 2
}
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
$Set = Split-Path -Parent $PSScriptRoot; $Files = Join-Path $Set 'files'
$Help = Join-Path $Files 'model\guide\잘 안 될 때.html'; if (-not (Test-Path -LiteralPath $Help)) { $Help = 'https://github.com/HAN-GISU/character-studio/blob/main/docs/troubleshooting.md' }
function Say($t) { Write-Output $t }
function Stop-Setup($why, $how) { Say ''; Say "[설치하지 않음] $why"; if ($how) { Say "  할 일: $how" }; exit 2 }
function Try-Run($exe, $a, $dir) {
    # 창 없이 돌리고 끝나는 값과 글을 받는다. 윈도우나 백신이 실행을 막으면 -1
    try {
        $i = New-Object Diagnostics.ProcessStartInfo; $i.FileName = $exe; $i.Arguments = $a; $i.WorkingDirectory = $dir; $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true; $i.StandardOutputEncoding = [Text.Encoding]::UTF8; $i.StandardErrorEncoding = [Text.Encoding]::UTF8
        $p = [Diagnostics.Process]::Start($i); $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync(); if (-not $p.WaitForExit(90000)) { try { $p.Kill() } catch {}; return @(-2, '90초 안에 끝나지 않음') }; return @($p.ExitCode, (($o.Result + ' ' + $e.Result) -replace '\s+', ' ').Trim())
    } catch { $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }; return @(-1, $x.Message) }
}
function Get-Hash($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant() }

$list = Join-Path $Files 'list.json'
try { $L = [IO.File]::ReadAllText($list, [Text.Encoding]::UTF8) | ConvertFrom-Json } catch { Stop-Setup '파일 목록(list.json)을 읽을 수 없습니다.' '세트를 다시 받으세요.' }
$Up = [bool]$L.update
$ProgramOnly = $Up -or [bool]$L.engineOnly
$Key = ''
if ($Up) {
    Say '캐릭터 스튜디오를 새 판으로 바꿉니다.'
    Say '  설치한 프로그램과 설명서를 바꿉니다. 설정, 효과음과 캐릭터는 그대로 남습니다.'
} elseif ($ProgramOnly) {
    Say '캐릭터 스튜디오 엔진을 설치합니다. 모델 키는 설치한 엔진 안에서 직접 입력하세요.'
} else {
    Say '캐릭터 스튜디오를 설치합니다.'
    Say "  설치할 곳: $To"
    Say '  하는 일: 파일을 그 폴더에 복사하고 바탕 화면에 바로 가기를 하나 만듭니다. 관리자 권한은 쓰지 않습니다.'
}

# 1. 이 PC에서 돌 수 있는지
$build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuildNumber
if (-not [Environment]::Is64BitOperatingSystem) { Stop-Setup '64비트 윈도우가 아닙니다.' '이 PC에서는 쓸 수 없습니다.' }
if ($build -lt 22000) { Stop-Setup "윈도우 11이 아닙니다(빌드 $build). 이 프로그램은 윈도우 11에서만 확인했고, 윈도우 10에서 제대로 도는지는 확인하지 못했습니다." '설정 → Windows 업데이트에서 윈도우 11로 올린 다음 다시 설치하세요.' }
if (-not (Test-Path -LiteralPath "$env:SystemRoot\System32\mfplat.dll")) { Stop-Setup '윈도우 미디어 기능이 없습니다(N 에디션).' '윈도우 설정에서 "선택적 기능"을 찾아 "미디어 기능 팩"을 추가하고, PC를 다시 시작한 다음 설치하세요.' }
if (-not (Test-Path -LiteralPath $Files)) { Stop-Setup "세트 파일이 없습니다($Files)." '압축 파일을 먼저 모두 풀고, 풀린 폴더 안에서 다시 실행하세요.' }

# 2. 받은 파일이 온전한지
foreach ($n in 'cmd\점검.cmd', 'cmd\지우기.cmd', 'cmd\AI에게 줄 글 복사.cmd') { if (-not (Test-Path -LiteralPath (Join-Path $Files $n))) { Stop-Setup '압축이 제대로 풀리지 않아 한글 이름의 파일이 빠졌습니다.' '탐색기에서 압축 파일을 오른쪽 버튼으로 눌러 "압축 풀기"로 다시 푸세요. unzip 명령은 한글 이름을 깨뜨립니다(AI라면 Expand-Archive를 쓰세요).' } }
if (-not $L.engine -or $L.engine.path -notcontains 'updater.exe') { Stop-Setup '엔진 파일 목록이 불완전합니다.' '압축 파일을 다시 받으세요.' }
foreach ($f in $L.engine) {
    if ($f.path -notmatch '^(?:mediapipe\\)?[A-Za-z0-9_-]+(?:[.][A-Za-z0-9]+)?$') { Stop-Setup '엔진 파일 경로가 잘못되었습니다.' '압축 파일을 다시 받으세요.' }
    $p = Join-Path (Join-Path $Files 'engine') $f.path
    if ($Up -and -not (Test-Path -LiteralPath $p) -and @($L.put) -notcontains $f.path) { continue }      # 업데이트에는 바뀐 파일만 들어 있다. 없는 것은 설치된 파일과 아래에서 맞춰 본다
    if (-not (Test-Path -LiteralPath $p) -or (Get-Hash $p) -ne $f.sha256) { Stop-Setup "받은 파일이 깨졌거나 빠졌습니다: $($f.path)" '세트를 다시 받으세요. 백신이 파일을 지웠다면 백신의 기록을 먼저 확인하세요.' }
}

if (-not $To.Trim()) { $To = 'C:\CharacterStudio' }; if ($To -match '^[A-Za-z]:$') { $To += '\' }
try { $To = [IO.Path]::GetFullPath($To).TrimEnd('\') } catch { Stop-Setup "설치할 곳의 경로가 올바르지 않습니다: $To" 'C:\CharacterStudio처럼 드라이브 이름부터 적으세요.' }
if ($To -match '^[A-Za-z]:$') { $To += '\CharacterStudio' }
function Test-Ours($d) { $j = Join-Path $d 'installed.json'; if (-not (Test-Path -LiteralPath $j)) { return $false }; try { ([IO.File]::ReadAllText($j, [Text.Encoding]::UTF8) | ConvertFrom-Json).product -eq 'CharacterStudio' } catch { $false } }
function Find-Links {
    # 바탕 화면에서 캐릭터 스튜디오를 여는 바로 가기들. 사용자가 이름을 바꿔 두었을 수 있어 가리키는 곳으로 찾는다
    $dk = if ($Desktop -and $Desktop -ne '없음') { $Desktop } else { [Environment]::GetFolderPath('Desktop') }
    if (-not $dk -or -not (Test-Path -LiteralPath $dk)) { return }
    try { $sh = New-Object -ComObject WScript.Shell } catch { return }
    foreach ($x in @(Get-ChildItem -LiteralPath $dk -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) { try { $t = "$($sh.CreateShortcut($x.FullName).TargetPath)"; if ($t -like '*\engine.exe') { $d = Split-Path -Parent $t; if (Test-Ours $d) { [pscustomobject]@{ file = $x.FullName; folder = $d } } } } catch {} }
}
# 설치할 곳을 안 적었으면, 쓰던 바로 가기가 가리키는 설치를 먼저 본다. 그래야 다른 폴더에 설치해 쓰던 사람의 설정이 이어진다
$named = $PSBoundParameters.ContainsKey('To')
if (-not $named) {
    $candidates = @(Find-Links | ForEach-Object { $_.folder })
    # 예전 설치가 기본 폴더나 사용자 폴더에 남아 있을 수도 있다.
    foreach ($d in @($To, (Join-Path $To 'CharacterStudio'), (Join-Path $env:USERPROFILE 'CharacterStudio'))) {
        if (Test-Ours $d) { $candidates += $d }
    }
    $use = @($candidates | Sort-Object -Unique)
    if ($use.Count -eq 1) { if ($use[0] -ine $To) { Say "  쓰던 자리에 설치합니다: $($use[0])" }; $To = $use[0] }
    elseif ($use.Count -gt 1) { Stop-Setup "캐릭터 스튜디오가 여러 폴더에 설치되어 있습니다: $($use -join ', ')" '쓰던 바로 가기에서 파일 위치 열기로 폴더를 확인한 다음 그 폴더를 -To로 지정하세요.' }
}
if ($Up) {
    $cand = @($To, (Join-Path $To 'CharacterStudio')); if (-not $named) { $cand += Join-Path $env:USERPROFILE 'CharacterStudio' }
    $found = @($cand | Where-Object { $_ -and (Test-Ours $_) })[0]
    if (-not $found) { Stop-Setup '설치된 캐릭터 스튜디오를 찾지 못했습니다. 이 파일은 이미 설치한 PC를 새 판으로 바꾸는 것입니다.' '처음 설치하는 PC라면 처음 받은 글대로 설치하세요. 다른 폴더에 설치했다면 그 폴더를 -To로 지정하세요.' }
    $To = $found; Say "  설치된 곳: $To"
}
# 같은 폴더에 두 설치가 함께 돌지 않게 한다(두 번 눌렀을 때)
$once = New-Object Threading.Mutex $false, "Local\CharacterStudio-$($To.ToLowerInvariant().GetHashCode())"
try { $mine1 = $once.WaitOne(0) } catch { $mine1 = $true }      # 앞의 설치가 끊긴 채 끝났으면 이어받는다
if (-not $mine1) { Stop-Setup '같은 폴더에 설치가 이미 돌고 있습니다.' '먼저 연 설치 창이 끝날 때까지 기다리세요.' }
# 3. 폴더 정하기. 다른 파일이 있는 폴더면 그 안에 CharacterStudio를 새로 만든다. C 드라이브 바로 아래에 만들 수 없는 PC면 사용자 폴더에 만든다
function Test-Used($d) { (Test-Path -LiteralPath $d) -and @(Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '.설치중*' -and $_.Name -notlike '쓰기시험*' }).Count -gt 0 -and -not (Test-Ours $d) }
if (Test-Used $To) { $in = Join-Path $To 'CharacterStudio'; if (Test-Used $in) { Stop-Setup "$To 에 이미 다른 파일이 있습니다." '비어 있는 새 폴더를 -To로 지정하세요.' }; Say "  $To 에 다른 파일이 있어 $in 에 설치합니다."; $To = $in }
function New-Target($d) { try { New-Item -ItemType Directory -Force -Path $d | Out-Null; $t = Join-Path $d "쓰기시험-$PID.tmp"; [IO.File]::WriteAllText($t, 'x'); Remove-Item -LiteralPath $t -Force; $true } catch { $false } }
if (-not (New-Target $To)) {
    if (Test-Ours $To) {
        Stop-Setup "설치된 폴더에 쓸 수 없습니다: $To" '기존 설정을 유지하려고 설치를 중지했습니다. 쓰던 폴더에 파일을 저장할 수 있는지 확인한 후 다시 실행하세요.'
    }
    if ($Up) { Stop-Setup "설치된 폴더에 쓸 수 없습니다: $To" '업데이트.cmd를 탐색기에서 직접 두 번 누르세요. AI가 돌리고 있다면 AI의 샌드박스가 막은 것일 수 있습니다.' }
    $other = Join-Path $env:USERPROFILE 'CharacterStudio'
    if ($To -ieq 'C:\CharacterStudio' -and -not (Test-Used $other) -and (New-Target $other)) { Say "  $To 에 쓸 수 없어 $other 에 설치합니다."; $To = $other } else { Stop-Setup "$To 에 파일을 만들 수 없습니다." '다른 폴더를 -To로 지정하세요.' }
}
$free = try { (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($To))).AvailableFreeSpace } catch { [long]::MaxValue }
if ($free -lt $(if ($ProgramOnly) { 200MB } else { 1GB })) { Stop-Setup "$([IO.Path]::GetPathRoot($To)) 드라이브의 빈 자리가 모자랍니다($([math]::Round($free / 1MB))MB 남음)." $(if ($ProgramOnly) { '200MB 넘게 비우고 다시 하세요.' } else { '1GB 넘게 비우거나, 다른 드라이브의 폴더를 -To로 지정하세요.' }) }
# 4. 켜져 있으면 닫아야 한다
$run = @(Get-Process -Name engine, tracker, updater -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -and $_.Path.StartsWith($To + '\', [StringComparison]::OrdinalIgnoreCase) } catch { $false } })
if ($run.Count) { Stop-Setup '캐릭터 스튜디오가 켜져 있습니다.' '방송을 끝내고 창을 닫은 다음 다시 실행하세요.' }
$updates = Join-Path $To 'updates'
if (Test-Path -LiteralPath $updates) {
    $dir = Get-Item -LiteralPath $updates -Force
    if (-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Stop-Setup '업데이트 폴더가 다른 곳을 가리킵니다.' '설치 위치를 확인하세요.'
    }
    $guard = Join-Path $updates 'lock'
    if (Test-Path -LiteralPath $guard) {
        try {
            if ((Get-Item -LiteralPath $guard -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw }
            [IO.File]::Open($guard, 'Open', 'ReadWrite', 'None').Close()
        } catch { Stop-Setup '엔진에서 업데이트 중입니다.' '작업이 끝난 뒤 다시 시도하세요.' }
    }
    if (Test-Path -LiteralPath (Join-Path $updates 'transaction')) {
        Stop-Setup '복구할 업데이트가 남았습니다.' '기존 engine.exe를 한 번 켜고 업데이트 확인이 끝난 뒤 닫고 다시 시도하세요.'
    }
}
# 앞서 끊긴 설치의 임시 폴더는 지울 수 있으면 지운다. 잠겨 있어도 이번 것은 다른 이름이라 막히지 않는다
Get-ChildItem -LiteralPath $To -Directory -Force -Filter '.설치중*' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
$Work = Join-Path $To ".설치중-$PID"; New-Item -ItemType Directory -Force -Path $Work | Out-Null

try {
    # 5. 모델 꺼내기
    $M = Join-Path $Files 'model'; $pack = Join-Path $Files 'model.pack'
    if (-not $ProgramOnly -and -not (Test-Path -LiteralPath $M) -and (Test-Path -LiteralPath $pack)) {
        if ([Console]::IsInputRedirected) {
            $Key = [Console]::ReadLine()
        } elseif ([Environment]::UserInteractive) {
            Say '  오프라인 전체 설치본입니다. 키를 다른 사람이나 AI에게 보내지 마세요.'
            for ($i = 0; $i -lt 5; $i++) {
                $masked = Read-Host '  모델 키를 입력하세요' -AsSecureString
                try { $Key = [Net.NetworkCredential]::new('', $masked).Password } finally { $masked.Dispose() }
                if (($Key.ToUpperInvariant() -replace '[^0-9A-Z]', '').Length -eq 25) { break }
                $Key = ''; Say '  키는 글자와 숫자 25자입니다. 처음부터 끝까지 다시 복사해 주세요.'
            }
        }
        if (-not $Key) { Stop-Setup '모델이 잠겨 있는데 열쇠가 없습니다.' 'CharacterStudio-Engine.zip으로 먼저 설치하고 모델 키는 엔진에 직접 입력하세요.' }
        Say '  모델을 여는 중입니다.'
        $pw = [Text.Encoding]::ASCII.GetBytes(($Key.ToUpperInvariant() -replace '[^0-9A-Z]', ''))
        $Key = $null
        $in = [IO.File]::OpenRead($pack)
        try {
            $h = New-Object byte[] 73; if ($in.Read($h, 0, 73) -ne 73 -or [Text.Encoding]::ASCII.GetString($h, 0, 5) -ne 'CSPK2') { Stop-Setup '모델 파일의 형식이 다릅니다.' '세트를 다시 받으세요.' }
            $salt = [byte[]]$h[5..20]; $iv = [byte[]]$h[21..36]; $iter = [BitConverter]::ToInt32($h, 37); $mac = [BitConverter]::ToString($h, 41, 32)
            $kdf = New-Object Security.Cryptography.Rfc2898DeriveBytes $pw, $salt, $iter, ([Security.Cryptography.HashAlgorithmName]::SHA256); $k = $kdf.GetBytes(64)
            $hm = New-Object Security.Cryptography.HMACSHA256 (, [byte[]]$k[32..63]); [void]$hm.TransformBlock($h, 0, 41, $null, 0)      # 앞머리(소금, IV, 반복 수)까지 확인한다
            $buf = New-Object byte[] 1048576; while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { [void]$hm.TransformBlock($buf, 0, $n, $null, 0) }; [void]$hm.TransformFinalBlock($buf, 0, 0); $got = [BitConverter]::ToString($hm.Hash)
            if ($got -ne $mac) { Stop-Setup '모델 열쇠가 맞지 않습니다.' '받은 글의 열쇠를 처음부터 끝까지 복사해 다시 실행하세요. 또 그러면 준 사람에게 열쇠를 확인하세요.' }
            $in.Position = 73; $aes = [Security.Cryptography.Aes]::Create(); $aes.Key = [byte[]]$k[0..31]; $aes.IV = $iv
            $zip = Join-Path $Work 'model.zip'; $o = [IO.File]::Create($zip); $cs = New-Object Security.Cryptography.CryptoStream $in, $aes.CreateDecryptor(), ([Security.Cryptography.CryptoStreamMode]::Read)
            try { $cs.CopyTo($o, 1048576) } finally { $o.Dispose(); $cs.Dispose() }
        } finally { $in.Dispose(); [Array]::Clear($pw, 0, $pw.Length) }
        $M = Join-Path $Work 'model'; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($zip, $M); Remove-Item -LiteralPath $zip -Force
    }
    $again = 'CharacterStudio-Engine.zip의 압축을 모두 풀고 기존 폴더에 설치하세요. 설정은 남습니다.'
    $mark = Join-Path $To 'installed.json'
    $old = if (Test-Ours $To) { [IO.File]::ReadAllText($mark, [Text.Encoding]::UTF8) | ConvertFrom-Json }
    if ($ProgramOnly) {
        # 모델과 그 설치 기록은 읽어 온 값 그대로 둔다. 신규 설치에는 아직 모델이 없다.
        $P = [pscustomobject]@{ version = "$($old.model)"; models = @(); files = @(); shortcut = '캐릭터 스튜디오' }
        foreach ($f in $L.engine) { if (-not (Test-Path -LiteralPath (Join-Path (Join-Path $Files 'engine') $f.path))) { $q = Join-Path $To $f.path; if (-not (Test-Path -LiteralPath $q) -or (Get-Hash $q) -ne $f.sha256) { Stop-Setup "설치된 파일이 이 업데이트와 맞지 않습니다: $($f.path)" $again } } }
    } else {
        if (-not (Test-Path -LiteralPath $M)) { Stop-Setup '모델 파일이 없습니다.' '세트를 다시 받으세요.' }
        $P = [IO.File]::ReadAllText((Join-Path $M 'pack.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
    }

    # 목록(pack.json)에 적힌 그림, 모델 자료, 안내 페이지만 쓴다. 다른 종류나 설치 폴더 밖을 가리키는 이름이 적혀 있으면 멈추고, 목록에 없는 파일은 복사하지 않는다
    foreach ($n in @($P.shortcut) + @($P.models | ForEach-Object { $_.name; $_.folder })) { if ("$n" -notmatch '^[^\\/:*?"<>|\r\n]+$' -or "$n" -match '^[. ]|[. ]$') { Stop-Setup "모델 꾸러미에 쓸 수 없는 이름이 있습니다: $n" '설치하지 말고, 이 글을 이 프로그램을 준 사람에게 보내 주세요.' } }
    foreach ($f in $P.files) { if ('.png', '.json', '.bin', '.html', '.css', '.ico' -notcontains [IO.Path]::GetExtension($f.path) -or $f.path -notmatch '^\w+\\[^\\/:*?"<>|]+$') { Stop-Setup "모델 꾸러미에 쓰지 않는 종류의 파일이 있습니다: $($f.path)" '설치하지 말고, 이 글을 이 프로그램을 준 사람에게 보내 주세요.' } }
    if (-not $ProgramOnly) { foreach ($f in $P.files) { $q = Join-Path $M $f.path; if (-not (Test-Path -LiteralPath $q) -or (Get-Hash $q) -ne $f.sha256) { Stop-Setup "받은 파일이 깨졌거나 빠졌습니다: $($f.path)" '다시 받아서 설치하세요.' } } }

    # 6. 모델을 새 폴더에 다 만들고 검사한다. 여기까지는 쓰던 엔진과 모델을 건드리지 않는다
    if (-not $ProgramOnly) {
        $cd = Join-Path $Work '검사'
        New-Item -ItemType Directory -Force -Path $cd | Out-Null
        foreach ($n in 'dvcheck.exe', 'defaults.json') {
            Copy-Item -LiteralPath (Join-Path (Join-Path $Files 'engine') $n) -Destination $cd
            Unblock-File -LiteralPath (Join-Path $cd $n) -ErrorAction SilentlyContinue
        }
    }
    foreach ($v in $P.models) {
        $new = Join-Path $Work $v.name
        New-Item -ItemType Directory -Force -Path $new | Out-Null
        foreach ($s in 'common', $v.folder) {
            foreach ($f in $P.files) {
                if ((Split-Path -Parent $f.path) -ieq $s) { Copy-Item -LiteralPath (Join-Path $M $f.path) -Destination (Join-Path $new (Split-Path -Leaf $f.path)) -Force }
            }
        }
        $r = Try-Run (Join-Path $cd 'dvcheck.exe') ('validate "' + $new + '"') $cd
        if ($r[0] -eq -1) { Stop-Setup "윈도우나 백신이 이 프로그램의 실행을 막았습니다: $($r[1])" "유료 서명이 없는 프로그램이라 스마트 앱 컨트롤이나 백신이 막을 수 있습니다. 보안 기능을 끌지는 PC 주인이 정합니다. 잘 모르겠으면 이 글을 이 프로그램을 준 사람에게 보내 주세요. 자세한 설명은 아래 주소의 '프로그램이 막힐 때'에 있습니다.`r`n  $Help" }
        if ($r[0] -eq -2 -or $r[0] -lt -1000) { Stop-Setup "검사 프로그램이 제대로 돌지 않았습니다(값 $($r[0])). $($r[1])" 'PC를 다시 시작하고 Windows 업데이트를 한 다음 다시 설치하세요. 또 그러면 이 글을 이 프로그램을 준 사람에게 보내 주세요.' }
        if ($r[0] -ne 0) { Stop-Setup "모델 '$($v.name)'이 검사를 통과하지 못했습니다: $($r[1])" $(if ($Up) { $again } else { '세트를 다시 받으세요.' }) }
    }

    # 7. 엔진 놓기. 목록에 있는 파일만 바꾸고 state(설정)와 sounds(효과음)는 건드리지 않는다
    $put = @($L.engine | Where-Object { Test-Path -LiteralPath (Join-Path (Join-Path $Files 'engine') $_.path) })      # 업데이트에서는 들어 있는 것만
    foreach ($f in $put) { $d = Join-Path $To $f.path; if (Test-Path -LiteralPath $d) { try { [IO.File]::Open($d, 'Open', 'ReadWrite', 'None').Close() } catch { Stop-Setup "$($f.path) 파일을 다른 프로그램이 쓰고 있어 바꾸지 못했습니다." '캐릭터 스튜디오와, 가상 카메라를 쓰는 프로그램(디스코드, OBS, 화상 통화)을 닫고 다시 설치하세요.' } } }
    $mark = Join-Path $To 'installed.json'; if (-not (Test-Path -LiteralPath $mark)) { [IO.File]::WriteAllText($mark, (([ordered]@{ product = 'CharacterStudio'; version = ''; folder = $To; shortcut = ''; models = @($P.models | ForEach-Object { $_.name }); files = @($L.engine | ForEach-Object { $_.path }) }) | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding $false)) }
    foreach ($f in $put) {
        $d = Join-Path $To $f.path; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $d) | Out-Null
        Copy-Item -LiteralPath (Join-Path (Join-Path $Files 'engine') $f.path) -Destination $d -Force
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $To 'sounds'), (Join-Path $To 'models'), (Join-Path $To 'scripts') | Out-Null
    Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.ps1' | ForEach-Object { if ($_.DirectoryName -ine (Join-Path $To 'scripts')) { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $To 'scripts') -Force } }
    Copy-Item -LiteralPath $list -Destination (Join-Path $To 'scripts\list.json') -Force
    foreach ($n in 'files\cmd\점검.cmd', 'files\cmd\지우기.cmd', 'files\cmd\AI에게 줄 글 복사.cmd', 'files\cmd\사용법.md', 'AGENTS.md', 'CLAUDE.md', 'LICENSES.md') { $s = Join-Path $Set $n; if ((Test-Path -LiteralPath $s) -and $Set -ine $To) { Copy-Item -LiteralPath $s -Destination $To -Force } }
    $s = Join-Path $Set 'docs'; $d = Join-Path $To 'docs'; if ((Test-Path -LiteralPath $s) -and $Set -ine $To) { New-Item -ItemType Directory -Force -Path $d | Out-Null; Get-ChildItem -LiteralPath $s -Force | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $d -Recurse -Force } }
    New-Item -ItemType Directory -Force -Path (Join-Path $To 'guide') | Out-Null
    foreach ($f in $P.files) {
        if ((Split-Path -Parent $f.path) -ieq 'guide') { Copy-Item -LiteralPath (Join-Path $M $f.path) -Destination (Join-Path $To $f.path) -Force }
    }

    # 설명서에는 처음 값(C:\CharacterStudio)이 적혀 있다. 다른 곳에 설치했으면 그 경로로 바꾼다
    if ($To -ine 'C:\CharacterStudio') {
        # 우리가 놓은 글만 고친다. 사용자가 이 폴더에 넣어 둔 글은 건드리지 않는다
        $texts = @('AGENTS.md', 'CLAUDE.md', 'LICENSES.md', '사용법.md') + @(Get-ChildItem -LiteralPath (Join-Path $Set 'docs') -Filter '*.md' -File -ErrorAction SilentlyContinue | ForEach-Object { "docs\$($_.Name)" }) + @($P.files | Where-Object { $_.path -like 'guide\*.html' } | ForEach-Object { $_.path })
        $texts | ForEach-Object { Join-Path $To $_ } | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Get-Item -LiteralPath $_ } | ForEach-Object {
            $s = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8); if ($s.Contains('C:\CharacterStudio')) { [IO.File]::WriteAllText($_.FullName, $s.Replace('C:\CharacterStudio', $To), (New-Object Text.UTF8Encoding $false)) }
        }
    }

    # 8. 모델 놓기. 폴더 이름만 바꾼다. 다른 프로그램이 파일을 열고 있으면 몇 번 기다렸다가, 그래도 안 되면 쓰던 것을 제자리로 돌린다
    function Move-Folder($a, $b) { for ($i = 0; ; $i++) { try { [IO.Directory]::Move($a, $b); return } catch { if ($i -ge 6) { throw }; Start-Sleep -Milliseconds 700 } } }
    if (-not $ProgramOnly) { foreach ($v in $P.models) {
        $new = Join-Path $Work $v.name; $dst = Join-Path (Join-Path $To 'models') $v.name; $previous = Join-Path $Work ($v.name + '.옛것'); $had = Test-Path -LiteralPath $dst
        try { if ($had) { Move-Folder $dst $previous } } catch { Stop-Setup "'$($v.name)' 폴더를 다른 프로그램이 열고 있어 바꾸지 못했습니다. 쓰던 캐릭터는 그대로 있습니다." "$dst 안의 파일을 연 프로그램(그림 보기, 압축, 백업 같은 것)을 닫고 다시 설치하세요." }
        try { Move-Folder $new $dst } catch { if ($had) { Move-Folder $previous $dst }; throw }
    }
    Copy-Item -LiteralPath (Join-Path $M 'pack.json') -Destination (Join-Path $To 'scripts\models.json') -Force
    }

    # 9. 인터넷에서 받은 표시를 우리가 놓은 파일에서만 지운다. 안 지우면 켤 때마다 확인창이 뜬다
    $mine = @($L.engine | ForEach-Object { $_.path }) + @('scripts\check.ps1', 'scripts\copy-for-ai.ps1', 'scripts\install.ps1', 'scripts\uninstall.ps1', 'scripts\list.json', 'docs') + @(if (-not $ProgramOnly) { 'scripts\models.json' }) + @($P.files | Where-Object { $_.path -like 'guide\*' } | ForEach-Object { $_.path }) + @($P.models | ForEach-Object { "models\$($_.name)" }) + @('점검.cmd', '지우기.cmd', 'AI에게 줄 글 복사.cmd', '사용법.md', 'AGENTS.md', 'CLAUDE.md', 'LICENSES.md')
    foreach ($n in $mine) { $q = Join-Path $To $n; if (Test-Path -LiteralPath $q -PathType Container) { Get-ChildItem -LiteralPath $q -Recurse -File -Force | Unblock-File -ErrorAction SilentlyContinue } elseif (Test-Path -LiteralPath $q) { Unblock-File -LiteralPath $q -ErrorAction SilentlyContinue } }

    # 10. 바로 가기. 설치 폴더에 하나, 바탕 화면에 하나 만든다. 빈 바로 가기를 놓고 윈도우 셸로 채운다(어떤 글자가 든 경로도 된다). 그것이 막힌 PC에서는 흔한 방법으로 만든다
    function New-Link($file, $exe, $arg, $dir, $ico) {
        try {
            $b = New-Object byte[] 80; $b[0] = 0x4C; $b[4] = 1; $b[5] = 0x14; $b[6] = 2; $b[12] = 0xC0; $b[19] = 0x46; $b[20] = 0x80; $b[60] = 1; [IO.File]::WriteAllBytes($file, $b)
            $k = (New-Object -ComObject Shell.Application).Namespace((Split-Path -Parent $file)).ParseName((Split-Path -Leaf $file)).GetLink; $k.Path = $exe; $k.Arguments = $arg; $k.WorkingDirectory = $dir; $k.Description = '캐릭터 스튜디오를 켭니다'; if ($ico) { $k.SetIconLocation($ico, 0) }; $k.Save($file)
        } catch {
            try { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue; $w = (New-Object -ComObject WScript.Shell).CreateShortcut($file); $w.TargetPath = $exe; $w.Arguments = $arg; $w.WorkingDirectory = $dir; if ($ico) { $w.IconLocation = "$ico,0" }; $w.Save() } catch { return $false }
        }
        return ((Test-Path -LiteralPath $file) -and (Get-Item -LiteralPath $file).Length -gt 80)
    }
    $main = @($P.models | Where-Object { $_.main })[0]
    if (-not $main) { $main = [pscustomobject]@{ name = "$($old.main)" } }
    $lnk = ''; $name = "$($P.shortcut).lnk"
    $exe = Join-Path $To 'engine.exe'
    if ($old -and $old.version) {
        if ($old.link) { $name = $old.link }
        $k = @(Find-Links | Where-Object { $_.folder -ieq $To })[0]
        $lnk = if ($k) { $k.file } else { "$($old.shortcut)" }
        # 설치 프로그램이 만들었던 모델 인자만 해제한다. 사용자가 붙인 옵션과 별도 바로 가기는 유지한다.
        if ($name -match '^[^\\/:*?"<>|]+\.lnk$') {
            $links = @(Join-Path $To $name)
            if ($k -and $lnk -and $Desktop -ne '없음' -and (Split-Path -Leaf $lnk) -ieq $name) { $links += $lnk }
            foreach ($path in $links) {
                if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
                try {
                    $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($path)
                    if ($sc.TargetPath -ine $exe) { continue }
                    foreach ($v in $old.models) {
                        if ($v -and $sc.Arguments -ieq ('"' + (Join-Path (Join-Path $To 'models') $v) + '"')) {
                            $sc.Arguments = ''; $sc.Save(); break
                        }
                    }
                } catch { Say "  기존 바로 가기를 그대로 두었습니다. 새 모델을 고르려면 $exe 를 여세요." }
            }
        }
    } else {
    if ($Desktop -ne '없음' -and -not $Desktop) { $Desktop = [Environment]::GetFolderPath('Desktop'); if (-not $Desktop) { $Desktop = '없음'; Say "  바탕 화면의 자리를 알 수 없어 바로 가기를 만들지 않았습니다. $To 폴더의 '$($P.shortcut)'을 쓰세요." } }
    $ico = Join-Path $To 'guide\icon.ico'; if (-not (Test-Path -LiteralPath $ico)) { $ico = '' }
    $arg = ''
    $here = New-Link (Join-Path $To $name) $exe $arg $To $ico; $how = if ($here) { "$To 폴더의 '$($P.shortcut)'을 바탕 화면으로 복사해 쓰세요." } else { "$To 폴더의 engine.exe를 켜고 캐릭터를 고르세요." }
    if ($Desktop -ne '없음') {
        $lnk = Join-Path $Desktop $name
        if (New-Link $lnk $exe $arg $To $ico) { Say "  바로 가기: $lnk" } else { $lnk = ''; Say "  바탕 화면에 바로 가기를 만들지 못했습니다. $how" }
    }
    }
    $info = [ordered]@{}
    if ($old) {
        foreach ($field in $old.PSObject.Properties) { $info[$field.Name] = $field.Value }
    }
    $info.product = 'CharacterStudio'
    $info.version = $L.version
    $info.engineVersion = $L.engineVersion
    $info.folder = $To
    $info.link = $name
    $info.shortcut = $lnk
    $info.files = @($L.engine | ForEach-Object { $_.path })
    $info.installed = Get-Date -Format 'yyyy-MM-dd HH:mm'
    if (-not $ProgramOnly -or -not $old.version) {
        $info.model = $P.version
        $info.main = $main.name
        $info.models = @($P.models | ForEach-Object { $_.name })
        $info.previousModels = @((@($old.previousModels) + @($old.models)) | Where-Object { $_ -and $info.models -notcontains $_ } | Select-Object -Unique)
        $info.how = if ($ProgramOnly) { '엔진만' } elseif (Test-Path -LiteralPath (Join-Path $Files 'model.pack')) { '인터넷에서 받아' } else { '압축 파일로' }
    }
    [IO.File]::WriteAllText($mark, ($info | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
} catch {
    Stop-Setup "설치하다가 오류가 났습니다: $($_.Exception.Message)" '잠시 뒤 다시 실행하세요. 또 그러면 이 글을 AI나 이 프로그램을 준 사람에게 보여 주세요.'
} finally {
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
    if ((Test-Path -LiteralPath $To) -and -not (Get-ChildItem -LiteralPath $To -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $To -Force -ErrorAction SilentlyContinue }
}

Say ''
if ($ProgramOnly) {
    if ($old.version) { Say "새 판으로 바꿨습니다. 엔진 $($L.version). 기존 캐릭터와 설정은 남았습니다." }
    else { Say "엔진 $($L.version)을 설치했습니다. 모델은 엔진에서 추가할 수 있습니다." }
    foreach ($x in $L.news) { Say "  - $x" }
} else { Say "설치했습니다. 엔진 $($L.version), 캐릭터 $($P.version)" }
Say '이어서 점검합니다. 20초쯤 걸립니다. 창을 닫지 마세요.'; Say ''
& (Join-Path $To 'scripts\check.ps1') -Folder $To; $bad = $LASTEXITCODE
Say ''
$page = '처음 켜기.html'
if ($ProgramOnly) {
    $page = ''
    if ($bad) { Say '엔진 설치는 끝났습니다. [문제] 줄을 확인하세요.' }
    Say "설치한 $To 폴더의 engine.exe를 켜세요. 모델은 업데이트 화면에서 받은 키로 추가합니다."
} elseif ($bad) {
    $page = '잘 안 될 때.html'
    Say "$(if ($Up) { '바꾸기는' } else { '설치는' }) 됐지만 문제가 남았습니다. 위의 [문제] 줄에 적힌 할 일을 한 다음, $To 폴더의 '점검'을 누르세요."
    Say "'문제 0개'가 나오면 바탕 화면의 '$($P.shortcut)'을 켜면 됩니다."
} else {
    if ($old -and $old.version) {
        Say "쓰던 바로 가기나 $To 폴더의 engine.exe를 켜세요. 이전 모델 설정을 가져올 수 있습니다."
        Say "시작 탭의 '떨림과 움직임'에서 앞뒤 이동, 좌우 이동, 상하 이동을 따로 끌 수 있습니다."
    } else {
    Say '다음에 할 일 (그림 설명의 빨간 번호와 같습니다)'
    Say "     바탕 화면의 '$($P.shortcut)'을 켭니다."
    Say "  1. '카메라 시작'을 누릅니다.  2. '립싱크 켜기'를 누릅니다.  3. '정면 보고 맞추기'를 누르고 카메라를 봅니다."
    Say "  4. '방송' 탭을 엽니다.  5. '게임 창 고르기'로 게임을 고릅니다.  6. '상반신 오른쪽'을 누릅니다.  7. '게임 소리도 함께 보내기'를 켭니다."
    Say "  8. 디스코드에서 화면 공유 → 애플리케이션 → '캐릭터 방송'을 고르고, 소리 공유를 켜고 시작합니다.  9. '디스코드에 이어졌습니다'가 나오면 됐습니다."
    }
}
Say "막히면: $To 폴더의 'AI에게 줄 글 복사'를 누르고, 쓰는 AI의 대화창에 Ctrl+V로 붙여 넣으세요. 설명서와 이 PC의 점검 결과가 담깁니다."
$g = Join-Path $To "guide\$page"; if ($page -and (Test-Path -LiteralPath $g)) { Say "그림으로 보기: $g"; if (-not $NoGuide) { Start-Process -FilePath $g } }
exit $(if ($bad) { 3 } else { 0 })
