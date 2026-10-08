param(
    [string]$GodotPath = 'D:\godot\Godot_v4.7.2-stable_win64_console.exe',
    [int]$Port = (Get-Random -Minimum 28001 -Maximum 38000)
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path -Parent $PSScriptRoot
$testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('vital-soul-battle-' + [Guid]::NewGuid().ToString('N'))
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
            try {
                $snapshot = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
                if ($null -ne $snapshot) { return $snapshot }
            } catch { }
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
    $temporaryPath = $path + '.tmp'
    [System.IO.File]::WriteAllText($temporaryPath, $command, $encoding)
    Move-Item -LiteralPath $temporaryPath -Destination $path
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
function All-Phase([string]$phase, [string[]]$roles) {
    foreach ($role in $roles) { $s = Read-State $role; if (-not $s.battle.active -or -not $s.battle.visible -or $s.battle.phase_name -ne $phase) { return $false } }
    return $true
}
function Member($state, [int]$peer) {
    return @($state.battle.members | Where-Object { $_.peer_id -eq $peer })[0]
}
try {
    Start-Peer 'host'
    Wait-Check 'host lobby opens' { (Read-State 'host').in_lobby }
    foreach ($role in @('c1','c2','c3')) {
        Start-Peer $role
        Wait-Check ($role + ' registers') { $s = Read-State $role; $s.state -eq 3 -and $s.lobby.($s.local_id.ToString()).registered }
        Send-Command $role 'READY 1'
    }
    Wait-Check 'party ready' { (Read-State 'host').can_start }
    Send-Command 'host' 'START'
    Wait-Check 'four world avatars loaded' { $s = Read-State 'c3'; @($s.players.PSObject.Properties).Count -eq 4 }
    $clientId = [int](Read-State 'c1').local_id
    $otherId = [int](Read-State 'c2').local_id
    $thirdId = [int](Read-State 'c3').local_id
    Send-Command 'host' 'STORY_GLOBAL chapter int 9'
    Send-Command 'c1' 'BATTLE_BEGIN'
    Start-Sleep -Milliseconds 200
    Assert-Check (-not (Read-State 'c1').battle_attempt -and -not (Read-State 'host').battle.active) 'client cannot start an arbitrary battle'
    Send-Command 'c1' 'INTERACT dummy_encounter'
    Start-Sleep -Milliseconds 200
    Assert-Check (-not (Read-State 'host').battle.active) 'out-of-range battle interaction rejected'
    $beforePlayers = (Read-State 'host').players
    Send-Command 'host' ('PLACE ' + $clientId + ' 100 178')
    Send-Command 'host' ('FACE ' + $clientId + ' 0 -1')
    Send-Command 'host' 'BATTLE_DODGE_TIME 4.0'
    Start-Sleep -Milliseconds 250
    Send-Command 'c1' 'INTERACT dummy_encounter'
    Wait-Check 'validated client starts four-player shared command phase' { All-Phase 'COMMAND_SELECTION' @('host','c1','c2','c3') }
    Assert-Check ((Read-State 'host').battle.members.Count -eq 4) 'battle has one member per loaded peer'
    $battleId = (Read-State 'c1').battle.battle_id
    Send-Command 'c1' ('BATTLE_RAW ' + ($battleId - 1) + ' 1 0')
    Start-Sleep -Milliseconds 150
    Assert-Check ((Member (Read-State 'host') $clientId).command -eq -1) 'stale encounter command rejected'
    Send-Command 'c1' ('BATTLE_RAW ' + $battleId + ' 1 99')
    Start-Sleep -Milliseconds 150
    Assert-Check ((Member (Read-State 'host') $clientId).command -eq -1) 'invalid command rejected'
    Send-Command 'c1' ('BATTLE_RAW ' + $battleId + ' 1 0')
    Wait-Check 'duplicate command locks one choice' { (Member (Read-State 'host') $clientId).command -eq 0 }
    Assert-Check ((Member (Read-State 'host') $otherId).command -eq -1) 'client command cannot choose another players action'
    Send-Command 'host' 'BATTLE_COMMAND 1'
    Send-Command 'c2' 'BATTLE_COMMAND 3'
    Send-Command 'c3' 'BATTLE_COMMAND 0'
    Wait-Check 'host resolves FIGHT/ACT/DEFEND and starts dodge' { All-Phase 'DODGE' @('host','c1','c2','c3') }
    Assert-Check ((Read-State 'host').battle.enemy_health -eq 4) 'duplicate commands do not duplicate fight damage'
    $worldFrozen = (Read-State 'host').players
    $startSoul = (Read-State 'host').battle.positions.($clientId.ToString())
    Send-Command 'c1' 'MOVE 1 0'
    Send-Command 'c1' 'RAW_MOVEMENT'
    Wait-Check 'client dodge intent moves its soul on host and other clients' {
        $h = Read-State 'host'; $c = Read-State 'c2'
        return $h.battle.positions.($clientId.ToString())[0] -gt $startSoul[0] + 10 -and $c.battle.positions.($clientId.ToString())[0] -gt $startSoul[0] + 5
    }
    Send-Command 'c1' 'MOVE 0 0'
    $afterWorld = (Read-State 'host').players
    foreach ($actor in $worldFrozen.PSObject.Properties) {
        Assert-Check ($afterWorld.($actor.Name).position[0] -eq $actor.Value.position[0] -and $afterWorld.($actor.Name).position[1] -eq $actor.Value.position[1]) ('overworld actor frozen ' + $actor.Name)
    }
    $beforeOther = (Read-State 'host').battle.positions.($otherId.ToString())
    Send-Command 'c2' 'TOUCH 1 0'
    Start-Sleep -Milliseconds 100
    Assert-Check ([Math]::Abs((Read-State 'host').battle.positions.($otherId.ToString())[0] - $beforeOther[0]) -lt 1) 'hidden overworld joystick does not control a soul'
    Send-Command 'c2' 'TOUCH 0 0'
    Send-Command 'c2' 'BATTLE_TOUCH 1 0'
    Wait-Check 'battle touch joystick controls the local soul' { (Read-State 'host').battle.positions.($otherId.ToString())[0] -gt $beforeOther[0] + 5 }
    Send-Command 'c2' 'BATTLE_TOUCH 0 0'
    $beforeOther = (Read-State 'host').battle.positions.($otherId.ToString())
    Send-Command 'c2' 'MOVE -1 -1'
    Wait-Check 'second soul moves independently' { (Read-State 'host').battle.positions.($otherId.ToString())[0] -lt $beforeOther[0] - 5 }
    Send-Command 'c2' 'MOVE 0 0'
    Send-Command 'host' ('BATTLE_HIT ' + $clientId)
    Wait-Check 'host damage is identical on all clients' { foreach ($role in @('host','c1','c2','c3')) { if ((Member (Read-State $role) $clientId).health -ne 2) { return $false } }; return $true }
    Send-Command 'c1' ('BATTLE_HIT ' + $otherId)
    Start-Sleep -Milliseconds 100
    Assert-Check (-not (Read-State 'c1').battle_attempt -and (Member (Read-State 'host') $otherId).health -eq 3) 'client cannot apply damage'
    Send-Command 'host' ('BATTLE_HIT ' + $otherId)
    Start-Sleep -Milliseconds 100
    Assert-Check ((Member (Read-State 'host') $otherId).health -eq 3) 'DEFEND protects the host-owned member'
    Wait-Check 'host evaluates dodge and opens next turn' { (All-Phase 'COMMAND_SELECTION' @('host','c1','c2','c3')) -and (Read-State 'host').battle.turn -eq 2 }
    Send-Command 'c1' ('BATTLE_RAW ' + $battleId + ' 1 0')
    Start-Sleep -Milliseconds 100
    Assert-Check ((Member (Read-State 'host') $clientId).command -eq -1) 'old turn command cannot choose a new turn action'
    Send-Command 'host' 'BATTLE_COMMAND 0'
    Send-Command 'c1' 'BATTLE_COMMAND 2'
    Send-Command 'c2' 'BATTLE_COMMAND 0'
    Send-Command 'c3' 'DISCONNECT'
    Wait-Check 'disconnect removes missing choice and resolves ITEM on host' { $s = Read-State 'host'; $s.battle.members.Count -eq 3 -and (Member $s $clientId).items -eq 0 -and (Member $s $clientId).health -eq 3 }
    Send-Command 'c3' 'JOIN'
    Wait-Check 'rejoin receives current battle as spectator' { $s = Read-State 'c3'; $s.battle.active -and $s.battle.members.Count -eq 3 -and $s.battle.visible }
    $spectatorId = [int](Read-State 'c3').local_id
    Send-Command 'c3' 'BATTLE_COMMAND 0'
    Start-Sleep -Milliseconds 150
    Assert-Check (@((Read-State 'host').battle.members | Where-Object { $_.peer_id -eq $spectatorId }).Count -eq 0) 'spectator cannot add an action to current encounter'
    Wait-Check 'remaining party reaches turn three' { (All-Phase 'COMMAND_SELECTION' @('host','c1','c2','c3')) -and (Read-State 'host').battle.turn -eq 3 }
    Send-Command 'host' 'BATTLE_COMMAND 0'
    Send-Command 'c1' 'BATTLE_COMMAND 0'
    Send-Command 'c2' 'BATTLE_COMMAND 0'
    Wait-Check 'victory result is identical on all peers' { foreach ($role in @('host','c1','c2','c3')) { $s = Read-State $role; if ($s.battle.phase_name -ne 'END' -or $s.battle.outcome -ne 'victory') { return $false } }; return $true }
    Assert-Check ((Read-State 'host').battle_events.Count -eq 1 -and (Read-State 'c1').battle_events.Count -eq 0) 'important battle completion fires once on host'
    Send-Command 'c1' 'BATTLE_CLOSE'
    Start-Sleep -Milliseconds 100
    Assert-Check (-not (Read-State 'c1').battle_attempt -and (Read-State 'host').battle.active) 'client cannot close the shared battle'
    Send-Command 'host' 'BATTLE_CLOSE'
    Wait-Check 'host returns whole party to the same world/session' { foreach ($role in @('host','c1','c2','c3')) { $s = Read-State $role; if ($s.battle.active -or $s.battle.visible -or $s.world.room_id -ne 'TestRoom' -or $s.story.chapter -ne 9) { return $false } }; return $true }
    foreach ($actor in $worldFrozen.PSObject.Properties) {
        $current = (Read-State 'host').players.($actor.Name)
        if ($current) { Assert-Check ($current.instance_id -eq $actor.Value.instance_id) ('battle keeps existing world avatar ' + $actor.Name) }
    }
    Send-Command 'host' 'BATTLE_BEGIN'
    Wait-Check 'another encounter includes all current four peers' { $s = Read-State 'c3'; $s.battle.active -and $s.battle.members.Count -eq 4 -and $s.battle.battle_id -gt $battleId }
    Send-Command 'host' 'BACK'
    Wait-Check 'host menu exit cancels battle and session cleanly' { foreach ($role in @('host','c1','c2','c3')) { if (-not (Read-State $role).in_menu) { return $false } }; return $true }
    foreach ($role in $participants.Keys) { Send-Command $role 'QUIT' }
    foreach ($role in $participants.Keys) {
        $process = $participants[$role]
        if (-not $process.WaitForExit(5000)) { throw ($role + ' did not quit') }
        $process.Refresh()
        Assert-Check ($process.ExitCode -eq 0) ($role + ' exits successfully')
        $errors = Get-Content -LiteralPath (Join-Path $testDirectory ($role + '.errors')) -Raw
        Assert-Check ([string]::IsNullOrWhiteSpace($errors)) ($role + ' has no Godot errors')
    }
    Write-Output ('PASS: four-peer battle integration. Logs: ' + $testDirectory)
} finally {
    foreach ($process in $participants.Values) { if (-not $process.HasExited) { Stop-Process -Id $process.Id } }
    Write-Output ('Battle test logs: ' + $testDirectory)
}
