# Character Studio - downloader for AI agents and scripts (Windows 11).
# Save get.ps1, inspect it, then run it from disk. No key or administrator rights are required.
#   powershell -NoProfile -ExecutionPolicy Bypass -File get.ps1 -NoGuide
# The script verifies the release signature, checks the ZIP against that signed record,
# and runs scripts\install.ps1 from CharacterStudio-Engine.zip. Enter the model key only in the engine.
#   -Update   $env:CS_UPDATE   download just the changed engine files for an existing installation
#   -To       $env:CS_TO       install folder (default C:\CharacterStudio)
#   -NoGuide  $env:CS_NOGUIDE  quiet: no progress bar, do not open the guide page at the end (for AI agents)
#   -Desktop  $env:CS_DESKTOP  another folder for the shortcut (testing)
#   -Base     $env:CS_BASE     another download address (testing)
# Exit code: 0 ready, 3 installed but the check found a problem, 2 not installed
# This file is ASCII only. Korean messages are written as \uXXXX so that every PC reads them the same.
param([string]$To = $env:CS_TO, [string]$Desktop = $env:CS_DESKTOP, [string]$Base = $env:CS_BASE, [switch]$NoGuide, [switch]$Update)
& {
    if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # started from PowerShell 7, 5.1 would find the wrong modules
    Set-StrictMode -Off
    function K($s) { [regex]::Unescape($s) }
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
        Write-Host (K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uC774 PC\uB294 \uC11C\uBA85\uC774 \uC5C6\uB294 \uC2A4\uD06C\uB9BD\uD2B8\uB97C \uB9C9\uB3C4\uB85D \uB418\uC5B4 \uC788\uC2B5\uB2C8\uB2E4(\uD68C\uC0AC\uB098 \uD559\uAD50\uC758 \uC815\uCC45, \uC2A4\uB9C8\uD2B8 \uC571 \uCEE8\uD2B8\uB864).')
        Write-Host (K '  \uD560 \uC77C: \uC774 \uAE00\uC744 \uC774 \uD504\uB85C\uADF8\uB7A8\uC744 \uC900 \uC0AC\uB78C\uC5D0\uAC8C \uBCF4\uB0B4 \uC8FC\uC138\uC694. \uD68C\uC0AC\uB098 \uD559\uAD50 PC\uB77C\uBA74 \uB2E4\uB978 PC\uC5D0\uC11C \uC4F0\uC138\uC694.'); $global:LASTEXITCODE = 2; return
    }
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'; $quiet = $NoGuide -or $env:CS_NOGUIDE; $up = $Update -or $env:CS_UPDATE
    $enc = $null; try { $enc = [Console]::OutputEncoding; [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if ($To) { $To = $To.TrimEnd('\', ' ') }
        if ($Base -and $Base -notmatch '^https://' -and $Base -notmatch '^http://127\.0\.0\.1[:/]') { Write-Host (K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uBC1B\uB294 \uC8FC\uC18C\uAC00 https\uAC00 \uC544\uB2D9\uB2C8\uB2E4.'); $global:LASTEXITCODE = 2; return }
        # Look at this PC before downloading anything.
        $no = ''; $win = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        if ([int](Get-ItemProperty $win).CurrentBuildNumber -lt 22000) { $no = K '\uC708\uB3C4\uC6B0 11\uC774 \uC544\uB2D9\uB2C8\uB2E4. \uC774 \uD504\uB85C\uADF8\uB7A8\uC740 \uC708\uB3C4\uC6B0 11\uC5D0\uC11C\uB9CC \uD655\uC778\uD588\uACE0, \uC708\uB3C4\uC6B0 10\uC5D0\uC11C \uC81C\uB300\uB85C \uB3C4\uB294\uC9C0\uB294 \uD655\uC778\uD558\uC9C0 \uBABB\uD588\uC2B5\uB2C8\uB2E4.' }
        elseif (-not (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\mfplat.dll'))) { $no = K '\uC708\uB3C4\uC6B0 \uBBF8\uB514\uC5B4 \uAE30\uB2A5\uC774 \uC5C6\uC2B5\uB2C8\uB2E4(N \uC5D0\uB514\uC158). \uC708\uB3C4\uC6B0 \uC124\uC815\uC5D0\uC11C "\uC120\uD0DD\uC801 \uAE30\uB2A5"\uC744 \uCC3E\uC544 "\uBBF8\uB514\uC5B4 \uAE30\uB2A5 \uD329"\uC744 \uCD94\uAC00\uD558\uACE0, PC\uB97C \uB2E4\uC2DC \uC2DC\uC791\uD55C \uB2E4\uC74C \uC124\uCE58\uD558\uC138\uC694.' }
        elseif (@('MachinePolicy', 'UserPolicy' | ForEach-Object { "$(Get-ExecutionPolicy -Scope $_)" } | Where-Object { 'Restricted', 'AllSigned' -contains $_ }).Count) { $no = K '\uC774 PC\uB97C \uAD00\uB9AC\uD558\uB294 \uACF3(\uD68C\uC0AC\uB098 \uD559\uAD50)\uC5D0\uC11C \uC2A4\uD06C\uB9BD\uD2B8\uB97C \uB9C9\uC544 \uB450\uC5C8\uC2B5\uB2C8\uB2E4. \uB2E4\uB978 PC\uC5D0\uC11C \uC4F0\uC138\uC694.' }
        if ($no) { Write-Host ((K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] {0}') -f $no); $global:LASTEXITCODE = 2; return }
        $url = if ($Base) { $Base.TrimEnd('/') } else { 'https://github.com/HAN-GISU/character-studio/releases/latest/download' }
        $work = Join-Path ([IO.Path]::GetTempPath()) 'CharacterStudio-setup'
        function Test-Hash($p, $sha) { (Test-Path -LiteralPath $p) -and (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ieq $sha }
        function Get-File($name, $out, $sha) {
            # curl.exe ships with Windows. Each round continues where the last one stopped (curl's own --retry starts over),
            # and a stalled transfer is given up after 45 seconds. Invoke-WebRequest is the fallback when curl gets nothing at all.
            $ErrorActionPreference = 'Continue'      # curl's messages must not end the script when the caller adds 2>&1
            $curl = Join-Path $env:SystemRoot 'System32\curl.exe'; $o = @('-L', '--fail', '--connect-timeout', '20', '--speed-limit', '1000', '--speed-time', '45', '-o', $out); $o += if ($quiet) { '-s' } else { '--progress-bar' }
            $size = { if (Test-Path -LiteralPath $out) { (Get-Item -LiteralPath $out).Length } else { 0 } }; $c = -1
            if (Test-Path -LiteralPath $curl) {
                if (-not $sha -and (Test-Path -LiteralPath $out)) { Remove-Item -LiteralPath $out -Force }
                for ($i = $still = 0; $i -lt 30 -and $still -lt 4; $i++) {
                    $was = & $size; if ($was) { & $curl @o '-C' '-' "$url/$name" } else { & $curl @o "$url/$name" }
                    $c = $LASTEXITCODE; if ($c -eq 0 -and (-not $sha -or (Test-Hash $out $sha))) { return }
                    # 0 with a wrong hash, 22 (HTTP error), 33 and 36 (cannot resume): the partial file is no use. Start over.
                    if ((0, 22, 33, 36) -contains $c) { if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }; if ($c -eq 22 -and -not $was) { break } }
                    if ((& $size) -gt $was) { $still = 0 } else { $still++ }      # give up only when four rounds in a row bring nothing
                    if (-not $quiet) { Write-Host (K '  \uC5F0\uACB0\uC774 \uB04A\uACA8 \uC774\uC5B4\uC11C \uBC1B\uC2B5\uB2C8\uB2E4.') }; Start-Sleep -Seconds 2
                }
                if (& $size) { throw (K '\uC5F0\uACB0\uC774 \uC790\uAFB8 \uB04A\uAE41\uB2C8\uB2E4.') }
            }
            Invoke-WebRequest -UseBasicParsing -Uri "$url/$name" -OutFile $out -ErrorAction Stop
        }
        try {
            New-Item -ItemType Directory -Force -Path $work | Out-Null
            $mf = Join-Path $work 'channel.json'
            $sf = Join-Path $work 'channel.sig'
            Get-File 'channel.json' $mf ''
            Get-File 'channel.sig' $sf ''
            $raw = [IO.File]::ReadAllBytes($mf)
            $sig = [IO.File]::ReadAllBytes($sf)
            $rsa = [Security.Cryptography.RSA]::Create()
            try {
                $xml = [xml]'<RSAKeyValue><Modulus>2sfj6vpOQwRYUCvqkkLLBPFPw9qtCzsg8XUvMNGllqdXU0zEytVn5vTf/b77u7Y/edvMpw8fCMjCxt/JhYpSgOI/hv9Xs0dv1Ap/PSz6ufKaJt7ReHhNf1ez9Qg4Wrd9OrxlCQayN74Aj9zvi2jDCLDkZkoVycgxeoij+37vnUK83K7Jk9Rtbt195YS5w63l979KjRa+Q466LH4pl20Rb5sA0syb2An8bjUpSm6Q8tpTUD0p4+NMZVR7SZyVAKV93HIcDteP4egzQ47MAR8wLNI2Ez475T1VX4HvWbIakZjuC0FnsCIBBK0r8Zi37FON9lTJusH+s43/1rvIO+LVRHVkchpljLobpnODXkm/H3WXuoNsfVaumR/Ry8o+ENE3irPI3N0jH2g3+cceIV1gQH0xrCT+wgz/LFB0WEI1aXbkGIPu/XjBwlZYNXMElArrSisHjAncGROC41PiY/FirOBCGCCUz8xS5L9UU2Vq3GtJ4fHMo7dqn320YN37TsHV</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>'
                $params = New-Object Security.Cryptography.RSAParameters
                $params.Modulus = [Convert]::FromBase64String($xml.RSAKeyValue.Modulus)
                $params.Exponent = [Convert]::FromBase64String($xml.RSAKeyValue.Exponent)
                $rsa.ImportParameters($params)
                if (-not $rsa.VerifyData($raw, $sig, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)) { throw (K '\uBC30\uD3EC \uC11C\uBA85\uC774 \uC77C\uCE58\uD558\uC9C0 \uC54A\uC2B5\uB2C8\uB2E4.') }
            } finally { $rsa.Dispose() }
            $m = [Text.Encoding]::UTF8.GetString($raw) | ConvertFrom-Json
            $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
            if ($m.product -cne 'CharacterStudio' -or $m.format -ne 1 -or [long]$m.issued -gt $now + 300 -or [long]$m.expires -le $now) { throw (K '\uBC30\uD3EC \uC815\uBCF4\uAC00 \uC720\uD6A8\uD558\uC9C0 \uC54A\uC2B5\uB2C8\uB2E4. PC\uC758 \uB0A0\uC9DC\uC640 \uC2DC\uAC04\uC744 \uD655\uC778\uD558\uC138\uC694.') }
            if ($m.release -cne '1.8' -or [long]$m.revision -lt [long]'180') { throw (K '\uBC30\uD3EC \uBC84\uC804\uC774 \uB2E4\uB985\uB2C8\uB2E4. \uCD5C\uC2E0 get.ps1\uC744 \uB2E4\uC2DC \uBC1B\uC73C\uC138\uC694.') }
            $asset = if ($up) { $m.update } else { $m.engine }
            $expected = if ($up) { 'CharacterStudio-Update.zip' } else { 'CharacterStudio-Engine.zip' }
            if ($asset.name -cne $expected -or $asset.sha256 -notmatch '^[0-9a-f]{64}$' -or [long]$asset.size -le 0) { throw (K '\uC62C\uBC14\uB978 \uC5D4\uC9C4 \uBC30\uD3EC \uC815\uBCF4\uAC00 \uC5C6\uC2B5\uB2C8\uB2E4.') }
            $get = @($asset)
            $mb = [math]::Round((($get | Measure-Object size -Sum).Sum) / 1MB)
            Write-Host ((K '\uCE90\uB9AD\uD130 \uC2A4\uD29C\uB514\uC624 {0}\uC744 \uBC1B\uC2B5\uB2C8\uB2E4. \uBAA8\uB450 {1}MB\uC774\uACE0, \uC778\uD130\uB137 \uC18D\uB3C4\uC5D0 \uB530\uB77C \uBA87 \uBD84 \uAC78\uB9B4 \uC218 \uC788\uC2B5\uB2C8\uB2E4.') -f $m.release, $mb)
            Write-Host ((K '  \uBC1B\uB294 \uACF3: {0}') -f $url)
            foreach ($a in $get) {
                $p = Join-Path $work $a.name
                if ((Test-Hash $p $a.sha256) -and (Get-Item -LiteralPath $p).Length -eq [long]$a.size) { Write-Host ((K '  {0}: \uC774\uBBF8 \uBC1B\uC544 \uB450\uC5C8\uC2B5\uB2C8\uB2E4.') -f $a.name); continue }
                Get-File $a.name $p $a.sha256
                if (-not (Test-Hash $p $a.sha256) -or (Get-Item -LiteralPath $p).Length -ne [long]$a.size) { Remove-Item -LiteralPath $p -Force; throw ((K '\uBC1B\uC740 \uD30C\uC77C\uC774 \uAE68\uC84C\uC2B5\uB2C8\uB2E4({0}).') -f $a.name) }
                Write-Host ((K '  {0}: \uBC1B\uC558\uC2B5\uB2C8\uB2E4.') -f $a.name)
            }
            $set = Join-Path $work 'set'; if (Test-Path -LiteralPath $set) { Remove-Item -LiteralPath $set -Recurse -Force }
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $work $expected), $set)
            if (-not (Test-Path -LiteralPath (Join-Path $set 'scripts\install.ps1'))) { $set = @(Get-ChildItem -LiteralPath $set -Directory)[0].FullName }
        } catch {
            Write-Host ((K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uBC1B\uC9C0 \uBABB\uD588\uC2B5\uB2C8\uB2E4: {0}') -f $_.Exception.Message)
            Write-Host (K '  \uD560 \uC77C: \uC778\uD130\uB137 \uC5F0\uACB0\uC744 \uD655\uC778\uD558\uACE0 \uAC19\uC740 \uBA85\uB839\uC744 \uB2E4\uC2DC \uC2E4\uD589\uD558\uC138\uC694. \uBC1B\uC740 \uB370\uAE4C\uC9C0\uB294 \uB0A8\uC544 \uC788\uC2B5\uB2C8\uB2E4.'); $global:LASTEXITCODE = 2; return
        }
        $x = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $set 'scripts\install.ps1'))
        if ($To) { $x += @('-To', $To) }
        if ($Desktop) { $x += @('-Desktop', $Desktop) }; if ($quiet) { $x += '-NoGuide' }
        & (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') @x
        if ((0, 3) -contains $LASTEXITCODE) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
        else { $r = $LASTEXITCODE; Write-Host ((K '  \uBC1B\uC740 \uD30C\uC77C\uC740 {0} \uD3F4\uB354\uC5D0 \uB0A8\uC544 \uC788\uC2B5\uB2C8\uB2E4. \uB2E4\uC2DC \uC124\uCE58\uD558\uBA74 \uC774\uC5B4\uC11C \uC4F0\uACE0, \uADF8\uB9CC\uB450\uB824\uBA74 \uC9C0\uC6CC\uB3C4 \uB429\uB2C8\uB2E4.') -f $work); $global:LASTEXITCODE = $r }
    } finally { if ($enc) { try { [Console]::OutputEncoding = $enc } catch {} } }
}
# Only when run as a file. Elsewhere an exit here would close the terminal window.
if ($MyInvocation.MyCommand.CommandType -eq 'ExternalScript') { exit $global:LASTEXITCODE }
