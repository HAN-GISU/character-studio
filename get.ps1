# Character Studio - one line installer (Windows 11).
#   powershell -ExecutionPolicy Bypass -c "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/HAN-GISU/character-studio/main/get.ps1))) -Key XXXXX-..."
# This form has no dollar sign, so it works the same pasted into Command Prompt or PowerShell.
# Bypass allows scripts for this one run only. No Windows setting is changed.
# What it does: downloads the latest release of HAN-GISU/character-studio to a temp folder, checks SHA-256,
# unpacks it and runs scripts\install.ps1 from it. No admin rights. Nothing else is changed.
# Saved as a file it takes arguments: powershell -NoProfile -ExecutionPolicy Bypass -File get.ps1 -Key XXXXX-... -NoGuide
# irm ... | iex works too. "iex" takes no arguments, so the same options are also read from environment variables:
#   -Key      $env:CS_KEY      key for the locked model. Used on this PC to unlock it, never sent anywhere
#   -To       $env:CS_TO       install folder (default C:\CharacterStudio)
#   -NoGuide  $env:CS_NOGUIDE  quiet: no progress bar, do not open the guide page at the end (for AI agents)
#   -Desktop  $env:CS_DESKTOP  another folder for the shortcut (testing)
#   -Base     $env:CS_BASE     another download address (testing)
# Exit code when run as a file: 0 ready, 3 installed but the check found a problem, 2 not installed
# This file is ASCII only. Korean messages are written as \uXXXX so that every PC reads them the same.
param([string]$Key = $env:CS_KEY, [string]$To = $env:CS_TO, [string]$Desktop = $env:CS_DESKTOP, [string]$Base = $env:CS_BASE, [switch]$NoGuide)
& {
    if ($PSVersionTable.PSVersion.Major -lt 6) { $env:PSModulePath = "$PSHOME\Modules;$env:PSModulePath" }      # started from PowerShell 7, 5.1 would find the wrong modules
    Set-StrictMode -Off
    function K($s) { [regex]::Unescape($s) }
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
        Write-Host (K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uC774 PC\uB294 \uC11C\uBA85\uC774 \uC5C6\uB294 \uC2A4\uD06C\uB9BD\uD2B8\uB97C \uB9C9\uB3C4\uB85D \uB418\uC5B4 \uC788\uC2B5\uB2C8\uB2E4(\uD68C\uC0AC\uB098 \uD559\uAD50\uC758 \uC815\uCC45, \uC2A4\uB9C8\uD2B8 \uC571 \uCEE8\uD2B8\uB864).')
        Write-Host (K '  \uD560 \uC77C: \uC774 \uAE00\uC744 \uC774 \uD504\uB85C\uADF8\uB7A8\uC744 \uC900 \uC0AC\uB78C\uC5D0\uAC8C \uBCF4\uB0B4 \uC8FC\uC138\uC694. \uD68C\uC0AC\uB098 \uD559\uAD50 PC\uB77C\uBA74 \uB2E4\uB978 PC\uC5D0\uC11C \uC4F0\uC138\uC694.'); $global:LASTEXITCODE = 2; return
    }
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'; $quiet = $NoGuide -or $env:CS_NOGUIDE
    $enc = $null; try { $enc = [Console]::OutputEncoding; [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if ($To) { $To = $To.TrimEnd('\', ' ') }
        if ($Base -and $Base -notmatch '^https://' -and $Base -notmatch '^http://127\.0\.0\.1[:/]') { Write-Host (K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uBC1B\uB294 \uC8FC\uC18C\uAC00 https\uAC00 \uC544\uB2D9\uB2C8\uB2E4.'); $global:LASTEXITCODE = 2; return }
        # Look at this PC before downloading anything.
        $no = ''; $win = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        if ([int](Get-ItemProperty $win).CurrentBuildNumber -lt 22000) { $no = K '\uC708\uB3C4\uC6B0 11\uC774 \uC544\uB2D9\uB2C8\uB2E4. \uC774 \uD504\uB85C\uADF8\uB7A8\uC740 \uC708\uB3C4\uC6B0 11\uC5D0\uC11C\uB9CC \uC5F4\uB9BD\uB2C8\uB2E4.' }
        elseif (-not (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'System32\mfplat.dll'))) { $no = K '\uC708\uB3C4\uC6B0 \uBBF8\uB514\uC5B4 \uAE30\uB2A5\uC774 \uC5C6\uC2B5\uB2C8\uB2E4(N \uC5D0\uB514\uC158). \uC708\uB3C4\uC6B0 \uC124\uC815\uC5D0\uC11C "\uC120\uD0DD\uC801 \uAE30\uB2A5"\uC744 \uCC3E\uC544 "\uBBF8\uB514\uC5B4 \uAE30\uB2A5 \uD329"\uC744 \uCD94\uAC00\uD558\uACE0, PC\uB97C \uB2E4\uC2DC \uC2DC\uC791\uD55C \uB2E4\uC74C \uC124\uCE58\uD558\uC138\uC694.' }
        elseif (@('MachinePolicy', 'UserPolicy' | ForEach-Object { "$(Get-ExecutionPolicy -Scope $_)" } | Where-Object { 'Restricted', 'AllSigned' -contains $_ }).Count) { $no = K '\uC774 PC\uB97C \uAD00\uB9AC\uD558\uB294 \uACF3(\uD68C\uC0AC\uB098 \uD559\uAD50)\uC5D0\uC11C \uC2A4\uD06C\uB9BD\uD2B8\uB97C \uB9C9\uC544 \uB450\uC5C8\uC2B5\uB2C8\uB2E4. \uB2E4\uB978 PC\uC5D0\uC11C \uC4F0\uC138\uC694.' }
        if ($no) { Write-Host ((K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] {0}') -f $no); $global:LASTEXITCODE = 2; return }
        # Without the key nothing can be installed, so ask before downloading 147 MB. The key has 25 letters and digits.
        if (-not "$Key".Trim() -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) { $Key = Read-Host (K '\uBAA8\uB378 \uC5F4\uC1E0\uB97C \uBD99\uC5EC \uB123\uC73C\uC138\uC694') }
        if (("$Key".ToUpperInvariant() -replace '[^0-9A-Z]', '').Length -ne 25) {
            Write-Host (K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uBAA8\uB378 \uC5F4\uC1E0\uAC00 \uC5C6\uAC70\uB098 \uC798\uB838\uC2B5\uB2C8\uB2E4. \uC5F4\uC1E0\uAC00 \uC788\uC5B4\uC57C \uC124\uCE58\uB429\uB2C8\uB2E4.')
            Write-Host (K '  \uD560 \uC77C: \uBC1B\uC740 \uAE00\uC758 \uD55C \uC904\uC744 \uCC98\uC74C\uBD80\uD130 \uB05D\uAE4C\uC9C0 \uB2E4\uC2DC \uBCF5\uC0AC\uD574 \uBD99\uC5EC \uB123\uC73C\uC138\uC694. \uC5F4\uC1E0\uAC00 \uC5C6\uC73C\uBA74 \uC774 \uC8FC\uC18C\uB97C \uC900 \uC0AC\uB78C\uC5D0\uAC8C \uBB3C\uC5B4\uBCF4\uC138\uC694.'); $global:LASTEXITCODE = 2; return
        }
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
            $mf = Join-Path $work 'manifest.json'; Get-File 'manifest.json' $mf ''
            $m = [IO.File]::ReadAllText($mf, [Text.Encoding]::UTF8) | ConvertFrom-Json; $mb = [math]::Round((($m.assets | Measure-Object size -Sum).Sum) / 1MB)
            Write-Host ((K '\uCE90\uB9AD\uD130 \uC2A4\uD29C\uB514\uC624 {0}\uC744 \uBC1B\uC2B5\uB2C8\uB2E4. \uBAA8\uB450 {1}MB\uC774\uACE0, \uC778\uD130\uB137 \uC18D\uB3C4\uC5D0 \uB530\uB77C \uBA87 \uBD84 \uAC78\uB9B4 \uC218 \uC788\uC2B5\uB2C8\uB2E4.') -f $m.version, $mb)
            Write-Host ((K '  \uBC1B\uB294 \uACF3: {0}') -f $url)
            foreach ($a in $m.assets) {
                $p = Join-Path $work $a.name
                if (Test-Hash $p $a.sha256) { Write-Host ((K '  {0}: \uC774\uBBF8 \uBC1B\uC544 \uB450\uC5C8\uC2B5\uB2C8\uB2E4.') -f $a.name); continue }
                Get-File $a.name $p $a.sha256
                if (-not (Test-Hash $p $a.sha256)) { Remove-Item -LiteralPath $p -Force; throw ((K '\uBC1B\uC740 \uD30C\uC77C\uC774 \uAE68\uC84C\uC2B5\uB2C8\uB2E4({0}).') -f $a.name) }
                Write-Host ((K '  {0}: \uBC1B\uC558\uC2B5\uB2C8\uB2E4.') -f $a.name)
            }
            $set = Join-Path $work 'set'; if (Test-Path -LiteralPath $set) { Remove-Item -LiteralPath $set -Recurse -Force }
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            foreach ($a in $m.assets) { if ($a.unpack) { [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $work $a.name), $set) } }
            foreach ($a in $m.assets) { if ($a.place) { Copy-Item -LiteralPath (Join-Path $work $a.name) -Destination (Join-Path $set $a.place) -Force } }
        } catch {
            Write-Host ((K '[\uC124\uCE58\uD558\uC9C0 \uC54A\uC74C] \uBC1B\uC9C0 \uBABB\uD588\uC2B5\uB2C8\uB2E4: {0}') -f $_.Exception.Message)
            Write-Host (K '  \uD560 \uC77C: \uC778\uD130\uB137 \uC5F0\uACB0\uC744 \uD655\uC778\uD558\uACE0 \uAC19\uC740 \uC904\uC744 \uB2E4\uC2DC \uBD99\uC5EC \uB123\uC73C\uC138\uC694. \uBC1B\uC740 \uB370\uAE4C\uC9C0\uB294 \uB0A8\uC544 \uC788\uC2B5\uB2C8\uB2E4.'); $global:LASTEXITCODE = 2; return
        }
        $x = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $set 'scripts\install.ps1'))
        if ($To) { $x += @('-To', $To) }; if ($Key) { $env:CS_KEY = $Key };      # \uC5F4\uC1E0\uB294 \uBA85\uB839\uC904\uC5D0 \uB0A8\uC9C0 \uC54A\uAC8C \uD658\uACBD \uBCC0\uC218\uB85C \uB118\uAE34\uB2E4
        if ($Desktop) { $x += @('-Desktop', $Desktop) }; if ($quiet) { $x += '-NoGuide' }
        & (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') @x
        if ((0, 3) -contains $LASTEXITCODE) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
        else { $r = $LASTEXITCODE; Write-Host ((K '  \uBC1B\uC740 \uD30C\uC77C\uC740 {0} \uD3F4\uB354\uC5D0 \uB0A8\uC544 \uC788\uC2B5\uB2C8\uB2E4. \uB2E4\uC2DC \uC124\uCE58\uD558\uBA74 \uC774\uC5B4\uC11C \uC4F0\uACE0, \uADF8\uB9CC\uB450\uB824\uBA74 \uC9C0\uC6CC\uB3C4 \uB429\uB2C8\uB2E4.') -f $work); $global:LASTEXITCODE = $r }
    } finally { if ($enc) { try { [Console]::OutputEncoding = $enc } catch {} } }
}
# Only when run as a file. With "iex" an exit here would close the terminal window.
if ($MyInvocation.MyCommand.CommandType -eq 'ExternalScript') { exit $global:LASTEXITCODE }
