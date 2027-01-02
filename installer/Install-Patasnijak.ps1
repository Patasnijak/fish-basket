# Install-Patasnijak.ps1 - installer for Patasnijak's VISE mods
# https://github.com/Patasnijak/fish-basket  (MIT)
#
# Finds your GTA VI runner folders with VISE, then installs, updates or removes
# the mods described by the *.patasnijak.json files next to this script.
# It only touches the files listed there (and their older names), and moves
# everything it replaces or removes into a backup folder first. If a mod draws on
# the screen and VISE's settings would hide that, it asks before it changes vise.ini.
#
# Start it with Install-Patasnijak.cmd (double-click), or from PowerShell:
#   .\Install-Patasnijak.ps1                       menu
#   .\Install-Patasnijak.ps1 -Action install -All  install/update in every runner found
#   .\Install-Patasnijak.ps1 -Action uninstall -Path "D:\Games\VODKA"
#   .\Install-Patasnijak.ps1 -Action status
# Options: -Path <runner folder> (repeatable), -All, -Yes (no questions), -KeepData

[CmdletBinding()]
param(
    [ValidateSet("", "install", "uninstall", "status")]
    [string]$Action = "",
    [string[]]$Path = @(),
    [switch]$All,
    [switch]$Yes,
    [switch]$KeepData
)

$ErrorActionPreference = "Stop"
$InstallerVersion = "1.3.4"
$SearchSeconds = 25 # how long it looks through the drives for VISE, at most
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$LogFile = Join-Path $Here "Patasnijak-Install.log"
$RecordName = "patasnijak-installed.json"

# ---------------------------------------------------------------- output

