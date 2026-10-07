param(
    [string]$GodotPath = 'D:\godot\Godot_v4.7.2-stable_win64_console.exe',
    [int]$Port = (Get-Random -Minimum 18000 -Maximum 28000)
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path -Parent $PSScriptRoot
$testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('vital-soul-network-' + [Guid]::NewGuid().ToString('N'))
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
    [System.IO.File]::WriteAllText((Join-Path $testDirectory ($role + '.command')), $command, $encoding)
}
function Wait-Check([string]$description, [scriptblock]$condition, [int]$seconds = 12) {
    $deadline = [DateTime]::UtcNow.AddSeconds($seconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        if (& $condition) { Write-Output ('PASS: ' + $description); return }
        Start-Sleep -Milliseconds 100
    }
    throw ('Timed out: ' + $description)
}
function Player-Count($snapshot) {
    if ($null -eq $snapshot) { return -1 }
    return @($snapshot.players.PSObject.Properties).Count
}
function Assert-Check([bool]$condition, [string]$description) {
    if (-not $condition) { throw $description }
    Write-Output ('PASS: ' + $description)
}
function Near-Position($left, $right) {
    return ([Math]::Abs($left[0] - $right[0]) -lt 1.5 -and [Math]::Abs($left[1] - $right[1]) -lt 1.5)
}

