# Install-Patasnijak.ps1 - installer for Patasnijak's VISE mods
# https://github.com/Patasnijak/fish-basket  (MIT)
#
# Finds your GTA VI runner folders with VISE, then installs, updates or removes
# the mods described by the *.patasnijak.json files next to this script.
# It only touches the files listed there (and their older names), and moves
# everything it replaces or removes into a backup folder first.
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
$InstallerVersion = "1.2.0"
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
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        try {
            if ($p.Path -and ([System.IO.Path]::GetDirectoryName($p.Path).ToLower() -eq $root)) { return $p.ProcessName }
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

# ---------------------------------------------------------------- actions

function Show-Status([string]$Runner, $Mods) {
    Say ""
    Say ("Runner: " + $Runner) "Cyan"
    Say ("  VISE " + (Get-ViseVersion $Runner))
    $running = Test-GameRunning $Runner
    if ($running) { Warn ("the game is running (" + $running + ")") }
    $rec = Read-Record $Runner
    foreach ($m in $Mods) {
        $entry = $rec.mods.PSObject.Properties[$m.id]
        $present = @($m.files | Where-Object { Test-Path -LiteralPath (Join-Path $Runner (Join-Path $_.folder $_.name)) })
        $old = @()
        foreach ($f in $m.files) {
            foreach ($o in @($f.old_names)) {
                if ($o -and (Test-Path -LiteralPath (Join-Path $Runner (Join-Path $f.folder $o)))) { $old += $o }
            }
        }
        if ($entry) {
            $v = $entry.Value.version
            $state = if ($v -eq $m.version) { "up to date" } else { "update available: $v -> $($m.version)" }
            Say ("  {0} {1} installed ({2}, {3} of {4} files)" -f $m.name, $v, $state, $present.Count, @($m.files).Count)
        } elseif ($present.Count -gt 0 -or $old.Count -gt 0) {
            Say ("  {0}: installed by hand ({1} of {2} files), the installer can take it over" -f $m.name, $present.Count, @($m.files).Count)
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
        $ok = $true
        foreach ($f in $m.files) {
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
                    Ok ($f.folder + "\" + $f.name + " is already this version")
                    $files += (Join-Path $f.folder $f.name)
                    continue
                }
                [void](Backup-File $Runner $dest)
            }
            try {
                Copy-Item -LiteralPath $src -Destination $dest -Force
                if ((Get-FileHashText $dest) -ne (Get-FileHashText $src)) { throw "copy does not match" }
                Ok ($f.folder + "\" + $f.name)
                $files += (Join-Path $f.folder $f.name)
            } catch {
                Fail ($f.folder + "\" + $f.name + ": " + $_.Exception.Message)
                $ok = $false
            }
        }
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
            $names += [pscustomobject]@{ folder = $f.folder; name = $f.name }
            foreach ($o in @($f.old_names)) { if ($o) { $names += [pscustomobject]@{ folder = $f.folder; name = $o } } }
        }
        $left = $false
        foreach ($n in $names) {
            $file = Join-Path $Runner (Join-Path $n.folder $n.name)
            if (-not (Test-Path -LiteralPath $file)) { continue }
            if ($running -and $n.folder -eq "plugins") { Warn ("the game is running: " + $n.name + " stays until you close it and run this again"); $left = $true; continue }
            $b = Move-ToBackup $Runner $file
            Ok ("removed " + $n.folder + "\" + $n.name)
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

$GitHub = "https://github.com/Patasnijak"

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
        if (Test-Runner $p) { $runners += ([System.IO.Path]::GetFullPath($p)).TrimEnd('\', '/') }
        else { Fail ($p + " is not a runner folder with VISE (no vise_core.dll / plugins\vise-luau.asi next to an .exe)") }
    }
} else {
    $runners = Find-Runners
}

if ($Path.Count -gt 0 -and $runners.Count -eq 0) { exit 1 }
if ($runners.Count -eq 0 -and -not $Yes) {
    Warn "no runner folder with VISE found automatically."
    $p = Read-Host "Paste the folder with your runner's .exe (the one with plugins and scripts), or press Enter to stop"
    if ($p) {
        $p = $p.Trim('"', ' ')
        if (Test-Runner $p) { $runners = @(([System.IO.Path]::GetFullPath($p)).TrimEnd('\', '/')) }
        else { Fail ($p + " is not a runner folder with VISE. Install VISE there first (Install-VISE.cmd).") }
    }
}
if ($runners.Count -eq 0) { Fail "nothing to do."; exit 1 }

Say ""
Say "  Runner folders with VISE:"
for ($i = 0; $i -lt $runners.Count; $i++) { Say ("    [{0}] {1}  (VISE {2})" -f ($i + 1), $runners[$i], (Get-ViseVersion $runners[$i])) }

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
        if ($runners.Count -gt 0) {
            Say ""
            Say "  Install into:"
            for ($i = 0; $i -lt $runners.Count; $i++) { Say ("    [{0}] {1}" -f ($i + 1), $runners[$i]) }
        }
    }
}

$targets = $runners
if ($runners.Count -gt 1 -and -not $All -and $Action -ne "status" -and -not $Yes) {
    $pick = Read-Host ("Which runner? Number, or A for all [1-{0}/A]" -f $runners.Count)
    if ($pick -match '^[Aa]') { $targets = $runners }
    elseif ($pick -match '^\d+$' -and [int]$pick -ge 1 -and [int]$pick -le $runners.Count) { $targets = @($runners[[int]$pick - 1]) }
    else { Fail "no runner chosen"; exit 1 }
}

$exitCode = 0
foreach ($r in $targets) {
    try {
        switch ($Action) {
            "status" { Show-Status $r $mods }
            "install" {
                $n = Install-Mods $r $mods
                Copy-OldSettings $r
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
    Say "Done. Start the game and load your save. vise.log shows each mod's ready line." "Green"
} elseif ($Action -ne "status") {
    Say "Done. Details: Patasnijak-Install.log" "Green"
}
Write-Log ("---- finished with code " + $exitCode)
exit $exitCode