function Write-Log([string]$Text) {
    try { Add-Content -LiteralPath $LogFile -Value ("{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Text) -Encoding UTF8 } catch { }
}
function Say([string]$Text, [string]$Color = "Gray") {
    Write-Host $Text -ForegroundColor $Color
    Write-Log $Text
}
function Ok([string]$Text) { Say ("  OK    " + $Text) "Green" }
function Warn([string]$Text) { Say ("  NOTE  " + $Text) "Yellow" }
function Fail([string]$Text) { Say ("  ERROR " + $Text) "Red" }

function Ask([string]$Question, [bool]$Default = $true) {
    if ($Yes) { return $Default }
    $hint = if ($Default) { "[Y/n]" } else { "[y/N]" }
    while ($true) {
        $a = Read-Host ("{0} {1}" -f $Question, $hint)
        if ([string]::IsNullOrWhiteSpace($a)) { return $Default }
        switch ($a.Trim().ToLower()) {
            { $_ -in "y", "yes", "j", "ja" } { return $true }
            { $_ -in "n", "no", "nein" } { return $false }
        }
    }
}

# ---------------------------------------------------------------- mods

function Get-Mods {
    $mods = @()
    foreach ($f in Get-ChildItem -LiteralPath $Here -Filter "*.patasnijak.json" -File -ErrorAction SilentlyContinue) {
        try {
            $m = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            if (-not $m.id -or -not $m.files) { throw "id or files missing" }
            foreach ($file in $m.files) {
                $src = Join-Path $Here $file.source
                if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw ("file missing in the download: " + $file.source) }
            }
            $mods += $m
        } catch {
            Fail ("{0}: {1}" -f $f.Name, $_.Exception.Message)
        }
    }
    return , $mods
}

# ---------------------------------------------------------------- runners

function Test-Runner([string]$Dir) {
    if (-not $Dir -or -not (Test-Path -LiteralPath $Dir -PathType Container)) { return $false }
    $hasVise = (Test-Path -LiteralPath (Join-Path $Dir "vise_core.dll")) -or
               (Test-Path -LiteralPath (Join-Path $Dir "plugins/vise-luau.asi")) -or
               (Test-Path -LiteralPath (Join-Path $Dir "vise-bundle.json"))
    if (-not $hasVise) { return $false }
    $exe = Get-ChildItem -LiteralPath $Dir -Filter "*.exe" -File -ErrorAction SilentlyContinue | Select-Object -First 1
    return [bool]$exe
}

function Get-StringsFromJson($Node) {
    $out = @()
    if ($null -eq $Node) { return $out }
    if ($Node -is [string]) { return @($Node) }
    if ($Node -is [System.Collections.IEnumerable] -and -not ($Node -is [string])) {
        foreach ($i in $Node) { $out += Get-StringsFromJson $i }
        return $out
    }
    if ($Node -is [psobject]) {
        foreach ($p in $Node.PSObject.Properties) { $out += Get-StringsFromJson $p.Value }
    }
    return $out
}

function Find-Runners {
    $candidates = New-Object System.Collections.Generic.List[string]
    # AmericasLauncher: %LOCALAPPDATA%\AmericasLauncher\sources\<runner>\target\release
    if ($env:LOCALAPPDATA) {
        $al = Join-Path $env:LOCALAPPDATA "AmericasLauncher/sources"
        if (Test-Path -LiteralPath $al) {
            foreach ($d in Get-ChildItem -LiteralPath $al -Directory -ErrorAction SilentlyContinue) {
                $candidates.Add((Join-Path $d.FullName "target/release"))
                $candidates.Add($d.FullName)
            }
        }
    }
    # VODKA installed as a release (AmericasLauncher since Dec 2026): %LOCALAPPDATA%\vodka,
    # and any folder AmericasLauncher names in its config.json (VodkaInstallDir, VodkaRoot, ...)
    if ($env:LOCALAPPDATA) {
        $candidates.Add((Join-Path $env:LOCALAPPDATA "vodka"))
        # its successors since VODKA ended (AmericasLauncher 3.5.12)
        foreach ($n in "vodka-continued", "tequila") {
            $candidates.Add((Join-Path $env:LOCALAPPDATA $n))
            $candidates.Add((Join-Path $env:LOCALAPPDATA ($n + "/runner")))
        }
        foreach ($d in Get-ChildItem -LiteralPath $env:LOCALAPPDATA -Directory -Filter "CNF-Larp*" -ErrorAction SilentlyContinue) {
            $candidates.Add((Join-Path $d.FullName "bin"))
        }
        $alCfg = Join-Path $env:LOCALAPPDATA "AmericasLauncher/config.json"
        if (Test-Path -LiteralPath $alCfg) {
            try {
                $json = Get-Content -LiteralPath $alCfg -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($s in Get-StringsFromJson $json) {
                    if ($s -match '^[A-Za-z]:\\' -or $s -match '^\\\\') {
                        $dir = if (Test-Path -LiteralPath $s -PathType Leaf) { Split-Path -Parent $s } else { $s }
                        $candidates.Add($dir)
                    }
                }
            } catch { Write-Log ("could not read " + $alCfg) }
        }
    }
    # VODKA launcher: folders named in its settings file
    if ($env:APPDATA) {
        $cfg = Join-Path $env:APPDATA "app.skuza.vodka/launcher-config.json"
        if (Test-Path -LiteralPath $cfg) {
            try {
                $json = Get-Content -LiteralPath $cfg -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($s in Get-StringsFromJson $json) {
                    if ($s -match '^[A-Za-z]:\\' -or $s -match '^\\\\') {
                        $dir = if (Test-Path -LiteralPath $s -PathType Leaf) { Split-Path -Parent $s } else { $s }
                        $candidates.Add($dir)
                        $candidates.Add((Join-Path $dir "target/release"))
                    }
                }
            } catch { Write-Log ("could not read " + $cfg) }
        }
    }
    # the folder this download sits in, and its parents (unpacked next to the runner)
    $p = $Here
    for ($i = 0; $i -lt 3 -and $p; $i++) { $candidates.Add($p); $p = Split-Path -Parent $p }

    # larp-more-better and CNF-Larp keep the game's .exe and VISE in "bin" below their own folder
    if ($env:LOCALAPPDATA) { $candidates.Add((Join-Path $env:LOCALAPPDATA "larp-more-better")) }
    foreach ($c in @($candidates)) { if ($c) { $candidates.Add((Join-Path $c "bin")) } }

    $found = @()
    $seen = @{}
    foreach ($c in $candidates) {
        try { $full = [System.IO.Path]::GetFullPath($c) } catch { continue }
        $key = $full.TrimEnd('\', '/').ToLower()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        if (Test-Runner $full) { $found += $full.TrimEnd('\', '/') }
    }
    return , $found
}

# A safety copy of a runner: nothing may be changed in there
function Test-BackupPath([string]$Dir) {
    return $Dir -match '(?i)backup|sicherung|\.bak\b|(^|[^a-z])(copy|kopie|copie|copia|copias)([^a-z]|$)'
}

# Any runner that can load the mods has vise_core.dll next to its .exe, whatever it is called and
# wherever it was unpacked: look for that, from the top folders down, and stop after a while.
function Find-ViseOnDrives([string[]]$Known) {
    $roots = New-Object System.Collections.Generic.List[string]
    if ($env:PATASNIJAK_SEARCH) { $roots.Add($env:PATASNIJAK_SEARCH) } # (for tests)
    else {
        foreach ($n in "Desktop", "Downloads", "Documents", "AppData/Local", "AppData/Local/Programs") {
            if ($env:USERPROFILE) { $roots.Add((Join-Path $env:USERPROFILE $n)) }
        }
        foreach ($d in [System.IO.DriveInfo]::GetDrives()) {
            try { if ($d.IsReady -and "$($d.DriveType)" -eq "Fixed") { $roots.Add($d.RootDirectory.FullName) } } catch { }
        }
    }
    $skip = @{}
    foreach ($n in "windows", "`$recycle.bin", "system volume information", "programdata", "appdata", "recovery", "msocache",
        "node_modules", ".git", "winsxs", "patasnijak-backup", "perflogs", "steamapps", "temp", "packages") { $skip[$n] = $true }
    $seen = @{}
    $hits = @()
    foreach ($k in $Known) { $seen[$k.TrimEnd('\', '/').ToLower()] = $true }
    $queue = New-Object System.Collections.Generic.Queue[object]
    foreach ($r in $roots) { if (Test-Path -LiteralPath $r -PathType Container) { $queue.Enqueue(@($r, 0)) } }
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    while ($queue.Count -gt 0) {
        if ($clock.Elapsed.TotalSeconds -gt $SearchSeconds) { Write-Log "search stopped: time is up"; break }
        $item = $queue.Dequeue()
        $dir = [string]$item[0]
        $depth = [int]$item[1]
        $key = $dir.TrimEnd('\', '/').ToLower()
        if ($depth -gt 0 -or -not $seen.ContainsKey($key)) {
            if ([System.IO.File]::Exists([System.IO.Path]::Combine($dir, "vise_core.dll"))) {
                if (-not $seen.ContainsKey($key) -and (Test-Runner $dir)) { $hits += $dir.TrimEnd('\', '/') }
                $seen[$key] = $true
                continue
            }
        }
        if ($depth -gt 0 -and $seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        if ($depth -ge 6) { continue }
        try {
            foreach ($sub in [System.IO.Directory]::EnumerateDirectories($dir)) {
                $name = [System.IO.Path]::GetFileName($sub).ToLower()
                if ($skip.ContainsKey($name) -or (Test-BackupPath $name)) { continue }
                try { if (([System.IO.File]::GetAttributes($sub) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue } } catch { continue }
                $queue.Enqueue(@($sub, ($depth + 1)))
            }
        } catch { }
    }
    Write-Log ("searched {0} folders in {1:0.0} s, {2} more found" -f $seen.Count, $clock.Elapsed.TotalSeconds, $hits.Count)
    return , $hits
}

# A name the player knows: the launcher or the game's .exe in that folder
function Get-RunnerName([string]$Dir) {
    $up = Split-Path -Parent $Dir
    if ($up -and (Test-Path -LiteralPath (Join-Path $up "lmb.toml"))) { return "Larp More Better" }
    $names = @{ "vodka-continued" = "Vodka Continued"; "vodka" = "VODKA"; "larp" = "Larp"; "larpcity" = "LarpCity"; "vesper" = "Vesper"; "revictory" = "ReVIctory"; "victory" = "VIctory"; "tequila" = "Tequila" }
    foreach ($e in Get-ChildItem -LiteralPath $Dir -Filter "*.exe" -File -ErrorAction SilentlyContinue) {
        $b = $e.BaseName.ToLower()
        if ($names.ContainsKey($b)) { return $names[$b] }
    }
    $e = Get-ChildItem -LiteralPath $Dir -Filter "*.exe" -File -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -notmatch 'launcher|setup|install|unins|crash' } | Select-Object -First 1
    if ($e) { return $e.BaseName }
    return (Split-Path -Leaf $Dir)
}

# Another folder, typed or pasted: the runner folder with VISE in it, or nothing
function Read-RunnerFolder {
    while ($true) {
        $p = Read-Host "  Paste the folder with your runner's .exe, or press Enter to stop"
        if ([string]::IsNullOrWhiteSpace($p)) { return $null }
        $p = $p.Trim().Trim('"').Trim()
        if (Test-Path -LiteralPath $p -PathType Leaf) { $p = Split-Path -Parent $p }
        if (-not (Test-Runner $p) -and (Test-Runner (Join-Path $p "bin"))) { $p = Join-Path $p "bin" }
        if (Test-Runner $p) { return ([System.IO.Path]::GetFullPath($p)).TrimEnd('\', '/') }
        if (-not (Test-Path -LiteralPath $p -PathType Container)) { Fail ("there is no folder " + $p) }
        else { Fail ("VISE is not installed in " + $p + "."); Say "  Install VISE there first (Install-VISE.cmd, or your launcher's Mods page), then start this installer again." }
    }
}

# AmericasLauncher no longer starts VODKA from its build folder (sources\vodka\target\release)
# once VODKA is installed as a release in %LOCALAPPDATA%\vodka.
function Get-NewVodka {
    if (-not $env:LOCALAPPDATA) { return $null }
    $dir = Join-Path $env:LOCALAPPDATA "vodka"
    if (Test-Path -LiteralPath (Join-Path $dir "vodka.exe") -PathType Leaf) { return [System.IO.Path]::GetFullPath($dir) }
    return $null
}

function Test-OldVodka([string]$Dir) {
    return ($Dir -replace '\\', '/') -match '/AmericasLauncher/sources/vodka/'
}

# Own fish buyers and grill spots from the old VODKA folder, only if the new one has none yet.
function Copy-OldSettings([string]$Runner) {
    $new = Get-NewVodka
    if (-not $new -or $new.TrimEnd('\', '/') -ne $Runner) { return }
    $old = Join-Path $env:LOCALAPPDATA "AmericasLauncher/sources/vodka/target/release/scripts/.data"
    if (-not (Test-Path -LiteralPath $old -PathType Container)) { return }
    foreach ($f in Get-ChildItem -LiteralPath $old -Filter "Patasnijak_*.json" -File -Force -ErrorAction SilentlyContinue) {
        $dir = Join-Path $Runner "scripts/.data"
        $to = Join-Path $dir $f.Name
        if (Test-Path -LiteralPath $to) { continue }
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Copy-Item -LiteralPath $f.FullName -Destination $to
        Ok ("your own spots taken over from the old VODKA folder (" + $f.Name + ")")
    }
}

function Get-ViseVersion([string]$Dir) {
    $b = Join-Path $Dir "vise-bundle.json"
    if (Test-Path -LiteralPath $b) {
        try {
            $j = Get-Content -LiteralPath $b -Raw | ConvertFrom-Json
            foreach ($k in "version", "vise_version", "bundle_version") {
                if ($j.PSObject.Properties[$k]) { return [string]$j.$k }
            }
        } catch { }
    }
    return "?"
}

function Test-GameRunning([string]$Dir) {
    $root = $Dir.TrimEnd('\', '/').ToLower()
    $sep = [System.IO.Path]::DirectorySeparatorChar
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        try {
            if (-not $p.Path -or $p.ProcessName -match 'launcher|setup|webview|crash') { continue }
            if (([System.IO.Path]::GetDirectoryName($p.Path) + $sep).ToLower().StartsWith($root + $sep)) { return $p.ProcessName }
        } catch { }
    }
    return $null
}

# ---------------------------------------------------------------- records

function Read-Record([string]$Dir) {
    $f = Join-Path $Dir $RecordName
    if (Test-Path -LiteralPath $f) {
        try { return Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }
    }
    return [pscustomobject]@{ mods = [pscustomobject]@{} }
}

function Save-Record([string]$Dir, $Record) {
    $f = Join-Path $Dir $RecordName
    $Record | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $f -Encoding UTF8
}

function Get-FileHashText([string]$File) {
    return (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash
}

# ---------------------------------------------------------------- backup

$script:BackupDirs = @{}
function Backup-File([string]$Runner, [string]$File) {
    if (-not $script:BackupDirs.ContainsKey($Runner)) {
        $script:BackupDirs[$Runner] = Join-Path $Runner ("patasnijak-backup/" + $Stamp)
    }
    $root = $Runner.TrimEnd('\', '/')
    $rel = $File.Substring($root.Length).TrimStart('\', '/')
    $dest = Join-Path $script:BackupDirs[$Runner] $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item -LiteralPath $File -Destination $dest -Force
    return $dest
}

function Move-ToBackup([string]$Runner, [string]$File) {
    $dest = Backup-File $Runner $File
    Remove-Item -LiteralPath $File -Force
    return $dest
}

# ---------------------------------------------------------------- vise.ini

# Same rules as VISE: [sections], key = value, comments start with # or ;, the last value wins.
function Get-ViseIniValue([string[]]$Lines, [string]$Key) {
    $section = "vise"
    $value = $null
    foreach ($l in $Lines) {
        $t = ($l -replace '[#;].*$', '').Trim()
        if ($t -match '^\[(.*)\]$') { $section = $Matches[1].Trim().ToLower(); continue }
        if ($section -eq "vise" -and $t -match '^([^=]+)=(.*)$' -and $Matches[1].Trim().ToLower() -eq $Key) { $value = $Matches[2].Trim().ToLower() }
    }
    return $value
}

function Set-ViseIniValue([string[]]$Lines, [string]$Key, [string]$Value) {
    $out = New-Object System.Collections.Generic.List[string]
    $section = "vise"
    $done = $false
    foreach ($l in $Lines) {
        $t = ($l -replace '[#;].*$', '').Trim()
        if ($t -match '^\[(.*)\]$') { $section = $Matches[1].Trim().ToLower() }
        elseif ($section -eq "vise" -and $t -match '^([^=]+)=' -and $Matches[1].Trim().ToLower() -eq $Key) {
            if (-not $done) { $out.Add("$Key = $Value"); $done = $true }
            continue
        }
        $out.Add($l)
    }
    if (-not $done) {
        $at = -1
        for ($i = 0; $i -lt $out.Count; $i++) {
            if (($out[$i] -replace '[#;].*$', '').Trim() -match '^\[\s*vise\s*\]$') { $at = $i; break }
        }
        if ($at -ge 0) { $out.Insert($at + 1, "$Key = $Value") }
        else { $out.Insert(0, "$Key = $Value"); $out.Insert(0, "[vise]") }
    }
    return , $out.ToArray()
}

# VISE's "auto" turns its own drawing off on VODKA and next to these files.
function Test-FrameGenRunner([string]$Dir) {
    foreach ($e in Get-ChildItem -LiteralPath $Dir -Filter "vodka*.exe" -File -ErrorAction SilentlyContinue) {
        if ($e.Name -notin "vodka-launcher.exe", "vodka-setup.exe") { return $true }
    }
    if (Test-Path -LiteralPath (Join-Path $Dir "tequila.exe") -PathType Leaf) { return $true }
    foreach ($n in "sl.interposer.dll", "sl.dlss_g.dll", "sl.dlssg.dll", "nvngx_dlssg.dll", "amd_fidelityfx_dx12.dll",
        "amd_fidelityfx_framegeneration_dx12.dll", "ffx_framegeneration_dx12.dll", "ffx_frameinterpolation_x64.dll", "libxess_fg.dll") {
        if (Test-Path -LiteralPath (Join-Path $Dir $n)) { return $true }
    }
    return $false
}

# vise.ini as text, byte for byte (Latin-1), without a BOM in the way
function Read-ViseIni([string]$Runner) {
    $file = Join-Path $Runner "vise.ini"
    $text = ""
    if (Test-Path -LiteralPath $file -PathType Leaf) {
        $text = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::GetEncoding(28591))
        $text = $text -replace '^\u00EF\u00BB\u00BF', ''
    }
    return $text
}

# Vodka Continued and VODKA can keep bindings.ini somewhere else, often in the game's folder: the launcher's settings name it
function Get-BindingsFiles([string]$Runner) {
    $list = @((Join-Path $Runner "bindings.ini"))
    $configs = @((Join-Path $Runner "launcher-config.json"))
    if ($env:APPDATA) { $configs += (Join-Path $env:APPDATA "app.skuza.vodka/launcher-config.json") }
    foreach ($c in $configs) {
        if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
        try {
            $paths = (Get-Content -LiteralPath $c -Raw -Encoding UTF8 | ConvertFrom-Json).paths
            $exe = [string]$paths.larpExe
            if ($exe -and ([System.IO.Path]::GetDirectoryName($exe) -ne $Runner.TrimEnd('\', '/'))) { continue }
            if ($paths.bindings) { $list += [string]$paths.bindings }
            elseif ($paths.gameDir) { $list += (Join-Path ([string]$paths.gameDir) "bindings.ini") }
        } catch { }
    }
    return $list
}

# A file can depend on a setting of the runner: "only_if": { "file", "key", "value" }
function Test-FileWanted([string]$Runner, $File) {
    if (-not $File.PSObject.Properties["only_if"]) { return $true }
    $rules = @($File.only_if)
    if ($File.only_if.PSObject.Properties["also"]) { $rules += @($File.only_if.also) }
    foreach ($r in $rules) {
        $ini = Join-Path $Runner $r.file
        if ($r.file -eq "bindings.ini") {
            $ini = Get-BindingsFiles $Runner | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf -ErrorAction SilentlyContinue } | Select-Object -Last 1
        }
        if (-not $ini -or -not (Test-Path -LiteralPath $ini -PathType Leaf)) { continue }
        $value = ""
        foreach ($l in Get-Content -LiteralPath $ini) {
            $t = ($l -replace '[#;].*$', '').Trim()
            if ($t -match '^([^=]+)=(.*)$' -and $Matches[1].Trim() -eq $r.key) { $value = $Matches[2].Trim().Trim('"') }
        }
        if ($value -eq $r.value) { return $true }
    }
    return $false
}

# What keeps VISE from drawing here: list of "key", "value" pairs to set
# VISE 1.0.1 and newer draw next to frame generation, with their menu plugin (vise-menu.asi)
function Test-DrawsWithFrameGen([string]$Runner) {
    if ((Get-ViseVersion $Runner) -notmatch '^v?(\d+)\.(\d+)\.(\d+)') { return $false }
    $v = [int]$Matches[1] * 1000000 + [int]$Matches[2] * 1000 + [int]$Matches[3]
    return ($v -ge 1000001) -and (Test-Path -LiteralPath (Join-Path $Runner "plugins/vise-menu.asi") -PathType Leaf)
}

function Get-DrawingFixes([string]$Runner) {
    $lines = @((Read-ViseIni $Runner) -split "`r?`n")
    $fixes = @()
    foreach ($k in "enable_overlay", "overlay_enabled") { # two names for the same switch
        if ((Get-ViseIniValue $lines $k) -in "false", "0", "no", "off") {
            $fixes += [pscustomobject]@{ key = $k; value = "true"; safe = $false }
        }
    }
    $fg = Get-ViseIniValue $lines "frame_gen_compat"
    if ($fg -ne "off" -and -not (Test-DrawsWithFrameGen $Runner) -and ($fg -eq "safe" -or (Test-FrameGenRunner $Runner))) {
        $fixes += [pscustomobject]@{ key = "frame_gen_compat"; value = "off"; safe = ($fg -eq "safe") }
    }
    return , $fixes
}

function Repair-Drawing([string]$Runner, $Mods) {
    $need = @($Mods | Where-Object { $_.needs_drawing })
    if ($need.Count -eq 0) { return }
    $fixes = Get-DrawingFixes $Runner
    if ($fixes.Count -eq 0) { Ok "vise.ini: VISE may draw on the screen"; return }
    $what = ($fixes | ForEach-Object { $_.key + " = " + $_.value }) -join ", "
    Say ""
    Warn ("With the current vise.ini, VISE may draw nothing on the screen in this runner.")
    foreach ($m in $need) { Warn ($m.name + " needs it for: " + $m.needs_drawing) }
    Warn ("Fix: " + $what)
    if (@($fixes | Where-Object { $_.key -eq "frame_gen_compat" }).Count -gt 0) {
        Warn "This turns frame generation (DLSS / FSR) off. Upscaling is not affected."
    }
    # "safe" was chosen by the player on purpose: then the answer without a key press is no
    $default = @($fixes | Where-Object { $_.safe }).Count -eq 0
    if (-not (Ask "    Change vise.ini? (a backup is kept)" $default)) {
        Warn "vise.ini not changed. The rest of the mod works. Run this installer again if you change your mind."
        return
    }
    $file = Join-Path $Runner "vise.ini"
    $text = Read-ViseIni $Runner
    if (Test-Path -LiteralPath $file -PathType Leaf) { [void](Backup-File $Runner $file) }
    $nl = if ($text -match "`r`n" -or -not $text) { "`r`n" } else { "`n" }
    $lines = @($text -split "`r?`n")
    foreach ($f in $fixes) { $lines = Set-ViseIniValue $lines $f.key $f.value }
    try {
        [System.IO.File]::WriteAllText($file, ($lines -join $nl), [System.Text.Encoding]::GetEncoding(28591))
        if ((Get-DrawingFixes $Runner).Count -gt 0) { throw "the change did not stick" }
        Ok ("vise.ini: " + $what + " (takes effect at the next game start)")
    } catch {
        Fail ("vise.ini: " + $_.Exception.Message)
        Say ("  Please add under [vise] yourself: " + $what)
    }
}

# ---------------------------------------------------------------- actions

function Show-Status([string]$Runner, $Mods) {
    Say ""
    Say ("Runner: " + $Runner) "Cyan"
    Say ("  VISE " + (Get-ViseVersion $Runner))
    $running = Test-GameRunning $Runner
    if ($running) { Warn ("the game is running (" + $running + ")") }
    if (@($Mods | Where-Object { $_.needs_drawing }).Count -gt 0) {
        foreach ($f in (Get-DrawingFixes $Runner)) { Warn ("vise.ini hides what the mods draw. Fix: " + $f.key + " = " + $f.value + " (choose Install / Update)") }
    }
    $rec = Read-Record $Runner
    foreach ($m in $Mods) {
        $entry = $rec.mods.PSObject.Properties[$m.id]
        $wanted = @($m.files | Where-Object { Test-FileWanted $Runner $_ })
        $present = @($wanted | Where-Object { Test-Path -LiteralPath (Join-Path $Runner (Join-Path $_.folder $_.name)) })
        $old = @()
        foreach ($f in $m.files) {
            foreach ($o in @($f.old_names)) {
                if ($o -and (Test-Path -LiteralPath (Join-Path $Runner (Join-Path $f.folder $o)))) { $old += $o }
            }
        }
        if ($entry) {
            $v = $entry.Value.version
            $state = if ($v -eq $m.version) { "up to date" } else { "update available: $v -> $($m.version)" }
            Say ("  {0} {1} installed ({2}, {3} of {4} files)" -f $m.name, $v, $state, $present.Count, $wanted.Count)
        } elseif ($present.Count -gt 0 -or $old.Count -gt 0) {
            Say ("  {0}: installed by hand ({1} of {2} files), the installer can take it over" -f $m.name, $present.Count, $wanted.Count)
        } else {
            Say ("  {0}: not installed" -f $m.name)
        }
        if ($old.Count -gt 0) { Warn ("old files still there: " + ($old -join ", ")) }
        foreach ($c in @($m.conflicts)) {
            if ($c.file -and (Test-Path -LiteralPath (Join-Path $Runner $c.file))) { Warn ($c.file + ": " + $c.reason) }
        }
    }
}

function Install-Mods([string]$Runner, $Mods) {
    Say ""
    Say ("Installing into " + $Runner) "Cyan"
    $running = Test-GameRunning $Runner
    $rec = Read-Record $Runner
    $done = 0
    foreach ($m in $Mods) {
        Say ("  {0} {1}" -f $m.name, $m.version)
        $hasPlugins = @($m.files | Where-Object { $_.folder -eq "plugins" }).Count -gt 0
        $pluginsOk = $true
        if ($running -and $hasPlugins) {
            Warn ("the game is running: plugins (.asi) can only be replaced with the game closed")
            if (Ask "    Close the game now, then press Y to go on (N installs the scripts only)" $true) {
                $running = Test-GameRunning $Runner
                if ($running) { Warn "the game is still running: the plugins are skipped"; $pluginsOk = $false }
            } else { $pluginsOk = $false }
        }
        # conflicts: research builds and other plugins that hook the same game functions
        foreach ($c in @($m.conflicts)) {
            $cf = Join-Path $Runner $c.file
            if (Test-Path -LiteralPath $cf) {
                Warn ($c.file + ": " + $c.reason)
                if ($pluginsOk -and (Ask ("    Move " + $c.file + " to the backup?") $true)) {
                    $b = Move-ToBackup $Runner $cf
                    Ok ("moved " + $c.file + " to " + $b)
                }
            }
        }
        # data from older file names
        foreach ($d in @($m.data_migrate)) {
            $from = Join-Path $Runner $d.from
            $to = Join-Path $Runner $d.to
            if ((Test-Path -LiteralPath $from) -and -not (Test-Path -LiteralPath $to)) {
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
                Copy-Item -LiteralPath $from -Destination $to
                Ok ("took over your data: " + $d.from + " -> " + $d.to)
            }
        }
        $files = @()
        $quiet = 0 # pictures: counted, not listed one by one
        $ok = $true
        foreach ($f in $m.files) {
            if (-not (Test-FileWanted $Runner $f)) {
                # the setting was changed since the last time
                $gone = Join-Path $Runner (Join-Path $f.folder $f.name)
                if (Test-Path -LiteralPath $gone) { [void](Move-ToBackup $Runner $gone); Ok ("removed " + $f.name + " (" + $f.only_if.note_off + ")") }
                continue
            }
            if ($f.PSObject.Properties["only_if"]) { Ok $f.only_if.note_on }
            if ($f.folder -eq "plugins" -and -not $pluginsOk) { Warn ("skipped " + $f.name); $ok = $false; continue }
            $src = Join-Path $Here $f.source
            $dir = Join-Path $Runner $f.folder
            $dest = Join-Path $dir $f.name
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            foreach ($o in @($f.old_names)) {
                if (-not $o) { continue }
                $of = Join-Path $dir $o
                if (Test-Path -LiteralPath $of) {
                    $b = Move-ToBackup $Runner $of
                    Ok ("removed old file " + $o + " (backup: " + $b + ")")
                }
            }
            if (Test-Path -LiteralPath $dest) {
                if ((Get-FileHashText $dest) -eq (Get-FileHashText $src)) {
                    if ($f.quiet) { $quiet += 1 } else { Ok ($f.folder + "\" + $f.name + " is already this version") }
                    $files += (Join-Path $f.folder $f.name)
                    continue
                }
                [void](Backup-File $Runner $dest)
            }
            try {
                Copy-Item -LiteralPath $src -Destination $dest -Force
                if ((Get-FileHashText $dest) -ne (Get-FileHashText $src)) { throw "copy does not match" }
                if ($f.quiet) { $quiet += 1 } else { Ok ($f.folder + "\" + $f.name) }
                $files += (Join-Path $f.folder $f.name)
            } catch {
                Fail ($f.folder + "\" + $f.name + ": " + $_.Exception.Message)
                $ok = $false
            }
        }
        if ($quiet -gt 0) { Ok ("" + $quiet + " pictures") }
        $entry = [pscustomobject]@{ version = $m.version; files = $files; installed = (Get-Date -Format "yyyy-MM-dd HH:mm"); complete = $ok }
        if ($rec.mods.PSObject.Properties[$m.id]) { $rec.mods.($m.id) = $entry } else { $rec.mods | Add-Member -NotePropertyName $m.id -NotePropertyValue $entry }
        if ($ok) { $done++ } else { Warn ($m.name + " is not complete: run the installer again with the game closed") }
    }
    Save-Record $Runner $rec
    if ($script:BackupDirs.ContainsKey($Runner)) { Say ("  Backup of replaced files: " + $script:BackupDirs[$Runner]) }
    return $done
}

function Uninstall-Mods([string]$Runner, $Mods) {
    Say ""
    Say ("Removing from " + $Runner) "Cyan"
    $running = Test-GameRunning $Runner
    $rec = Read-Record $Runner
    foreach ($m in $Mods) {
        Say ("  " + $m.name)
        $names = @()
        foreach ($f in $m.files) {
            $names += [pscustomobject]@{ folder = $f.folder; name = $f.name; quiet = [bool]$f.quiet }
            foreach ($o in @($f.old_names)) { if ($o) { $names += [pscustomobject]@{ folder = $f.folder; name = $o; quiet = $false } } }
        }
        $left = $false
        $quiet = 0
        $dirs = @()
        foreach ($n in $names) {
            $file = Join-Path $Runner (Join-Path $n.folder $n.name)
            if (-not (Test-Path -LiteralPath $file)) { continue }
            if ($running -and $n.folder -eq "plugins") { Warn ("the game is running: " + $n.name + " stays until you close it and run this again"); $left = $true; continue }
            $b = Move-ToBackup $Runner $file
            if ($n.quiet) { $quiet += 1; $dirs += (Join-Path $Runner $n.folder) } else { Ok ("removed " + $n.folder + "\" + $n.name) }
        }
        if ($quiet -gt 0) {
            Ok ("removed " + $quiet + " pictures")
            foreach ($d in @($dirs | Select-Object -Unique)) { # the picture folder, if nothing else is in it
                if ((Test-Path -LiteralPath $d) -and @(Get-ChildItem -LiteralPath $d -Force).Count -eq 0) { Remove-Item -LiteralPath $d }
            }
        }
        $data = @($m.data | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $Runner $_)) })
        if ($data.Count -gt 0) {
            $keep = $KeepData -or (Ask ("    Keep your saved settings and places (" + ($data -join ", ") + ")?") $true)
            if (-not $keep) {
                foreach ($d in $data) { [void](Move-ToBackup $Runner (Join-Path $Runner $d)); Ok ("removed " + $d) }
            } else { Ok "kept your saved data" }
        }
        if (-not $left -and $rec.mods.PSObject.Properties[$m.id]) { $rec.mods.PSObject.Properties.Remove($m.id) }
    }
    Save-Record $Runner $rec
    if ($script:BackupDirs.ContainsKey($Runner)) { Say ("  Everything removed is in " + $script:BackupDirs[$Runner]) }
}

$GitHub = "https://github.com/Patasnijak/fish-basket"

function Show-Banner {
    $art = @(
        ' _____     _______        _____ _   _ _____     _         _  __',
        '|  __ \ /\|__   __|/\    / ____| \ | |_   _|   | |  /\   | |/ /',
        '| |__) /  \  | |  /  \  | (___ |  \| | | |     | | /  \  | '' /',
        '|  ___/ /\ \ | | / /\ \  \___ \| . ` | | | _   | |/ /\ \ |  <',
        '| |  / ____ \| |/ ____ \ ____) | |\  |_| || |__| / ____ \| . \',
        '|_| /_/    \_\_/_/    \_\_____/|_| \_|_____\____/_/    \_\_|\_\'
    )
    $line = "  " + ("=" * 68)
    Write-Host ""
    Write-Host $line -ForegroundColor DarkYellow
    foreach ($l in $art) { Write-Host ("  " + $l) -ForegroundColor Yellow }
    Write-Host ""
    Write-Host ("          M O D S   -   1-Click Installer " + $InstallerVersion) -ForegroundColor White
    Write-Host $line -ForegroundColor DarkYellow
    Write-Host ("  GitHub : " + $GitHub) -ForegroundColor Gray
    Write-Host ""
}

# ---------------------------------------------------------------- main

Write-Log ("---- Install-Patasnijak " + $InstallerVersion + " started in " + $Here)
Show-Banner
Write-Log ("Patasnijak mod installer " + $InstallerVersion)

$mods = Get-Mods
if ($mods.Count -eq 0) {
    Fail "no mods found next to this installer (*.patasnijak.json). Unpack the whole download first."
    exit 1
}
Say ("  Mods in this download: " + (($mods | ForEach-Object { $_.name + " " + $_.version }) -join ", "))

$runners = @()
if ($Path.Count -gt 0) {
    foreach ($p in $Path) {
        if (-not (Test-Runner $p) -and (Test-Runner (Join-Path $p "bin"))) { $p = Join-Path $p "bin" }
        if (Test-Runner $p) { $runners += ([System.IO.Path]::GetFullPath($p)).TrimEnd('\', '/') }
        else { Fail ($p + " is not a runner folder with VISE (no vise_core.dll / plugins\vise-luau.asi next to an .exe)") }
    }
} else {
    $runners = Find-Runners
    if ($env:PATASNIJAK_SEARCH -or [System.Environment]::OSVersion.Platform -eq "Win32NT") {
        Say ("  Looking for runners with VISE on your drives (up to " + $SearchSeconds + " seconds) ...")
        $more = Find-ViseOnDrives $runners
        $runners = @($runners) + @($more)
    }
    # a folder the player types in (another folder) is not checked for this: that is on purpose
    foreach ($c in @($runners | Where-Object { Test-BackupPath $_ })) { Warn ("left alone, it looks like a backup: " + $c) }
    $runners = @($runners | Where-Object { -not (Test-BackupPath $_) })
}

if ($Path.Count -gt 0 -and $runners.Count -eq 0) { exit 1 }
if ($runners.Count -eq 0 -and -not $Yes) {
    Warn "no runner folder with VISE found automatically."
    $p = Read-RunnerFolder
    if ($p) { $runners = @($p) }
}
if ($runners.Count -eq 0) { Fail "nothing to do."; exit 1 }

Say ""
Say "  Runner folders with VISE:"
foreach ($r in $runners) { # (no numbers: they are asked for further down)
    $note = if ((Get-NewVodka) -and (Test-OldVodka $r)) { ", old build, no longer used" } else { "" }
    Say ("    - {0}: {1}  (VISE {2}{3})" -f (Get-RunnerName $r), $r, (Get-ViseVersion $r), $note)
}

if (-not $Action) {
    Write-Host ""
    Write-Host "  What would you like to do?" -ForegroundColor White
    Write-Host ""
    Write-Host "    [1] Install / Update        (mods from this download into your runner)" -ForegroundColor Green
    Write-Host "    [2] Uninstall               (removes only these mods; backup kept)" -ForegroundColor Yellow
    Write-Host "    [3] Show what is installed" -ForegroundColor Cyan
    Write-Host ("    [4] Open GitHub             (" + $GitHub + ")") -ForegroundColor Cyan
    Write-Host "    [0] Exit" -ForegroundColor DarkGray
    Write-Host ""
    $choice = Read-Host "  Select an option [1-4, 0 to exit]"
    switch ($choice.Trim()) {
        "1" { $Action = "install" }
        "2" { $Action = "uninstall" }
        "3" { $Action = "status" }
        "4" { try { Start-Process $GitHub } catch { Say ("  " + $GitHub) }; exit 0 }
        default { exit 0 }
    }
}

if ($Action -eq "install" -and $Path.Count -eq 0) {
    $newVodka = Get-NewVodka
    if ($newVodka) {
        $old = @($runners | Where-Object { Test-OldVodka $_ })
        if ($old.Count -gt 0) {
            Say ""
            Warn ("VODKA now runs from " + $newVodka)
            Warn "the old build folder is skipped, AmericasLauncher no longer starts it."
            $runners = @($runners | Where-Object { -not (Test-OldVodka $_) })
        }
        if (-not (Test-Runner $newVodka)) {
            Say ""
            Fail ("VISE is not installed in " + $newVodka + " yet.")
            Say "  Run Install-VISE.cmd, choose that folder, then start this installer again."
            if ($runners.Count -eq 0) { exit 1 }
        }
    }
}

$targets = $runners
if ($Path.Count -eq 0 -and -not $All -and $Action -ne "status" -and -not $Yes) {
    # always ask, also with only one: it may not be the runner the player starts
    Say ""
    Say $(if ($Action -eq "install") { "  Install into which runner? Choose the one you play with:" } else { "  Remove from which runner?" }) "White"
    for ($i = 0; $i -lt $runners.Count; $i++) { Say ("    [{0}] {1}: {2}" -f ($i + 1), (Get-RunnerName $runners[$i]), $runners[$i]) }
    if ($runners.Count -gt 1) { Say "    [A] all of them" }
    Say "    [O] another folder"
    $targets = @()
    while ($targets.Count -eq 0) {
        $pick = (Read-Host $(if ($runners.Count -eq 1) { "  Number or letter (Enter = 1)" } else { "  Number or letter" })).Trim()
        if ($pick -eq "" -and $runners.Count -eq 1) { $pick = "1" }
        if ($pick -eq "" -or $pick -eq "0") { Say "  Nothing changed."; exit 0 }
        if ($pick -match '^[Aa]$') { $targets = @($runners) }
        elseif ($pick -match '^[Oo]$') { $p = Read-RunnerFolder; if ($p) { $targets = @($p) } else { Say "  Nothing changed."; exit 0 } }
        elseif ($pick -match '^\d{1,3}$' -and [int]$pick -ge 1 -and [int]$pick -le $runners.Count) { $targets = @($runners[[int]$pick - 1]) }
    }
}

$exitCode = 0
foreach ($r in $targets) {
    try {
        switch ($Action) {
            "status" { Show-Status $r $mods }
            "install" {
                $n = Install-Mods $r $mods
                Copy-OldSettings $r
                Repair-Drawing $r $mods
                if ($n -lt $mods.Count) { $exitCode = 2 }
            }
            "uninstall" { Uninstall-Mods $r $mods }
        }
    } catch {
        Fail ($r + ": " + $_.Exception.Message)
        $exitCode = 1
    }
}
Say ""
if ($Action -eq "install" -and $exitCode -eq 0) {
    Say "Done. Installed for:" "Green"
    foreach ($r in $targets) { Say ("  " + (Get-RunnerName $r) + "  (" + $r + ")") "Green" }
    Say "Start the game with that runner and load your save. The mod does nothing in any other one." "Green"
} elseif ($Action -ne "status") {
    Say "Done. Details: Patasnijak-Install.log" "Green"
}
Write-Log ("---- finished with code " + $exitCode)
exit $exitCode
