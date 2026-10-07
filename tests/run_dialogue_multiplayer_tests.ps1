param(
    [string]$GodotPath = 'D:\godot\Godot_v4.7.2-stable_win64_console.exe',
    [int]$Port = (Get-Random -Minimum 28001 -Maximum 38000)
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path -Parent $PSScriptRoot
$testDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('vital-soul-dialogue-' + [Guid]::NewGuid().ToString('N'))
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
try {
    Start-Peer 'host'
    Wait-Check 'solo host lobby' { (Read-State 'host').in_lobby }
    foreach ($role in @('c1', 'c2')) {
        Start-Peer $role
        Wait-Check ($role + ' registered') { $s = Read-State $role; $s.state -eq 3 -and $s.lobby.($s.local_id.ToString()).registered }
        Send-Command $role 'READY 1'
    }
    Wait-Check 'three-player lobby ready' { (Read-State 'host').can_start }
    Send-Command 'host' 'START'
    Wait-Check 'three-player world loaded' { $s = Read-State 'c2'; $s.simulation_started -and @($s.players.PSObject.Properties).Count -eq 3 }
    $driverId = (Read-State 'c1').local_id.ToString()
    $campaignId = (Read-State 'c1').story_player_id
    $otherCampaignId = (Read-State 'c2').story_player_id
    Assert-Check ($campaignId -ne $otherCampaignId -and $campaignId -ne $driverId -and $campaignId.Length -eq 32) 'campaign IDs are unique and independent of transport peers'
    Send-Command 'host' 'STORY_GLOBAL met_mira bool true'
    Send-Command 'host' 'STORY_GLOBAL chapter int 5'
    Send-Command 'host' 'STORY_GLOBAL route string north'
    Wait-Check 'host boolean, integer and string variables replicate' { $s = Read-State 'c2'; $s.story.met_mira -and $s.story.chapter -eq 5 -and $s.story.route -eq 'north' }
    Send-Command 'host' ('STORY_PLAYER ' + $campaignId + ' insulted_guard bool true')
    Send-Command 'host' ('STORY_PLAYER ' + $campaignId + ' inspected_trash_count int 4')
    Send-Command 'host' ('STORY_PLAYER ' + $campaignId + ' guard_reply string wary')
    Wait-Check 'per-player values replicate without affecting another player' {
        $s = Read-State 'c2'
        return $s.campaign.players.$campaignId.insulted_guard -and $s.campaign.players.$campaignId.inspected_trash_count -eq 4 -and $s.campaign.players.$campaignId.guard_reply -eq 'wary' -and -not $s.campaign.players.$otherCampaignId.insulted_guard
    }
    Send-Command 'c2' ('STORY_PLAYER ' + $campaignId + ' stole_key bool true')
    Start-Sleep -Milliseconds 250
    Assert-Check (-not (Read-State 'c2').story_write_accepted -and -not (Read-State 'host').campaign.players.$campaignId.stole_key) 'client cannot write another player campaign flags'
    Send-Command 'c1' 'INTERACT guide'
    Start-Sleep -Milliseconds 300
    Assert-Check (-not (Read-State 'host').dialogue.active) 'out-of-range dialogue start rejected'
    Send-Command 'host' ('PLACE ' + $driverId + ' 320 136')
    Send-Command 'host' ('FACE ' + $driverId + ' 0 -1')
    Start-Sleep -Milliseconds 300
    Send-Command 'c1' 'INTERACT guide'
    Wait-Check 'client starts identical three-player branch on all peers' { All-At 'three' @('host', 'c1', 'c2') }
    Assert-Check ((Read-State 'c1').dialogue.can_control -and -not (Read-State 'host').dialogue.can_control) 'initiator controls shared dialogue'
    $view = (Read-State 'c1').dialogue
    Send-Command 'c2' ('DIALOGUE_RAW ' + $view.session_id + ' ' + $view.revision)
    Send-Command 'host' 'DIALOGUE_STEP'
    Send-Command 'c1' ('DIALOGUE_RAW ' + $view.session_id + ' ' + $view.revision + ' forged')
    Start-Sleep -Milliseconds 300
    Assert-Check (All-At 'three' @('host', 'c1', 'c2')) 'wrong peer and invalid choice cannot advance shared state'
    $frozen = (Read-State 'host').players
    Send-Command 'c2' 'MOVE 1 0'
    Send-Command 'c2' 'RAW_MOVEMENT'
    Start-Sleep -Milliseconds 250
    $after = (Read-State 'host').players
    foreach ($entry in $frozen.PSObject.Properties) {
        $position = $after.($entry.Name).position
        Assert-Check ($position[0] -eq $entry.Value.position[0] -and $position[1] -eq $entry.Value.position[1]) ('host freezes peer ' + $entry.Name)
    }
    Send-Command 'c2' 'MOVE 0 0'
    Start-Peer 'c3'
    Wait-Check 'late joiner receives current shared dialogue and movement lock' { All-At 'three' @('host', 'c1', 'c2', 'c3') }
    Wait-Check 'late joiner receives global and disconnected-safe per-player story state' { $s = Read-State 'c3'; $s.story.chapter -eq 5 -and $s.campaign.players.$campaignId.inspected_trash_count -eq 4 }
    Send-Command 'c1' ('DIALOGUE_RAW ' + $view.session_id + ' ' + $view.revision)
    Wait-Check 'duplicate Continue advances exactly one node' { All-At 'question' @('host', 'c1', 'c2', 'c3') }
    Assert-Check ((Read-State 'c3').dialogue.choices.Count -eq 3) 'choices evaluate current party size after late join'
    Send-Command 'c1' ('DIALOGUE_RAW ' + $view.session_id + ' ' + $view.revision)
    Start-Sleep -Milliseconds 250
    Assert-Check (All-At 'question' @('host', 'c1', 'c2', 'c3')) 'stale revision cannot skip a node'
    Send-Command 'c1' 'DIALOGUE_STEP road'
    Wait-Check 'shared choice branches and synchronizes story write' { (All-At 'road' @('host', 'c1', 'c2', 'c3')) -and (Read-State 'c3').story.asked_about_road }
    Start-Sleep -Milliseconds 200
    Send-Command 'c1' 'DIALOGUE_STEP'
    Wait-Check 'all peers see final line' { All-At 'goodbye' @('host', 'c1', 'c2', 'c3') }
    Start-Sleep -Milliseconds 200
    Send-Command 'c1' 'DIALOGUE_STEP'
    Wait-Check 'completion closes every UI and synchronizes final variable' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) { $s = Read-State $role; if ($s.dialogue.active -or $s.dialogue_visible -or -not $s.story.met_guide) { return $false } }
        return $true
    }
    Assert-Check ((Read-State 'host').dialogue_events.Count -eq 1 -and (Read-State 'c1').dialogue_events.Count -eq 0) 'shared completion event executes once on host'
    Start-Sleep -Milliseconds 300
    Send-Command 'c1' 'INTERACT guide'
    Wait-Check 'repeat NPC interaction uses replicated revision and story branch' { All-At 'welcome_back' @('host', 'c1', 'c2', 'c3') }
    Send-Command 'c1' 'DISCONNECT'
    Wait-Check 'host takes over when dialogue initiator disconnects' { $s = Read-State 'host'; $s.dialogue.active -and $s.dialogue.driver_peer -eq 1 -and $s.dialogue.can_control -and -not (Read-State 'c1').dialogue.active }
    Start-Sleep -Milliseconds 200
    Send-Command 'host' 'DIALOGUE_CANCEL'
    Wait-Check 'cancel closes shared dialogue without completion event' { -not (Read-State 'c3').dialogue.active -and (Read-State 'host').dialogue_events.Count -eq 1 }
    Start-Sleep -Milliseconds 250
    Send-Command 'c2' 'DIALOGUE_PRIVATE'
    Wait-Check 'private dialogue appears only on its local client' { $s = Read-State 'c2'; $s.dialogue.active -and $s.dialogue.scope -eq 'private' -and $s.dialogue.node_id -eq 'hello' -and -not (Read-State 'host').dialogue.active -and -not (Read-State 'c3').dialogue.active }
    Send-Command 'c2' 'STORY_WRITE forged true'
    Start-Sleep -Milliseconds 250
    Assert-Check (-not (Read-State 'c2').story_write_accepted -and $null -eq (Read-State 'host').story.forged) 'client cannot write authoritative story variables'
    Send-Command 'c2' 'DIALOGUE_CANCEL'
    Wait-Check 'private cancellation closes local UI' { -not (Read-State 'c2').dialogue.active }
    Start-Peer 'c4'
    Wait-Check 'new player can occupy the departing players slot' { $s = Read-State 'c4'; $s.simulation_started -and -not [string]::IsNullOrEmpty($s.story_player_id) }
    $freshId = (Read-State 'c4').story_player_id
    Assert-Check ($freshId -ne $campaignId -and -not (Read-State 'c4').campaign.players.$freshId.insulted_guard -and (Read-State 'c4').campaign.players.$freshId.inspected_trash_count -eq 0) 'slot reuse cannot inherit the old players flags'
    Send-Command 'c4' 'DISCONNECT'
    Wait-Check 'replacement player disconnects cleanly' { (Read-State 'c4').in_menu }
    $guardPeer = (Read-State 'c2').local_id.ToString()
    Send-Command 'host' ('PLACE ' + $guardPeer + ' 160 246')
    Send-Command 'host' ('FACE ' + $guardPeer + ' 0 -1')
    Start-Sleep -Milliseconds 300
    Send-Command 'c2' 'INTERACT guard'
    Wait-Check 'Guard dialogue writes only its initiators talked-to flag' {
        $s = Read-State 'host'
        return (All-At 'hello' @('host', 'c2', 'c3')) -and $s.campaign.players.$otherCampaignId.talked_to_guard -and -not $s.campaign.players.$campaignId.talked_to_guard
    }
    Start-Sleep -Milliseconds 220
    Send-Command 'c2' 'DIALOGUE_STEP'
    Wait-Check 'Guard choices use authoritative global condition' { All-At 'question' @('host', 'c2', 'c3') }
    Start-Sleep -Milliseconds 220
    Send-Command 'c2' 'DIALOGUE_STEP insult'
    Wait-Check 'Guard choice commits initiator-scoped flag and string' { $s = Read-State 'c3'; (All-At 'rude' @('host', 'c2', 'c3')) -and $s.campaign.players.$otherCampaignId.insulted_guard -and $s.campaign.players.$otherCampaignId.guard_reply -eq 'rude' -and $s.campaign.players.$campaignId.guard_reply -eq 'wary' }
    Start-Sleep -Milliseconds 220
    Send-Command 'c2' 'DIALOGUE_STEP'
    Wait-Check 'Guard sample completes on all peers' { -not (Read-State 'c3').dialogue.active }
    Send-Command 'c1' 'JOIN'
    Wait-Check 'join after completion receives current story variables' { $s = Read-State 'c1'; $s.simulation_started -and $s.story.met_guide -and -not $s.dialogue.active }
    Assert-Check ((Read-State 'c1').local_id.ToString() -ne $driverId -and (Read-State 'c1').story_player_id -eq $campaignId -and (Read-State 'c1').campaign.players.$campaignId.inspected_trash_count -eq 4) 'reconnect changes peer ID but preserves campaign identity and flags'
    Send-Command 'host' 'BACK'
    Wait-Check 'return to menu clears dialogue and story on every peer' {
        foreach ($role in @('host', 'c1', 'c2', 'c3')) { $s = Read-State $role; if (-not $s.in_menu -or $s.dialogue.active -or $s.story.met_guide -or $s.story.chapter -ne 1) { return $false } }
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
    Write-Output ('PASS: shared/private dialogue ENet tests. Logs: ' + $testDirectory)
} finally {
    foreach ($process in $participants.Values) { if (-not $process.HasExited) { Stop-Process -Id $process.Id } }
    Write-Output ('Dialogue test logs: ' + $testDirectory)
}
