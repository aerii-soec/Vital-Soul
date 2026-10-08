param(
    [string]$GodotPath = 'D:\godot\Godot_v4.7.2-stable_win64_console.exe',
    [int]$Port = (Get-Random -Minimum 28001 -Maximum 38000)
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path -Parent $PSScriptRoot
$testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('vital-soul-rooms-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testDirectory | Out-Null
$participants = @{}
$encoding = New-Object System.Text.UTF8Encoding($false)
function Start-Peer([string]$role) {
    $arguments = @('--headless', '--path', ('"' + $projectPath + '"'), '--script', 'res://tests/multiplayer_peer_test.gd', '--', ('--test-role=' + $role), ('"--test-dir=' + $testDirectory + '"'), ('--test-port=' + $Port))
    $participants[$role] = Start-Process -FilePath $GodotPath -ArgumentList $arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $testDirectory ($role + '.log')) -RedirectStandardError (Join-Path $testDirectory ($role + '.errors'))
    $null = $participants[$role].Handle
}
function Read-State([string]$role) {
    $path = Join-Path $testDirectory ($role + '.json')
    for ($attempt = 0; $attempt -lt 5; $attempt++) {
        if (Test-Path -LiteralPath $path) {
            try { return (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json) } catch { }
        }
        Start-Sleep -Milliseconds 15
    }
    return $null
}
function Send-Command([string]$role, [string]$command) {
    $path = Join-Path $testDirectory ($role + '.command')
    $deadline = [DateTime]::UtcNow.AddSeconds(3)
    while (Test-Path -LiteralPath $path) {
        if ([DateTime]::UtcNow -gt $deadline) { throw 'Previous command was not consumed' }
        Start-Sleep -Milliseconds 30
    }
    [System.IO.File]::WriteAllText($path, $command, $encoding)
}
function Wait-Check([string]$description, [scriptblock]$condition, [int]$seconds = 12) {
    $deadline = [DateTime]::UtcNow.AddSeconds($seconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        if (& $condition) { Write-Output ('PASS: ' + $description); return }
        Start-Sleep -Milliseconds 100
    }
    throw ('Timed out: ' + $description)
}
function Assert-Check([bool]$condition, [string]$description) {
    if (-not $condition) { throw $description }
    Write-Output ('PASS: ' + $description)
}
function All-At([string]$node, [string[]]$roles) {
    foreach ($role in $roles) {
        $state = Read-State $role
        if (-not $state.dialogue.active -or -not $state.dialogue_visible -or $state.dialogue.node_id -ne $node) { return $false }
    }
    return $true
}
function All-In-Room([string]$room, [string[]]$roles) {
    foreach ($role in $roles) {
        $s = Read-State $role
        if ($s.world.room_id -ne $room -or $s.world.busy -or $s.world.room_count -ne 1 -or $s.world.fade_visible) { return $false }
    }
    return $true
}
function Face-Exit([string]$role, [bool]$north) {
    $peer = (Read-State $role).local_id.ToString()
    if ($north) {
        Send-Command 'host' ('PLACE ' + $peer + ' 320 90')
        Send-Command 'host' ('FACE ' + $peer + ' 0 -1')
    } else {
        Send-Command 'host' ('PLACE ' + $peer + ' 320 270')
        Send-Command 'host' ('FACE ' + $peer + ' 0 1')
    }
    Start-Sleep -Milliseconds 250
}
try {
    Start-Peer 'host'
    Wait-Check 'host lobby starts' { (Read-State 'host').in_lobby }
    foreach ($role in @('c1', 'c2')) {
        Start-Peer $role
        Wait-Check ($role + ' registered') { $s = Read-State $role; $s.state -eq 3 -and $s.lobby.($s.local_id.ToString()).registered }
        Send-Command $role 'READY 1'
    }
    Wait-Check 'party is ready' { (Read-State 'host').can_start }
    Send-Command 'host' 'START'
    Wait-Check 'initial room loaded for three players' { All-In-Room 'TestRoom' @('host','c1','c2') }
    Send-Command 'host' 'STORY_GLOBAL chapter int 7'
    $campaignId = (Read-State 'c1').story_player_id
    Send-Command 'host' ('STORY_PLAYER ' + $campaignId + ' stole_key bool true')
    Wait-Check 'story fixture replicated' { (Read-State 'c2').story.chapter -eq 7 -and (Read-State 'c2').campaign.players.$campaignId.stole_key }
    Send-Command 'c1' 'INTERACT north_exit'
    Start-Sleep -Milliseconds 250
    Assert-Check ((Read-State 'host').world.epoch -eq 0 -and -not (Read-State 'host').world.busy) 'out-of-range exit rejected'
    Send-Command 'c2' 'TRANSITION_LOCAL Lookout default'
    Start-Sleep -Milliseconds 150
    Assert-Check (-not (Read-State 'c2').transition_attempt -and (Read-State 'host').world.room_id -eq 'TestRoom') 'client cannot choose a destination directly'
    # Capture permanent avatar instances separately on each process.
    $original = @{}
    foreach ($role in @('host','c1','c2')) { $original[$role] = (Read-State $role).players }
    # Change a synchronized object so the round trip must restore room state.
    $hostId = (Read-State 'host').local_id.ToString()
    Send-Command 'host' ('PLACE ' + $hostId + ' 430 180')
    Send-Command 'host' ('FACE ' + $hostId + ' 1 0')
    Start-Sleep -Milliseconds 250
    Send-Command 'host' 'INTERACT switch'
    Wait-Check 'door/switch state changed before departure' { (Read-State 'c1').world.door_open }
    Face-Exit 'c1' $true
    $secondId = (Read-State 'c2').local_id.ToString()
    Send-Command 'host' ('PLACE ' + $secondId + ' 302 90')
    Send-Command 'host' ('FACE ' + $secondId + ' 0 -1')
    Send-Command 'c1' 'FADE_DURATION 1.0'
    Start-Sleep -Milliseconds 200
    Send-Command 'c1' 'INTERACT north_exit'
    Send-Command 'c2' 'INTERACT north_exit'
    Wait-Check 'host starts fade and waits for slower client' { $s = Read-State 'host'; $s.world.busy -and $s.world.phase -eq 1 -and $s.world.fade_visible }
    Send-Command 'c2' 'RAW_MOVEMENT'
    Start-Peer 'c3'
    Wait-Check 'join during transition arrives with party at Hall' { All-In-Room 'Hall' @('host','c1','c2','c3') }
    Assert-Check ((Read-State 'host').world.epoch -eq 1) 'competing exit requests create one room transition'
    foreach ($role in @('host','c1','c2','c3')) {
        $s = Read-State $role
        Assert-Check ($s.world.entry -eq 'south_entry' -and @($s.players.PSObject.Properties).Count -eq 4 -and $s.story.chapter -eq 7 -and $s.campaign.players.$campaignId.stole_key) ($role + ' keeps party/session/story at named entry')
        foreach ($avatar in $s.players.PSObject.Properties) {
            Assert-Check ($avatar.Value.position[1] -eq 272 -and $avatar.Value.authority -eq 1 -and $avatar.Value.input_authority -eq [int]$avatar.Name) ($role + ' authoritative avatar arrival')
        }
    }
    foreach ($role in $original.Keys) {
        $current = (Read-State $role).players
        foreach ($avatar in $original[$role].PSObject.Properties) {
            Assert-Check ($current.($avatar.Name).instance_id -eq $avatar.Value.instance_id -and $current.($avatar.Name).name -eq $avatar.Value.name) ($role + ' preserves avatar instance/name ' + $avatar.Name)
        }
    }
    Send-Command 'c1' 'FADE_DURATION 0.18'
    Face-Exit 'c1' $true
    Send-Command 'c1' 'EXIT_STALE north_exit 0 0'
    Start-Sleep -Milliseconds 250
    Assert-Check ((Read-State 'host').world.epoch -eq 1 -and -not (Read-State 'host').world.busy) 'old-room RPC cannot trigger the next room exit'
    Send-Command 'c1' 'INTERACT north_exit'
    Wait-Check 'party reaches third tiny room' { All-In-Room 'Lookout' @('host','c1','c2','c3') }
    Face-Exit 'host' $false
    Send-Command 'host' 'INTERACT south_exit'
    Wait-Check 'host returns party to Hall north entry' { (All-In-Room 'Hall' @('host','c1','c2','c3')) -and (Read-State 'host').world.entry -eq 'north_entry' }
    Face-Exit 'c2' $false
    Send-Command 'c2' 'FADE_DURATION 1.0'
    Send-Command 'c1' 'FADE_DURATION 1.0'
    Start-Sleep -Milliseconds 150
    Send-Command 'c2' 'INTERACT south_exit'
    Wait-Check 'return transition begins' { (Read-State 'host').world.busy }
    Send-Command 'c2' 'DISCONNECT'
    Wait-Check 'disconnect during fade allows destination to load' { $s = Read-State 'host'; $s.world.room_id -eq 'TestRoom' -and $s.world.phase -eq 3 }
    Send-Command 'c2' 'JOIN'
    Wait-Check 'rejoin during fade-in receives restored room, story and current entry' {
        $s = Read-State 'c2'
        return (All-In-Room 'TestRoom' @('host','c1','c2','c3')) -and @($s.players.PSObject.Properties).Count -eq 4 -and $s.world.door_open -and $s.world.entry -eq 'north_entry' -and $s.story.chapter -eq 7
    }
    Assert-Check ((Read-State 'host').world.door_open -and (Read-State 'c3').world.switch_active) 'revisited room restores authoritative object state'
    foreach ($role in @('host','c1','c3')) {
        $s = Read-State $role
        foreach ($avatar in $original[$role].PSObject.Properties) {
            if ($s.players.($avatar.Name)) { Assert-Check ($s.players.($avatar.Name).instance_id -eq $avatar.Value.instance_id) ($role + ' avatars survive round trip') }
        }
    }
    Face-Exit 'host' $true
    Send-Command 'c1' 'FADE_DURATION 1.0'
    Send-Command 'host' 'INTERACT north_exit'
    Wait-Check 'final fade starts' { (Read-State 'host').world.busy }
    Send-Command 'host' 'BACK'
    Wait-Check 'host return during fade tears down all sessions cleanly' {
        foreach ($role in @('host','c1','c2','c3')) { $s = Read-State $role; if (-not $s.in_menu -or $s.world_children -ne 0) { return $false } }
        return $true
    }
    foreach ($role in $participants.Keys) { Send-Command $role 'QUIT' }
    foreach ($role in $participants.Keys) {
        $process = $participants[$role]
        if (-not $process.WaitForExit(5000)) { throw ($role + ' did not quit') }
        $process.Refresh()
        Assert-Check ($process.ExitCode -eq 0) ($role + ' exits successfully')
        $errors = Get-Content -LiteralPath (Join-Path $testDirectory ($role + '.errors')) -Raw
        Assert-Check ([string]::IsNullOrWhiteSpace($errors)) ($role + ' has no Godot errors')
    }
    Write-Output ('PASS: multiplayer room transition suite. Logs: ' + $testDirectory)
} finally {
    foreach ($process in $participants.Values) { if (-not $process.HasExited) { Stop-Process -Id $process.Id } }
    Write-Output ('Room transition test logs: ' + $testDirectory)
}
