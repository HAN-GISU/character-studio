# 캐릭터 스튜디오 지우기. 설치가 놓은 파일과 바로 가기만 지운다. 직접 넣은 캐릭터와 효과음은 남긴다.
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\uninstall.ps1 [-Yes] [-KeepSettings]
#   -Yes            묻지 않는다
#   -KeepSettings   맞춰 둔 얼굴과 설정(state 폴더)은 남긴다
param([string]$Folder = '', [switch]$Yes, [switch]$KeepSettings)
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # PowerShell 7에서 켠 프로그램(AI)이 5.1을 부르면 7의 모듈이 앞에 와서 기본 명령이 없어진다
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Output '[문제] 이 PC는 서명이 없는 스크립트를 막도록 되어 있어 지울 수 없습니다. 회사나 학교 PC라면 다른 PC에서 쓰세요.'; exit 2 }
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
if (-not $Folder) { $Folder = Split-Path -Parent $PSScriptRoot }
$Folder = [IO.Path]::GetFullPath($Folder).TrimEnd('\'); $ij = Join-Path $Folder 'installed.json'
if (-not (Test-Path -LiteralPath $ij)) { Write-Output "[지우지 않음] $Folder 는 설치 프로그램이 만든 폴더가 아닙니다."; exit 2 }
$I = [IO.File]::ReadAllText($ij, [Text.Encoding]::UTF8) | ConvertFrom-Json
if ($I.product -ne 'CharacterStudio' -or $I.folder.TrimEnd('\') -ine $Folder) { Write-Output "[지우지 않음] 설치 기록의 폴더($($I.folder))와 다릅니다."; exit 2 }
if (@(Get-Process engine, tracker, updater -ErrorAction SilentlyContinue | Where-Object { try { $_.Path.StartsWith("$Folder\", [StringComparison]::OrdinalIgnoreCase) } catch { $false } }).Count) { Write-Output '[지우지 않음] 캐릭터 스튜디오가 켜져 있습니다. 창을 닫고 다시 하세요.'; exit 2 }
# 실행 중인 도우미와 이전 설치 복구용 사본은 지우지 않는다.
$updates = Join-Path $Folder 'updates'
$cleanup = @()
if (Test-Path -LiteralPath $updates) {
    $dir = Get-Item -LiteralPath $updates -Force
    if (-not $dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Write-Output '[지우지 않음] 업데이트 폴더가 다른 곳을 가리킵니다. 설치 위치를 확인하세요.'; exit 2
    }
    $guard = Join-Path $updates 'lock'
    if (Test-Path -LiteralPath $guard) {
        try {
            if ((Get-Item -LiteralPath $guard -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw }
            [IO.File]::Open($guard, 'Open', 'ReadWrite', 'None').Close()
        } catch { Write-Output '[지우지 않음] 업데이트 중입니다. 작업이 끝난 뒤 다시 시도하세요.'; exit 2 }
    }
    if (Test-Path -LiteralPath (Join-Path $updates 'transaction')) {
        Write-Output '[지우지 않음] 복구할 업데이트가 남았습니다. engine.exe를 한 번 켜고 업데이트 확인이 끝난 뒤 닫고 다시 시도하세요.'; exit 2
    }
    foreach ($file in Get-ChildItem -LiteralPath $updates -File -Force) {
        if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($file.Name -in 'verified.json','history.json','model-key.dpapi','lock','error.txt') {
            $cleanup += $file.FullName
        } elseif ($file.Name -match '^[0-9a-f]{64}\.exe$' -and (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ieq $file.BaseName) {
            $cleanup += $file.FullName
        }
    }
}
if ((Test-Path -LiteralPath (Join-Path $Folder 'state\virtual-speaker.txt')) -and @(Get-PnpDevice -InstanceId 'ROOT\STEAMSTREAMINGSPEAKERS\*' -PresentOnly -ErrorAction SilentlyContinue).Count) { Write-Output '[지우지 않음] 엔진에서 설치한 가상 스피커가 남아 있습니다. 먼저 캐릭터 스튜디오를 켜고, 방송 탭에서 게임 소리도 함께 보내기를 켠 다음 게임 소리 자세히 → 가상 스피커 지우기를 누르고 다시 하세요.'; exit 2 }
if (Test-Path 'HKLM:\SOFTWARE\Classes\CLSID\{029DA15C-8591-46ED-B45A-816806FA60DC}') { Write-Output '[알림] 가상 카메라가 등록되어 있습니다. docs\engine-manual.md의 "등록 되돌리기"로 지울 수 있습니다. 이 스크립트는 건드리지 않습니다.' }
$list = Join-Path $Folder 'scripts\list.json'; $eng = @($I.files); if (-not $eng.Count -and (Test-Path -LiteralPath $list)) { $eng = @(([IO.File]::ReadAllText($list, [Text.Encoding]::UTF8) | ConvertFrom-Json).engine | ForEach-Object { $_.path }) }
$own = @($eng | Where-Object { $_ }) + @($I.models | Where-Object { $_ } | ForEach-Object { "models\$_" }) + @('docs', 'guide', 'cache', '점검 결과', '점검.cmd', '지우기.cmd', 'AI에게 줄 글 복사.cmd', '사용법.md', 'AGENTS.md', 'CLAUDE.md', 'LICENSES.md')
if ($I.link) { $own += $I.link }
$own += @(Get-ChildItem -LiteralPath $Folder -Directory -Force -Filter '.설치중*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
if (-not $KeepSettings) { $own += 'state' }
# 기록(installed.json)이 꾸며졌거나 깨졌을 때 밖의 것을 지우지 않는다
function Inside($n) { try { $q = [IO.Path]::GetFullPath((Join-Path $Folder $n)); $q.StartsWith("$Folder\", [StringComparison]::OrdinalIgnoreCase) -and $q.Length -gt $Folder.Length + 1 -and $q -ine (Join-Path $Folder 'models') -and $q -ine (Join-Path $Folder 'sounds') } catch { $false } }
$odd = @($own | Where-Object { $_ -match '(^|[\\/])\.\.?([\\/]|$)' -or -not (Inside $_) }) + @($I.models | Where-Object { $_ -match '[\\/:]' })
if ($odd) { Write-Output "[지우지 않음] 설치 기록에 이상한 경로가 있습니다: $($odd -join ', '). 이 글을 이 프로그램을 준 사람에게 보여 주세요."; exit 2 }
if ($I.shortcut -and $I.shortcut -notlike '*.lnk') { $I.shortcut = '' }
Write-Output "지울 것: $Folder 의 프로그램과 캐릭터$(if ($KeepSettings) { ' (맞춰 둔 설정은 남김)' } else { ', 맞춰 둔 설정' })$(if ($I.shortcut) { ", 바로 가기 $($I.shortcut)" })"
Write-Output '업데이트 기록과 저장된 모델 키는 설정을 남겨도 지웁니다. 이전 버전 모델과 직접 추가한 모델, 효과음은 남깁니다.'
if (-not $Yes) { if ((Read-Host '지우려면 예 라고 적고 Enter를 누르세요') -ne '예') { Write-Output '그만두었습니다.'; exit 2 } }
foreach ($item in $cleanup) { Remove-Item -LiteralPath $item -Force }
if ($I.shortcut -and (Test-Path -LiteralPath $I.shortcut)) { Remove-Item -LiteralPath $I.shortcut -Force }
foreach ($n in $own) { $p = Join-Path $Folder $n; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force } }
Set-Location ([IO.Path]::GetTempPath()); $sc = Join-Path $Folder 'scripts'; foreach ($n in 'install.ps1', 'check.ps1', 'uninstall.ps1', 'copy-for-ai.ps1', 'list.json', 'models.json') { Remove-Item -LiteralPath (Join-Path $sc $n) -Force -ErrorAction SilentlyContinue }
foreach ($n in 'mediapipe', 'models', 'sounds', 'scripts', 'updates') { $p = Join-Path $Folder $n; if ((Test-Path -LiteralPath $p) -and -not (Get-ChildItem -LiteralPath $p -Force)) { Remove-Item -LiteralPath $p -Force } }
$rest = @(Get-ChildItem -LiteralPath $Folder -Force | Where-Object { $_.Name -ne 'installed.json' })
if ($rest.Count) {
    # 표시를 남겨 두면 다음에 같은 자리에 다시 설치할 때 남은 설정을 이어서 쓴다
    [IO.File]::WriteAllText($ij, (([ordered]@{ product = 'CharacterStudio'; version = ''; folder = $Folder; shortcut = ''; models = @(); files = @() }) | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
    Write-Output "지웠습니다. 남긴 것: $(($rest | ForEach-Object { $_.Name }) -join ', ') ($Folder)"
} else {
    try { Remove-Item -LiteralPath $Folder -Recurse -Force; Write-Output '모두 지웠습니다.' }
    catch { Write-Output "지웠습니다. 다른 창이 열고 있어 빈 폴더 하나가 남았습니다. 그 창을 닫고 지우면 됩니다: $Folder" }
}
exit 0
