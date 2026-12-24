# 설명서와 지금 이 PC의 점검 결과를 클립보드에 담는다. 어떤 AI의 대화창에든 Ctrl+V로 붙여 넣으면 그 AI가 이어서 도울 수 있다.
# 담는 것: AGENTS.md, docs의 방송과 문제해결, 점검 결과(장치 이름과 판 번호). 얼굴, 목소리, 모델 열쇠는 없다. 인터넷으로 보내지 않는다.
#   -Out <파일>   클립보드 대신 파일에 적는다
param([string]$Folder = '', [string]$Out = '')
if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # PowerShell 7에서 켠 프로그램(AI)이 5.1을 부르면 7의 모듈이 앞에 와서 기본 명령이 없어진다
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Output '[문제] 이 PC는 서명이 없는 스크립트를 막도록 되어 있어 글을 모을 수 없습니다. 회사나 학교 PC라면 다른 PC에서 쓰세요.'; exit 2 }
$ErrorActionPreference = 'Stop'; try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
if (-not $Folder) { $Folder = Split-Path -Parent $PSScriptRoot }
Write-Output '점검하고 글을 모으는 중입니다. 20초쯤 걸립니다.'
$check = (& (Join-Path $PSScriptRoot 'check.ps1') -Folder $Folder | Out-String).Trim()
$t = @("아래는 내 윈도우 11 PC에 설치한 '캐릭터 스튜디오'의 설명서와 방금 한 점검 결과야. 이 글만 보고 도와줘.",
    "내 PC에서 명령을 직접 실행할 수 없으면, 내가 할 일을 한 번에 하나씩, 화면에 보이는 버튼 이름 그대로 알려줘. 하나가 된 것을 확인한 다음 넘어가 줘.", '', '===== 방금 한 점검 결과 =====', $check, '')
foreach ($f in 'AGENTS.md', 'docs\broadcast.md', 'docs\troubleshooting.md') {
    $p = Join-Path $Folder $f; if (-not (Test-Path -LiteralPath $p)) { continue }
    $s = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8).Trim()
    if ($f -eq 'AGENTS.md') {
        # 이미 설치된 PC에서 복사하는 글이라 설치 안내는 뺀다
        $s = [regex]::Replace($s, '(?s)## 1\. 설치\r?\n.*?(?=## 2\. )', "## 1. 설치`r`n`r`n이미 설치되어 있다. 버전과 설치한 방법은 위 점검 결과의 I1 줄에 있다. 이 글에 없는 문서가 필요하면 $($Folder.Replace('$', '$$'))\docs 폴더의 그 파일을 메모장으로 열어 붙여 달라고 한다.`r`n`r`n")
        $s = [regex]::Replace($s, '(?m)^- (실행하기 전에|이 글의 `)[^\n]*\n', '')
    }
    $t += "===== $f ====="; $t += $s; $t += ''
}
$t += '===== 여기까지가 설명서야. 내가 묻고 싶은 것 ====='; $t += ''
$text = ($t -join "`r`n") -ireplace [regex]::Escape($env:USERPROFILE), '%USERPROFILE%'      # 사용자 폴더에 설치한 PC에서 계정 이름이 나가지 않게
if ($Out) { [IO.File]::WriteAllText($Out, $text, (New-Object Text.UTF8Encoding $false)); Write-Output "적었습니다: $Out" }
else { Set-Clipboard -Value $text; Write-Output ''; Write-Output "복사했습니다. AI 대화창에 Ctrl+V로 붙여 넣고, 맨 끝에 묻고 싶은 것을 적으세요."; Write-Output '카메라와 이어폰 같은 장치의 이름이 들어 있습니다. 사람 이름이 보이면 지우고 보내세요.' }
exit 0
