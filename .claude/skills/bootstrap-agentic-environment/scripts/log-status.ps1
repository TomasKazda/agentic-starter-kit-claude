param(
    [string]$ProjectRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
)

# Claude Code hook: appends every observed change of a record's "- Stav:" field
# to LOGS.md. Reads only the record files; never prints their content.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$sources = @(
    @{ File = 'SPEC.md'; Pattern = '(?:FR|NFR|CON|AC)-\d+'; Optional = $false },
    @{ File = 'TASKS.md'; Pattern = 'T-\d+'; Optional = $false },
    @{ File = 'DECISIONS.md'; Pattern = 'DEC-\d+'; Optional = $false },
    @{ File = 'PROJECT.md'; Pattern = 'Q-\d+'; Optional = $false },
    @{ File = 'IDEAS.md'; Pattern = 'IDEA-\d+'; Optional = $true }
)
$kinds = @{ FR = 'requirement'; NFR = 'requirement'; CON = 'constraint'; AC = 'criterion'; T = 'task'; DEC = 'decision'
    Q = 'question'; IDEA = 'idea' }

function Write-AtomicText([string]$Path, [string]$Text) {
    $temporary = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($temporary, $Text, $utf8)
        if ([IO.File]::Exists($Path)) {
            [IO.File]::Replace($temporary, $Path, [System.Management.Automation.Language.NullString]::Value)
        } else {
            [IO.File]::Move($temporary, $Path)
        }
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
}

function Read-Statuses {
    $entries = @{}
    foreach ($source in $sources) {
        $path = Join-Path $ProjectRoot $source.File
        if (-not [IO.File]::Exists($path)) {
            if ($source.Optional) { continue }
            throw "$($source.File) is missing; restore it before retrying."
        }
        $text = [IO.File]::ReadAllText($path, $utf8)
        $lines = New-Object 'System.Collections.Generic.List[string]'
        $fence = ''
        $fenceLength = 0
        foreach ($line in ($text -split '\r?\n')) {
            if ($fence) {
                if ($line -match ('^\s{0,3}' + [regex]::Escape($fence) + '{' + $fenceLength + ',}\s*$')) {
                    $fence = ''
                }
                $lines.Add('')
            } elseif ($line -match '^\s{0,3}(`{3,}|~{3,})') {
                $fence = $Matches[1].Substring(0, 1)
                $fenceLength = $Matches[1].Length
                $lines.Add('')
            } else {
                $lines.Add($line)
            }
        }
        if ($fence) { throw "Unclosed code fence in $($source.File)." }
        # An empty register is valid (fresh project); records end at the next heading of any level.
        $pattern = '(?ms)^## (?<id>' + $source.Pattern + ')[ \t]*\r?\n(?<body>.*?)(?=^#{1,6}[ \t]|\z)'
        foreach ($record in [regex]::Matches(($lines -join "`n"), $pattern)) {
            $identifier = $record.Groups['id'].Value
            $statuses = [regex]::Matches($record.Groups['body'].Value,
                '(?m)^- Stav:[ \t]*(?<value>[^\r\n]*(?:\r?\n[ \t]{2,}\S[^\r\n]*)*)')
            if ($statuses.Count -ne 1) { throw "Expected one Stav field for $identifier." }
            $status = [regex]::Replace($statuses[0].Groups['value'].Value, '\s+', ' ').Trim()
            if (-not $status) { throw "Empty Stav field for $identifier." }
            $key = "$($source.File)/$identifier"
            if ($entries.ContainsKey($key)) { throw "Duplicate record $identifier." }
            $entries.Add($key, $status)
        }
    }
    return $entries
}

function Write-State($Entries, $Pending) {
    $serialized = @{ version = 1; entries = $Entries; pending = @($Pending) } | ConvertTo-Json -Depth 6
    Write-AtomicText $statePath $serialized
}

