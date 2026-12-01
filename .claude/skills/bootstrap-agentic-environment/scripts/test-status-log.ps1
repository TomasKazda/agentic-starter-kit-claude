param(
    # In a project: .claude/settings.json. In the starter kit: the settings template.
    [string]$SettingsPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$logger = Join-Path $PSScriptRoot 'log-status.ps1'
$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) ('status-log-test-' + [guid]::NewGuid().ToString('N'))
$utf8 = New-Object System.Text.UTF8Encoding($false)
$checks = 0

function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
    $script:checks++
}

function Write-Fixture([string]$Name, [string]$Text) {
    $path = Join-Path $temporaryRoot $Name
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $path))
    [IO.File]::WriteAllText($path, $Text, $utf8)
}

function Start-Logger([string]$Payload = '{"session_id":"fixture","transcript_path":"ignored","cwd":"ignored","permission_mode":"default","hook_event_name":"PostToolUse","tool_name":"Edit","tool_input":{"file_path":"ignored"},"tool_response":{"filePath":"ignored"},"tool_use_id":"fixture"}') {
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = (Join-Path $PSHOME 'powershell.exe')
    $start.Arguments = '-NoProfile -NonInteractive -File "' + $logger + '" -ProjectRoot "' + $temporaryRoot + '"'
    $start.UseShellExecute = $false
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($start)
    $process.StandardInput.WriteLine($Payload)
    $process.StandardInput.Close()
    return $process
}

function Complete-Logger($Process, [int]$ExpectedCode = 0) {
    try {
        $output = $Process.StandardOutput.ReadToEnd()
        $errors = $Process.StandardError.ReadToEnd()
        $Process.WaitForExit()
        Assert-True ($Process.ExitCode -eq $ExpectedCode) "Exit code $($Process.ExitCode), expected $ExpectedCode. $errors"
        Assert-True ([string]::IsNullOrWhiteSpace($output)) 'Hook must not print document content or input.'
    } finally { $Process.Dispose() }
}

function Invoke-Logger([int]$ExpectedCode = 0) { Complete-Logger (Start-Logger) $ExpectedCode }
function Read-Log { return [IO.File]::ReadAllText((Join-Path $temporaryRoot 'LOGS.md'), $utf8) }
function Read-Snapshot { return [IO.File]::ReadAllText((Join-Path $temporaryRoot '.local/status-log/state.json'), $utf8) }

function Write-Records([string]$Spec, [string]$Task, [string]$Decision, [string]$Question, [string]$Idea) {
    Write-Fixture 'SPEC.md' ("# Spec`n`n## 3. FR`n`n### Zaznamy`n`n## FR-001`n`n- Nazev: A`n- Stav: $Spec`n`n" +
        "## 6. AC`n`n### Zaznamy`n`n## AC-001`n`n- Stav: navrh`n`n## 7. Predpoklady`n`n- Stav: neni zaznam`n")
    Write-Fixture 'TASKS.md' "# Tasks`n`n## T-001`n`n- Nazev: Example`n- Stav: $Task`n"
    Write-Fixture 'DECISIONS.md' "# Decisions`n`n## DEC-001`n`n- Predmet: Example`n- Stav: $Decision`n- Duvod: example`n"
    Write-Fixture 'PROJECT.md' "# Project`n`n- Faze: discovery`n`n### Zaznamy`n`n## Q-001`n`n- Stav: $Question`n`n## Provozni omezeni`n`n- Stav: neni zaznam`n"
    Write-Fixture 'IDEAS.md' "# Ideas`n`n## IDEA-001`n`n- Nazev: Example`n- Stav: $Idea`n"
}