try {
    Write-Output ('ENet integration tests on UDP ' + $Port)
    Start-Peer 'host'
    Wait-Check 'host opens a solo lobby with a ready host' { $s = Read-State 'host'; $null -ne $s -and $s.in_lobby -and $s.can_start -and @($s.lobby.PSObject.Properties).Count -eq 1 -and (Player-Count $s) -eq 0 }
    foreach ($role in @('c1', 'c2', 'c3')) {
        Start-Peer $role
        Wait-Check ($role + ' connects and registers its lobby record') { $s = Read-State $role; $null -ne $s -and $s.state -eq 3 -and $null -ne $s.lobby.($s.local_id.ToString()) -and $s.lobby.($s.local_id.ToString()).registered }
    }
    Wait-Check 'all four lobbies show four named players with a host indicator' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) {
            $s = Read-State $role
            if (@($s.lobby.PSObject.Properties).Count -ne 4 -or $s.lobby_rows.Count -ne 4 -or $s.lobby.'1'.name -ne 'Host' -or -not $s.lobby.'1'.host) { return $false }
        }
        return $true
    }
    Assert-Check (-not (Read-State 'host').can_start) 'host cannot start while clients are unready'
    Send-Command 'host' 'START'
    Send-Command 'c1' 'START'
    Start-Sleep -Milliseconds 200
    Assert-Check (-not (Read-State 'host').game_started -and -not (Read-State 'c1').last_start_result) 'unready host and client start attempts are rejected'
    $readyId = (Read-State 'c1').local_id.ToString()
    Send-Command 'c1' 'READY 1'
    Wait-Check 'client readiness and UI label update on every peer' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) { if (-not (Read-State $role).lobby.$readyId.ready) { return $false } }
        $s = Read-State 'c2'
        return @($s.lobby_rows | Where-Object { $_.name -like 'Client 1*' -and $_.ready -eq 'Ready' }).Count -eq 1
    }
    Send-Command 'c1' 'READY 0'
    Wait-Check 'client can toggle back to not ready' { -not (Read-State 'host').lobby.$readyId.ready }
    $oldLobbyId = (Read-State 'c3').local_id.ToString()
    Send-Command 'c3' 'BACK'
    Wait-Check 'lobby Return to Menu disconnects the client' { $s = Read-State 'c3'; $s.state -eq 0 -and $s.in_menu -and $s.world_children -eq 0 }
    Wait-Check 'lobby model and UI remove the disconnected client' {
        foreach ($role in @('host', 'c1', 'c2')) {
            $s = Read-State $role
            if (@($s.lobby.PSObject.Properties).Count -ne 3 -or $s.lobby_rows.Count -ne 3 -or $null -ne $s.lobby.$oldLobbyId) { return $false }
        }
        return $true
    }
    Send-Command 'c3' 'JOIN'
    Wait-Check 'rejoining client appears unready in the lobby' {
        $s = Read-State 'c3'
        return $s.state -eq 3 -and @($s.lobby.PSObject.Properties).Count -eq 4 -and -not $s.lobby.($s.local_id.ToString()).ready
    }
    Start-Peer 'c4'
    Wait-Check 'fifth participant is rejected from a full lobby' { $s = Read-State 'c4'; $null -ne $s -and $s.state -eq 0 -and $s.status -ne 'Offline' -and $s.in_menu } 14
    Assert-Check (@((Read-State 'host').lobby.PSObject.Properties).Count -eq 4) 'lobby stays capped at four'
    foreach ($role in @('c1', 'c2', 'c3')) { Send-Command $role 'READY 1' }
    Wait-Check 'host can start only after all clients are ready' { (Read-State 'host').can_start }
    Send-Command 'host' 'START'
    Wait-Check 'all four peers load gameplay before host spawning' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) {
            $s = Read-State $role
            if ((Player-Count $s) -ne 4 -or -not $s.simulation_started -or $s.in_lobby) { return $false }
        }
        return $true
    }
    foreach ($role in @('host', 'c1', 'c2', 'c3')) {
        $snapshot = Read-State $role
        foreach ($property in $snapshot.players.PSObject.Properties) {
            $p = $property.Value
            Assert-Check ($p.authority -eq 1 -and $p.sync_authority -eq 1 -and $p.input_authority -eq [int]$property.Name) ($role + ': host owns body/state, correct peer owns input for ' + $property.Name)
        }
    }
    Send-Command 'host' 'DUPLICATE'
    Start-Sleep -Milliseconds 250
    Assert-Check ((Player-Count (Read-State 'host')) -eq 4) 'repeated spawn requests do not duplicate players'
    $before = Read-State 'host'
    Send-Command 'host' 'MOVE 1 0'
    Wait-Check 'host local input moves host Player' { $s = Read-State 'host'; $s.players.'1'.position[0] -gt ($before.players.'1'.position[0] + 12) }
    Send-Command 'host' 'MOVE 0 0'
    Wait-Check 'host stops moving' { $s = Read-State 'host'; -not $s.players.'1'.moving }
    $after = Read-State 'host'
    foreach ($property in $before.players.PSObject.Properties) {
        if ($property.Name -ne '1') { Assert-Check (Near-Position $property.Value.position $after.players.($property.Name).position) ('host input leaves remote Player ' + $property.Name + ' stationary') }
    }
    $clientId = (Read-State 'c1').local_id.ToString()
    $before = Read-State 'host'
    Send-Command 'c1' 'MOVE 0 -1'
    Wait-Check 'client input moves its Player on the host' { $s = Read-State 'host'; $s.players.$clientId.position[1] -lt ($before.players.$clientId.position[1] - 12) }
    Wait-Check 'client movement state and facing replicate to another client' { $s = Read-State 'c2'; $s.players.$clientId.moving -and $s.players.$clientId.facing[1] -eq -1 -and $s.players.$clientId.animation -eq 'walk_up' }
    Send-Command 'c1' 'MOVE 0 0'
    Wait-Check 'client idle state replicates' { $s = Read-State 'c2'; -not $s.players.$clientId.moving -and $s.players.$clientId.animation -eq 'idle_up' }
    $after = Read-State 'host'
    foreach ($property in $before.players.PSObject.Properties) {
        if ($property.Name -ne $clientId) { Assert-Check (Near-Position $property.Value.position $after.players.($property.Name).position) ('client input leaves other Player ' + $property.Name + ' stationary') }
    }
    Wait-Check 'position agrees on all instances after movement' {
        $hostState = Read-State 'host'
        foreach ($role in @('c1', 'c2', 'c3')) {
            $s = Read-State $role
            if (-not (Near-Position $hostState.players.$clientId.position $s.players.$clientId.position)) { return $false }
        }
        return $true
    }
    $before = (Read-State 'host').players.'1'.position
    Send-Command 'c1' 'SPOOF'
    Start-Sleep -Milliseconds 250
    Assert-Check (Near-Position $before (Read-State 'host').players.'1'.position) 'host rejects input submitted for another Player'
    Send-Command 'c1' 'MOVE 1 0'
    Wait-Check 'client moves before input timeout test' { $s = Read-State 'host'; $s.players.$clientId.moving }
    Send-Command 'c1' 'STALE'
    Wait-Check 'missing input heartbeat stops host simulation' { $s = Read-State 'host'; -not $s.players.$clientId.moving }
    Send-Command 'c1' 'MOVE 0 0'
    Start-Sleep -Milliseconds 100
    Send-Command 'c1' 'RESUME'
    $touchId = (Read-State 'c2').local_id.ToString()
    $before = Read-State 'host'
    Send-Command 'c2' 'TOUCH 1 0'
    Wait-Check 'mobile joystick controls its own network Player' { $s = Read-State 'host'; $s.players.$touchId.position[0] -gt ($before.players.$touchId.position[0] + 12) }
    Send-Command 'c2' 'TOUCH 0 0'
    Wait-Check 'mobile network Player stops on thumb release' { $s = Read-State 'host'; -not $s.players.$touchId.moving }
    $after = Read-State 'host'
    foreach ($property in $before.players.PSObject.Properties) {
        if ($property.Name -ne $touchId) { Assert-Check (Near-Position $property.Value.position $after.players.($property.Name).position) ('touch input leaves other Player ' + $property.Name + ' stationary') }
    }
    # Concurrent intent and visual smoothing without changing authoritative bodies.
    $c1Id = (Read-State 'c1').local_id.ToString()
    $c2Id = (Read-State 'c2').local_id.ToString()
    $c3Id = (Read-State 'c3').local_id.ToString()
    Send-Command 'c2' 'RESET_SMOOTH'
    Start-Sleep -Milliseconds 150
    $before = Read-State 'host'
    Send-Command 'c1' 'MOVE 0 -1'
    Send-Command 'c2' 'MOVE 0 1'
    Send-Command 'c3' 'MOVE 1 0'
    Wait-Check 'three client Players move simultaneously on the host' {
        $s = Read-State 'host'
        return $s.players.$c1Id.position[1] -lt ($before.players.$c1Id.position[1] - 12) -and $s.players.$c2Id.position[1] -gt ($before.players.$c2Id.position[1] + 12) -and $s.players.$c3Id.position[0] -gt ($before.players.$c3Id.position[0] + 12)
    }
    foreach ($role in @('c1','c2','c3')) { Send-Command $role 'MOVE 0 0' }
    Wait-Check 'all simultaneous Players stop' { $s = Read-State 'host'; -not $s.players.$c1Id.moving -and -not $s.players.$c2Id.moving -and -not $s.players.$c3Id.moving }
    Assert-Check ((Read-State 'c2').smoothed_frames -ge 2) 'client visuals move between host snapshot arrivals'
    Wait-Check 'every client starts with identical closed/off/uncollected room state' {
        foreach ($role in @('host','c1','c2','c3')) {
            $s = Read-State $role
            if ($null -eq $s.world.room_authority -or $s.world.room_authority -ne 1 -or $s.world.door_open -or $s.world.switch_active -or $s.world.collected -or $s.world.room_count -ne 1) { return $false }
        }
        return $true
    }
    Send-Command 'c1' 'INTERACT switch'
    Start-Sleep -Milliseconds 250
    Assert-Check (-not (Read-State 'host').world.switch_active) 'host rejects an out-of-range client interaction'
    Send-Command 'host' ('PLACE ' + $c1Id + ' 425 180')
    Wait-Check 'interaction actor reaches the switch on all snapshots' { $s = Read-State 'c1'; Near-Position $s.players.$c1Id.position @(425,180) }
    Send-Command 'c1' 'INTERACT_KEY'
    Wait-Check 'shared Interact action opens door and activates switch on every peer' {
        foreach ($role in @('host','c1','c2','c3')) {
            $s = Read-State $role
            if (-not $s.world.door_open -or -not $s.world.switch_active -or -not $s.world.door_collision_disabled) { return $false }
        }
        return $true
    }
    Send-Command 'host' ('PLACE ' + $c2Id + ' 500 180')
    Wait-Check 'doorway occupant is authoritative' { $s = Read-State 'host'; Near-Position $s.players.$c2Id.position @(500,180) }
    Start-Sleep -Milliseconds 200
    Send-Command 'c1' 'INTERACT switch'
    Start-Sleep -Milliseconds 250
    Assert-Check ((Read-State 'host').world.door_open -and (Read-State 'host').world.switch_active) 'occupied doorway cannot close or desynchronize the linked switch'
    Send-Command 'host' ('PLACE ' + $c2Id + ' 400 138')
    Wait-Check 'collector reaches authoritative pickup range' { $s = Read-State 'c2'; Near-Position $s.players.$c2Id.position @(400,138) }
    Send-Command 'host' ('FACE ' + $c2Id + ' 0 -1')
    Wait-Check 'collector faces its InteractionArea toward the pickup' { $s = Read-State 'c2'; $s.players.$c2Id.facing[1] -eq -1 }
    Send-Command 'c2' 'INTERACT collectible'
    Wait-Check 'collection is visible identically on every peer' {
        foreach ($role in @('host','c1','c2','c3')) {
            $s = Read-State $role
            if (-not $s.world.collected -or $s.world.collectible_visible) { return $false }
        }
        return $true
    }
    Start-Sleep -Milliseconds 200
    Send-Command 'host' ('FACE ' + $c2Id + ' 0 -1')
    Wait-Check 'collector faces its InteractionArea toward the pickup' { $s = Read-State 'c2'; $s.players.$c2Id.facing[1] -eq -1 }
    Send-Command 'c2' 'INTERACT collectible'
    Start-Sleep -Milliseconds 200
    Assert-Check ((Read-State 'host').world.collected) 'duplicate pickup cannot undo collection'
    $oldId = (Read-State 'c3').local_id.ToString()
    Send-Command 'c3' 'BACK'
    Wait-Check 'gameplay Return to Menu disconnects the departing client' { $s = Read-State 'c3'; $s.state -eq 0 -and $s.in_menu -and $s.world_children -eq 0 }
    Wait-Check 'departing Player despawns on host and remaining clients' {
        foreach ($role in @('host', 'c1', 'c2')) {
            $s = Read-State $role
            if ((Player-Count $s) -ne 3 -or $null -ne $s.players.$oldId) { return $false }
        }
        return $true
    }
    Send-Command 'c3' 'JOIN'
    Wait-Check 'late join enters the running World with current object state' {
        $s = Read-State 'c3'
        return $s.game_started -and $s.simulation_started -and (Player-Count $s) -eq 4 -and $s.world.door_open -and $s.world.switch_active -and $s.world.collected -and $s.world.door_collision_disabled -and -not $s.world.collectible_visible
    }
    Wait-Check 'all four instances converge after late-join spawning' {
        foreach ($role in @('host','c1','c2','c3')) { if ((Player-Count (Read-State $role)) -ne 4) { return $false } }
        return $true
    }
    Start-Sleep -Milliseconds 200
    Send-Command 'c1' 'INTERACT switch'
    Wait-Check 'deactivation and door closing replicate to the late joiner too' {
        foreach ($role in @('host','c1','c2','c3')) {
            $s = Read-State $role
            if ($s.world.door_open -or $s.world.switch_active -or $s.world.door_collision_disabled -or -not $s.world.collected) { return $false }
        }
        return $true
    }
    Send-Command 'host' ('PLACE ' + $c2Id + ' 480 180')
    Wait-Check 'door collision actor is positioned' { $s = Read-State 'c2'; Near-Position $s.players.$c2Id.position @(480,180) }
    Send-Command 'c2' 'MOVE 1 0'
    Start-Sleep -Milliseconds 350
    $blockedX = (Read-State 'host').players.$c2Id.position[0]
    Assert-Check ($blockedX -ge 481 -and $blockedX -le 483.2) 'closed synchronized door physically blocks host-simulated movement'
    Send-Command 'c2' 'MOVE 0 0'
    Wait-Check 'door collision actor stops' { -not (Read-State 'host').players.$c2Id.moving }
    Send-Command 'c2' 'INTERACT door'
    Wait-Check 'direct door interaction updates door and linked switch everywhere' {
        foreach ($role in @('host','c1','c2','c3')) {
            $s = Read-State $role
            if (-not $s.world.door_open -or -not $s.world.switch_active -or -not $s.world.door_collision_disabled) { return $false }
        }
        return $true
    }
    Send-Command 'c2' 'MOVE 1 0'
    Wait-Check 'opened synchronized door allows passage' { (Read-State 'host').players.$c2Id.position[0] -gt 520 }
    Send-Command 'c2' 'MOVE 0 0'
    Wait-Check 'door passage actor stops' { -not (Read-State 'host').players.$c2Id.moving }
    # Read-only sign feedback belongs only to the requesting client.
    Send-Command 'host' ('PLACE ' + $c1Id + ' 210 138')
    Start-Sleep -Milliseconds 100
    Send-Command 'host' ('FACE ' + $c1Id + ' 0 -1')
    Wait-Check 'local interaction indicator selects the sign' { $s = Read-State 'c1'; $s.players.$c1Id.target_id -eq 'sign' -and $s.players.$c1Id.indicator_visible }
    Send-Command 'c1' 'READ_SIGN'
    Wait-Check 'sign opens local feedback without broadcasting a dialogue' { (Read-State 'c1').sign_open }
    Assert-Check (-not (Read-State 'host').sign_open -and -not (Read-State 'c2').sign_open -and -not (Read-State 'c3').sign_open) 'other clients do not receive sign UI'
    Send-Command 'c1' 'CLOSE_SIGN'
    Wait-Check 'closing the sign restores local controls' { -not (Read-State 'c1').sign_open }
    Send-Command 'host' ('PLACE ' + $c1Id + ' 425 180')
    Start-Sleep -Milliseconds 100
    Send-Command 'host' ('FACE ' + $c1Id + ' 1 0')
    Start-Sleep -Milliseconds 100
    Send-Command 'host' ('PLACE ' + $c2Id + ' 475 180')
    Start-Sleep -Milliseconds 100
    Send-Command 'host' ('FACE ' + $c2Id + ' -1 0')
    Wait-Check 'both client InteractionAreas reach the linked switch' {
        $a = Read-State 'c1'; $b = Read-State 'c2'
        return $a.players.$c1Id.target_id -eq 'switch' -and $b.players.$c2Id.target_id -eq 'switch'
    }
    Start-Sleep -Milliseconds 200
    $oldRevision = (Read-State 'host').world.switch_revision
    $oldState = (Read-State 'host').world.switch_active
    Send-Command 'c1' ('INTERACT_REV switch ' + $oldRevision)
    Send-Command 'c2' ('INTERACT_REV switch ' + $oldRevision)
    Wait-Check 'competing client requests produce exactly one state transition' { (Read-State 'host').world.switch_revision -eq ($oldRevision + 1) }
    Start-Sleep -Milliseconds 250
    foreach ($role in @('host','c1','c2','c3')) {
        $s = Read-State $role
        Assert-Check ($s.world.switch_revision -eq ($oldRevision + 1) -and $s.world.door_revision -eq ($oldRevision + 1) -and $s.world.switch_active -ne $oldState -and $s.world.door_open -eq $s.world.switch_active) ($role + ': linked transaction rejects stale conflicting results')
    }
    # Door versus linked switch shares the same transaction domain/revisions.
    Send-Command 'host' ('FACE ' + $c2Id + ' 1 0')
    Wait-Check 'second actor selects the linked door instead' { $s = Read-State 'c2'; $s.players.$c2Id.target_id -eq 'door' }
    Start-Sleep -Milliseconds 200
    $oldRevision = (Read-State 'host').world.switch_revision
    $oldState = (Read-State 'host').world.switch_active
    Send-Command 'c1' ('INTERACT_REV switch ' + $oldRevision)
    Send-Command 'c2' ('INTERACT_REV door ' + $oldRevision)
    Wait-Check 'door/switch conflict commits one linked result' { (Read-State 'host').world.door_revision -eq ($oldRevision + 1) }
    Start-Sleep -Milliseconds 250
    foreach ($role in @('host','c1','c2','c3')) {
        $s = Read-State $role
        Assert-Check ($s.world.switch_revision -eq ($oldRevision + 1) -and $s.world.door_revision -eq ($oldRevision + 1) -and $s.world.switch_active -ne $oldState -and $s.world.door_open -eq $s.world.switch_active) ($role + ': mixed-object conflict stays atomic')
    }
    Send-Command 'host' 'BACK'
    Wait-Check 'host shutdown returns every connected instance offline without ghosts' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) {
            $s = Read-State $role
            if ($s.state -ne 0 -or -not $s.in_menu -or $s.world_children -ne 0) { return $false }
        }
        return $true
    }
    Send-Command 'host' 'HOST'
    Wait-Check 'host can start a fresh solo lobby on the same port' { $s = Read-State 'host'; $s.can_start -and $s.in_lobby }
    Send-Command 'c1' 'JOIN'
    Wait-Check 'a client can join the restarted lobby' { @((Read-State 'host').lobby.PSObject.Properties).Count -eq 2 -and @((Read-State 'c1').lobby.PSObject.Properties).Count -eq 2 }
    Send-Command 'c1' 'READY 1'
    Wait-Check 'restarted lobby can become ready' { (Read-State 'host').can_start }
    Send-Command 'host' 'START'
    Wait-Check 'restarted session loads two Players without stale nodes' { (Player-Count (Read-State 'host')) -eq 2 -and (Player-Count (Read-State 'c1')) -eq 2 }
    foreach ($role in $participants.Keys) { Send-Command $role 'QUIT' }
    foreach ($process in $participants.Values) {
        if (-not $process.WaitForExit(5000)) { throw 'Test instance did not quit cleanly' }
        Assert-Check ($process.ExitCode -eq 0) 'test instance exited successfully'
    }
    foreach ($role in $participants.Keys) {
        $errors = Get-Content -LiteralPath (Join-Path $testDirectory ($role + '.errors')) -Raw
        Assert-Check ([string]::IsNullOrWhiteSpace($errors)) ($role + ': no Godot errors')
    }
    Write-Output 'PASS: multiplayer integration suite complete.'
} catch {
    foreach ($role in $participants.Keys) {
        Write-Output ('Diagnostics for ' + $role)
        Get-Content -LiteralPath (Join-Path $testDirectory ($role + '.errors')) -ErrorAction SilentlyContinue
        $s = Read-State $role
        if ($null -ne $s) { $s | ConvertTo-Json -Depth 6 -Compress }
    }
    throw
} finally {
    foreach ($process in $participants.Values) {
        if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force }
    }
    Write-Output ('Test logs: ' + $testDirectory)
}