function Write-PendingLog($Pending) {
    if (@($Pending).Count -eq 0) { return }
    $content = [IO.File]::ReadAllText($logPath, $utf8)
    foreach ($entry in $Pending) {
        if (-not $content.Contains("<!-- event:$($entry.id) -->")) {
            if (-not $content.EndsWith("`n")) { $content += "`n" }
            $content += $entry.line + "`n"
        }
    }
    Write-AtomicText $logPath $content
}

function Format-Status([string]$Status) {
    return $Status.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('|', '&#124;').Replace('`', '&#96;')
}

$mutex = $null
$locked = $false
try {
    if ([Console]::IsInputRedirected) {
        $buffer = New-Object char[] 4096
        while ([Console]::In.Read($buffer, 0, $buffer.Length) -gt 0) { }
    }
    $ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).ProviderPath
    $digest = [Security.Cryptography.SHA256]::Create()
    try {
        $rootHash = [BitConverter]::ToString($digest.ComputeHash($utf8.GetBytes($ProjectRoot.ToLowerInvariant()))).Replace('-', '')
    } finally { $digest.Dispose() }
    $mutex = New-Object System.Threading.Mutex($false, "Local\ProjectStatus-$rootHash")
    try { $locked = $mutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { throw 'Status logger is busy; retry on the next hook event.' }

    $stateDirectory = Join-Path $ProjectRoot '.local/status-log'
    $statePath = Join-Path $stateDirectory 'state.json'
    $logPath = Join-Path $ProjectRoot 'LOGS.md'
    $current = Read-Statuses
    if (-not [IO.File]::Exists($logPath)) { throw 'LOGS.md is missing; restore it before retrying.' }
    [void][IO.Directory]::CreateDirectory($stateDirectory)
    if (-not [IO.File]::Exists($statePath)) {
        Write-State $current @()
        return
    }

    $stored = [IO.File]::ReadAllText($statePath, $utf8) | ConvertFrom-Json
    if ($stored.version -ne 1 -or $stored.entries -isnot [pscustomobject] -or $null -eq $stored.PSObject.Properties['pending']) {
        throw 'Invalid status snapshot; do not reset it without investigating.'
    }
    $previous = @{}
    foreach ($property in $stored.entries.PSObject.Properties) {
        if ($property.Name -notmatch '^(SPEC\.md/(FR|NFR|CON|AC)|TASKS\.md/T|DECISIONS\.md/DEC|PROJECT\.md/Q|IDEAS\.md/IDEA)-\d+$' -or
            $property.Value -isnot [string] -or -not $property.Value.Trim()) {
            throw 'Invalid status snapshot entry.'
        }
        $previous.Add($property.Name, $property.Value)
    }
    $storedPending = @($stored.pending | Where-Object { $null -ne $_ })
    foreach ($entry in $storedPending) {
        if ($entry.id -notmatch '^[a-f0-9]{32}$' -or $entry.line -isnot [string] -or
            $entry.line -match '[\r\n]' -or -not $entry.line.EndsWith("<!-- event:$($entry.id) -->")) {
            throw 'Invalid pending status event.'
        }
    }
    Write-PendingLog $storedPending

    $pending = @()
    $timestamp = [DateTimeOffset]::UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'")
    foreach ($key in ($current.Keys | Sort-Object)) {
        if ($previous.ContainsKey($key) -and $previous[$key] -cne $current[$key]) {
            $identifier = $key.Split('/')[1]
            $kind = $kinds[$identifier.Split('-')[0]]
            $eventId = [guid]::NewGuid().ToString('N')
            $oldStatus = Format-Status $previous[$key]
            $newStatus = Format-Status $current[$key]
            $pending += @{
                id = $eventId
                line = "- $timestamp | status_changed/$kind | $identifier | Stav: $oldStatus -> $newStatus <!-- event:$eventId -->"
            }
        }
    }
    Write-State $current $pending
    Write-PendingLog $pending
    if ($pending.Count -gt 0) { Write-State $current @() }
} catch {
    [Console]::Error.WriteLine("Status log failed: $($_.Exception.Message)")
    exit 1
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    if ($null -ne $mutex) { $mutex.Dispose() }
}