try {
    foreach ($scriptPath in @($logger, $PSCommandPath)) {
        $tokens = $null
        $parseErrors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$parseErrors)
        Assert-True ($parseErrors.Count -eq 0) "PowerShell syntax errors in $scriptPath."
    }
    if (-not $SettingsPath) {
        $SettingsPath = Join-Path $PSScriptRoot '../settings.json'
        if (-not (Test-Path -LiteralPath $SettingsPath)) { $SettingsPath = Join-Path $PSScriptRoot '../templates/settings.template.json' }
    }
    $configuration = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $SettingsPath).ProviderPath, $utf8) | ConvertFrom-Json
    Assert-True (((@($configuration.hooks.PSObject.Properties.Name) | Sort-Object) -join ',') -ceq 'PostToolUse,SessionStart,Stop') 'Expected exactly three lifecycle events.'
    $expectedArguments = '-NoProfile|-NonInteractive|-File|${CLAUDE_PROJECT_DIR}/.claude/scripts/log-status.ps1'
    foreach ($eventName in @('SessionStart', 'PostToolUse', 'Stop')) {
        $groups = @($configuration.hooks.$eventName)
        Assert-True ($groups.Count -eq 1 -and $null -eq $groups[0].PSObject.Properties['matcher']) "Expected one unfiltered matcher group for $eventName."
        $handlers = @($groups[0].hooks)
        Assert-True ($handlers.Count -eq 1) "Expected one command for $eventName."
        Assert-True ($handlers[0].type -ceq 'command' -and $handlers[0].timeout -eq 15 -and $null -eq $handlers[0].PSObject.Properties['shell']) "Invalid command options for $eventName."
        Assert-True ($handlers[0].command -ceq 'powershell.exe' -and (@($handlers[0].args) -join '|') -ceq $expectedArguments) "Unexpected command for $eventName."
    }

    # A fresh project after bootstrap has no records; that is valid, IDEAS.md is optional.
    Write-Fixture 'LOGS.md' "# Log`n"
    Write-Fixture 'SPEC.md' "# Spec`n`n## 3. FR`n`n### Zaznamy`n`n_Zadne._`n"
    Write-Fixture 'TASKS.md' "# Tasks`n"
    Write-Fixture 'DECISIONS.md' "# Decisions`n"
    Write-Fixture 'PROJECT.md' "# Project`n"
    Invoke-Logger
    Invoke-Logger
    Assert-True ((Read-Log) -ceq "# Log`n") 'Empty registers must be accepted without events.'

    Write-Records 'navrh' "waiting for`n  approval" 'navrh' 'otevreno' 'k-posouzeni'
    Invoke-Logger
    Assert-True ((Read-Log) -ceq "# Log`n") 'New records are not status transitions.'
    Complete-Logger (Start-Logger ('{"hook_event_name":"PostToolUse","tool_response":"' + ('x' * 131072) + '"}'))
    Assert-True ((Read-Log) -ceq "# Log`n") 'Large hook input must be drained without being persisted.'

    Write-Records 'navrh' 'waiting   for approval' 'navrh' 'otevreno' 'k-posouzeni'
    Write-Fixture 'DECISIONS.md' "# Decisions`n`n## DEC-001`n`n- Predmet: Renamed`n- Stav: navrh`n- Duvod: changed`n"
    Invoke-Logger
    Assert-True ((Read-Log) -ceq "# Log`n") 'Names, body and wrapping must not produce events.'

    Write-Records 'schvaleno' "done`n  with evidence" 'prijato' 'vyreseno' 'v-task'
    Invoke-Logger
    $changedLog = Read-Log
    Assert-True ([regex]::Matches($changedLog, '(?m)^- ').Count -eq 5) 'Five transitions should produce exactly five lines.'
    foreach ($expected in @('status_changed/requirement | FR-001 | Stav: navrh -> schvaleno',
        'status_changed/task | T-001 | Stav: waiting for approval -> done with evidence',
        'status_changed/decision | DEC-001 | Stav: navrh -> prijato',
        'status_changed/question | Q-001 | Stav: otevreno -> vyreseno',
        'status_changed/idea | IDEA-001 | Stav: k-posouzeni -> v-task')) {
        Assert-True ($changedLog.Contains($expected)) "Missing transition: $expected"
    }
    Assert-True (-not $changedLog.Contains('AC-001') -and -not $changedLog.Contains('neni zaznam')) 'Unchanged records and non-record lines must not be logged.'
    Assert-True ([regex]::Matches($changedLog, '(?m)^- \d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z \|').Count -eq 5) 'Events need UTC dates and times.'
    Invoke-Logger
    Assert-True ((Read-Log) -ceq $changedLog) 'Repeated invocation must not duplicate events.'

    Write-Fixture 'TASKS.md' "# Tasks`n`n## T-001`n- Stav: done with evidence`n## T-002`n- Stav: new`n"
    Invoke-Logger
    Write-Fixture 'TASKS.md' "# Tasks`n`n## T-001`n- Stav: done with evidence`n"
    Invoke-Logger
    Assert-True ((Read-Log) -ceq $changedLog) 'New and removed IDs are not status transitions.'

    $snapshot = Read-Snapshot
    Write-Fixture 'IDEAS.md' "## IDEA-001`n- Nazev: missing status`n"
    Invoke-Logger 1
    Assert-True ((Read-Snapshot) -ceq $snapshot) 'Invalid documents must not advance the baseline.'
    Write-Fixture 'IDEAS.md' "## IDEA-001`n- Stav: v-task`n## IDEA-001`n- Stav: duplicate`n"
    Invoke-Logger 1
    Write-Fixture 'IDEAS.md' "## IDEA-001`n- Stav: v-task`n- Stav: duplicate`n"
    Invoke-Logger 1
    Write-Fixture 'IDEAS.md' "## IDEA-001`n- Stav: `n"
    Invoke-Logger 1
    Write-Fixture 'IDEAS.md' "## IDEA-001`n- Stav: v-task`n"
    [IO.File]::Move((Join-Path $temporaryRoot 'DECISIONS.md'), (Join-Path $temporaryRoot 'decisions.saved'))
    Invoke-Logger 1
    [IO.File]::Move((Join-Path $temporaryRoot 'decisions.saved'), (Join-Path $temporaryRoot 'DECISIONS.md'))
    Assert-True ((Read-Log) -ceq $changedLog) 'Invalid or missing sources must not modify the log.'

    $example = '```markdown' + "`n## IDEA-999`n- Stav: ignored`n" + '```'
    Write-Fixture 'IDEAS.md' ($example + "`n## IDEA-001`n- Stav: v-task`n")
    Invoke-Logger
    Assert-True ((Read-Log) -ceq $changedLog) 'Code examples must not become records.'

    Write-Fixture '.local/status-log/state.json' '{invalid'
    Invoke-Logger 1
    Assert-True ((Read-Log) -ceq $changedLog) 'Corrupt snapshots must fail without overwriting the log.'
    Write-Fixture '.local/status-log/state.json' $snapshot

    $czech = [string][char]0x17E + [char]0xE1
    Write-Fixture 'IDEAS.md' ("## IDEA-001`n- Stav: hotovo <script> | " + $czech + "`n")
    Invoke-Logger
    Assert-True ((Read-Log).Contains(('v-task -> hotovo &lt;script&gt; &#124; ' + $czech))) 'UTF-8 and Markdown escaping must be preserved.'

    $snapshotObject = Read-Snapshot | ConvertFrom-Json
    $eventId = [guid]::NewGuid().ToString('N')
    $recoveryLine = "- 2026-01-01T00:00:00.000Z | status_changed/task | T-001 | Stav: paused -> done with evidence <!-- event:$eventId -->"
    $snapshotObject.pending = @(@{ id = $eventId; line = $recoveryLine })
    $pendingSnapshot = $snapshotObject | ConvertTo-Json -Depth 6
    Write-Fixture '.local/status-log/state.json' $pendingSnapshot
    Invoke-Logger
    Assert-True ((Read-Log).Contains($recoveryLine)) 'Pending event must be replayed after interruption before log write.'
    Write-Fixture '.local/status-log/state.json' $pendingSnapshot
    Invoke-Logger
    Assert-True ([regex]::Matches((Read-Log), $eventId).Count -eq 1) 'Interruption after log write must not duplicate the event.'

    Write-Fixture 'TASKS.md' "## T-001`n- Stav: reopened`n"
    $logHandle = [IO.File]::Open((Join-Path $temporaryRoot 'LOGS.md'), 'Open', 'ReadWrite', 'None')
    try { Invoke-Logger 1 } finally { $logHandle.Dispose() }
    Assert-True (@((Read-Snapshot | ConvertFrom-Json).pending).Count -eq 1) 'Failed log write must retain a pending event.'
    Invoke-Logger
    Invoke-Logger
    Assert-True ([regex]::Matches((Read-Log), 'done with evidence -> reopened').Count -eq 1) 'Retry must recover exactly one transition.'

    Write-Fixture 'TASKS.md' "## T-001`n- Stav: reviewed`n"
    $digest = [Security.Cryptography.SHA256]::Create()
    try {
        $rootHash = [BitConverter]::ToString($digest.ComputeHash($utf8.GetBytes($temporaryRoot.ToLowerInvariant()))).Replace('-', '')
    } finally { $digest.Dispose() }
    $mutex = New-Object System.Threading.Mutex($false, "Local\ProjectStatus-$rootHash")
    try {
        [void]$mutex.WaitOne()
        try {
            Invoke-Logger 1
            $first = Start-Logger
            $second = Start-Logger
        } finally { $mutex.ReleaseMutex() }
        Complete-Logger $first
        Complete-Logger $second
    } finally { $mutex.Dispose() }
    Assert-True ([regex]::Matches((Read-Log), 'reopened -> reviewed').Count -eq 1) 'Concurrent invocations must serialize and log exactly once.'
    Write-Output "PASS: $checks checks (isolated fixtures, no project status edits)."
} finally {
    if ([IO.Directory]::Exists($temporaryRoot)) { [IO.Directory]::Delete($temporaryRoot, $true) }
}
