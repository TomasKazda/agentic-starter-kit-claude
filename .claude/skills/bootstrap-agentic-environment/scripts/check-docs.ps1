param(
    [string]$ProjectRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [switch]$Overview
)

# Read-only consistency check of the project records (AGENTS.md section 5).
# Field names are compared without diacritics, so this file stays ASCII and
# works in Windows PowerShell 5.1 without a byte order mark.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
# A calling agent reads redirected output as UTF-8; an interactive console keeps its own code page.
if ([Console]::IsOutputRedirected) { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) }
$problems = New-Object 'System.Collections.Generic.List[string]'
$warnings = New-Object 'System.Collections.Generic.List[string]'
$parsed = @{}

$idPattern = '\b(?:FR|NFR|CON|AC|T|DEC|Q|IDEA)-\d+\b'
# Canonical numbers have at least three digits and no extra zero: T-001, T-999, T-1000.
$number = '(?:[1-9]\d{3,}|\d{3})(?!\d)'
$requirementStates = @('navrh', 'ke-schvaleni', 'schvaleno', 'zamitnuto', 'nahrazeno')
$taskStates = @('nezahajeno', 'pripraveno', 'rozpracovano', 'k-overeni', 'dokonceno', 'blokovano', 'zruseno')
$registers = @(
    @{ File = 'SPEC.md'; Prefix = 'FR'; Title = 'Nazev'; States = $requirementStates
        Order = @('Nazev', 'Popis', 'Puvod', 'Stav', 'Schvaleni', 'Vazby'); Optional = @('Schvaleni', 'Vazby') },
    @{ File = 'SPEC.md'; Prefix = 'NFR'; Title = 'Nazev'; States = $requirementStates
        Order = @('Nazev', 'Popis', 'Puvod', 'Stav', 'Schvaleni', 'Vazby'); Optional = @('Schvaleni', 'Vazby') },
    @{ File = 'SPEC.md'; Prefix = 'CON'; Title = 'Nazev'; States = $requirementStates
        Order = @('Nazev', 'Omezeni', 'Puvod', 'Stav', 'Schvaleni', 'Dopad'); Optional = @('Schvaleni') },
    @{ File = 'SPEC.md'; Prefix = 'AC'; Title = 'Pozadavek'; States = $requirementStates
        Order = @('Pozadavek', 'Podminky', 'Ocekavany vysledek', 'Zpusob overeni', 'Stav', 'Schvaleni'); Optional = @('Schvaleni') },
    @{ File = 'TASKS.md'; Prefix = 'T'; Title = 'Nazev'; States = $taskStates
        Order = @('Nazev', 'Cil', 'Vazby', 'Rozsah', 'Zavislosti', 'Riziko', 'Hotovo kdyz', 'Overeni', 'Stav', 'Poznamky')
        Optional = @('Poznamky') },
    @{ File = 'DECISIONS.md'; Prefix = 'DEC'; Title = 'Predmet'; States = @('navrh', 'ke-schvaleni', 'prijato', 'zamitnuto', 'nahrazeno')
        Order = @('Predmet', 'Typ', 'Kontext', 'Varianty', 'Vysledek', 'Duvod', 'Dusledky', 'Stav', 'Nahrazuje / Nahrazeno', 'Schvaleni')
        Optional = @('Schvaleni') },
    @{ File = 'PROJECT.md'; Prefix = 'Q'; Title = 'Otazka'; States = @('otevreno', 'vyreseno', 'odlozeno')
        Order = @('Otazka', 'Blokuje', 'Rozhodne', 'Stav', 'Vysledek'); Optional = @('Vysledek') },
    @{ File = 'IDEAS.md'; Prefix = 'IDEA'; Title = 'Nazev'; States = @('k-posouzeni', 'k-rozhodnuti', 'v-task', 'odlozeno', 'zamitnuto')
        Order = @('Nazev', 'Popis', 'Puvod', 'Dopad', 'Stav', 'Vazby'); Optional = @('Vazby') }
)
$decisionTypes = @('technicke-rozhodnuti', 'schvaleni-rozsahu', 'opravneni-k-operaci', 'produktova-akceptace', 'delegace')
$phases = @('pripraveno-ke-specifikaci', 'discovery', 'navrh-reseni', 'planovani-prirustku', 'realizace',
    'akceptace-prirustku', 'pozastaveno', 'uzavreno', 'bootstrap-neuplny')
$requiredFiles = @('README.md', 'AGENTS.md', 'PROJECT.md', 'SPEC.md', 'TASKS.md', 'DECISIONS.md', 'LOGS.md')
$optionalFiles = @('CLAUDE.md', 'IDEAS.md')
$enDash = [string][char]0x2013

function Add-Problem([string]$Where, [string]$Message) { $problems.Add($Where + ': ' + $Message) }
function Add-Warning([string]$Where, [string]$Message) { $warnings.Add($Where + ': ' + $Message) }

function ConvertTo-Ascii([string]$Text) {
    $builder = New-Object System.Text.StringBuilder
    foreach ($character in $Text.Normalize([Text.NormalizationForm]::FormD).ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($character) -ne [Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$builder.Append($character)
        }
    }
    return $builder.ToString()
}

# GitHub-style anchor: lower case, letters/digits/hyphen/underscore kept, spaces become hyphens.
function Get-Slug([string]$Heading) {
    $plain = [regex]::Replace($Heading, '\[([^\]]*)\]\([^)]*\)', '$1')
    $plain = $plain.Trim().ToLowerInvariant().Normalize([Text.NormalizationForm]::FormC)
    return [regex]::Replace($plain, '[^\p{L}\p{M}\p{N}\p{Pc} -]', '').Replace(' ', '-')
}

# Returns $null for a missing file. Fenced code is blanked in Lines so examples are never parsed.
function Get-Document([string]$Relative) {
    if ($parsed.ContainsKey($Relative)) { return $parsed[$Relative] }
    $path = [IO.Path]::Combine($rootFull, $Relative.Replace('/', '\'))
    $document = $null
    if ([IO.File]::Exists($path)) {
        $raw = [IO.File]::ReadAllText($path, $utf8) -split '\r?\n'
        $lines = New-Object 'System.Collections.Generic.List[string]'
        $fence = ''
        $fenceLength = 0
        foreach ($line in $raw) {
            if ($fence) {
                if ($line -match ('^\s{0,3}' + [regex]::Escape($fence) + '{' + $fenceLength + ',}\s*$')) { $fence = '' }
                $lines.Add('')
            } elseif ($line -match '^\s{0,3}(`{3,}|~{3,})') {
                $fence = $Matches[1].Substring(0, 1)
                $fenceLength = $Matches[1].Length
                $lines.Add('')
            } else {
                $lines.Add($line)
            }
        }
        if ($fence) { Add-Problem $Relative 'unclosed code fence.' }
        $anchors = New-Object 'System.Collections.Generic.HashSet[string]'
        $seen = @{}
        foreach ($line in $lines) {
            if ($line -match '^#{1,6}\s+(.+?)\s*#*\s*$') {
                $slug = Get-Slug $Matches[1]
                if ($seen.ContainsKey($slug)) {
                    $seen[$slug]++
                    $slug = $slug + '-' + $seen[$slug]
                } else {
                    $seen[$slug] = 0
                }
                [void]$anchors.Add($slug)
            }
            foreach ($match in [regex]::Matches($line, '<a id="([^"]+)"')) { [void]$anchors.Add($match.Groups[1].Value) }
        }
        $document = @{ Raw = $raw; Lines = $lines; Anchors = $anchors }
    }
    $parsed[$Relative] = $document
    return $document
}

function Get-Field($Record, [string]$Name) {
    if ($Record.Data.ContainsKey($Name)) { return [string]$Record.Data[$Name] }
    return ''
}

function Get-Ids([string]$Text, [string]$Prefix) {
    return @([regex]::Matches($Text, '\b' + $Prefix + '-\d+\b') | ForEach-Object { $_.Value })
}

try {
    $rootFull = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $ProjectRoot).ProviderPath).TrimEnd('\', '/')

    # 1. Files, headings, entry point.
    foreach ($name in $requiredFiles) {
        if ($null -eq (Get-Document $name)) { Add-Problem $name 'file is missing.' }
    }
    $documents = New-Object 'System.Collections.Generic.List[string]'
    foreach ($name in ($requiredFiles + $optionalFiles)) {
        $document = Get-Document $name
        if ($null -eq $document) { continue }
        $documents.Add($name)
        if ($document.Lines.Count -eq 0 -or $document.Lines[0] -notmatch '^# \S') {
            Add-Problem $name 'first line must be a level-1 heading.'
        }
    }
    $agents = Get-Document 'AGENTS.md'
    $agentsLines = 0
    if ($null -ne $agents) {
        $agentsLines = $agents.Raw.Count
        if ($agentsLines -gt 0 -and $agents.Raw[$agentsLines - 1] -eq '') { $agentsLines-- }
    }
    if ($agentsLines -ge 200) {
        Add-Warning 'AGENTS.md' ("$agentsLines lines;keep the always-loaded core under 200 lines (move file-bound sections to .claude/rules/).")
    }
    $claude = Get-Document 'CLAUDE.md'
    if ($null -ne $claude -and -not ($claude.Lines -ccontains '@AGENTS.md')) {
        Add-Problem 'CLAUDE.md' 'the import @AGENTS.md must stand on its own line outside code.'
    }

    # 2. Frontmatter of skills and rule parts.
    $claudeDirectory = [IO.Path]::Combine($rootFull, '.claude')
    foreach ($kind in @('skills', 'rules')) {
        $directory = [IO.Path]::Combine($claudeDirectory, $kind)
        if (-not [IO.Directory]::Exists($directory)) { continue }
        if ($kind -eq 'skills') {
            $files = @([IO.Directory]::GetDirectories($directory) | ForEach-Object { [IO.Path]::Combine($_, 'SKILL.md') } |
                Where-Object { [IO.File]::Exists($_) })
        } else {
            $files = @([IO.Directory]::GetFiles($directory, '*.md'))
        }
        foreach ($file in $files) {
            $relative = $file.Substring($rootFull.Length).TrimStart('\').Replace('\', '/')
            $documents.Add($relative)
            $frontmatter = [regex]::Match([IO.File]::ReadAllText($file, $utf8), '\A---\r?\n(?<body>.*?)\r?\n---\r?\n',
                [Text.RegularExpressions.RegexOptions]::Singleline)
            if (-not $frontmatter.Success) {
                Add-Problem $relative 'frontmatter must start on the first line and be closed by ---.'
                continue
            }
            $body = $frontmatter.Groups['body'].Value
            if ($kind -eq 'skills') {
                $expectedName = [IO.Path]::GetFileName([IO.Path]::GetDirectoryName($file))
                if ($body -notmatch '(?m)^name:\s*(\S+)\s*$' -or $Matches[1] -cne $expectedName) {
                    Add-Problem $relative "frontmatter name must be '$expectedName'."
                }
                if ($body -notmatch '(?m)^description:\s*\S') { Add-Problem $relative 'frontmatter description is missing.' }
            } elseif ($body -notmatch '(?m)^paths:') {
                Add-Problem $relative 'frontmatter of a rule part must contain paths.'
            }
        }
    }

    # 3. Local links and anchors (inline code is ignored).
    $linkCount = 0
    foreach ($name in $documents) {
        $document = Get-Document $name
        if ($null -eq $document) { continue }
        $directory = [IO.Path]::GetDirectoryName([IO.Path]::Combine($rootFull, $name.Replace('/', '\')))
        foreach ($line in $document.Lines) {
            $text = [regex]::Replace($line, '(`+)(?:(?!\1).)+?\1', '')
            foreach ($match in [regex]::Matches($text, '\[[^\]]*\]\(([^)\s]+)\)')) {
                $target = $match.Groups[1].Value
                if ($target -match '^[a-zA-Z][a-zA-Z0-9+.-]*:') { continue }
                $linkCount++
                $parts = $target.Split([char[]]'#', 2)
                $fragment = ''
                if ($parts.Count -gt 1) { $fragment = [Uri]::UnescapeDataString($parts[1]).Normalize([Text.NormalizationForm]::FormC) }
                $targetName = $name
                if ($parts[0]) {
                    $full = [IO.Path]::GetFullPath([IO.Path]::Combine($directory, [Uri]::UnescapeDataString($parts[0]).Replace('/', '\'))).TrimEnd('\')
                    if (-not $full.StartsWith($rootFull + '\', [StringComparison]::OrdinalIgnoreCase)) {
                        Add-Problem $name "link leaves the project: $target"
                        continue
                    }
                    $parent = [IO.Path]::GetDirectoryName($full)
                    $leaf = [IO.Path]::GetFileName($full)
                    $entries = @()
                    if ([IO.Directory]::Exists($parent)) { $entries = @([IO.Directory]::GetFileSystemEntries($parent, $leaf)) }
                    # The name is compared case-sensitively so links also work outside Windows.
                    if ($entries.Count -ne 1 -or [IO.Path]::GetFileName($entries[0]) -cne $leaf) {
                        Add-Problem $name "link target does not exist: $target"
                        continue
                    }
                    $targetName = $full.Substring($rootFull.Length).TrimStart('\').Replace('\', '/')
                }
                if ($fragment -and $targetName -match '\.md$') {
                    $targetDocument = Get-Document $targetName
                    if ($null -eq $targetDocument -or -not $targetDocument.Anchors.Contains($fragment)) {
                        Add-Problem $name "anchor does not exist: $target"
                    }
                }
            }
        }
    }

    # 4. Records.
    $records = @{}
    $byId = @{}
    $owner = @{}
    foreach ($register in $registers) {
        $records[$register.Prefix] = New-Object System.Collections.ArrayList
        $owner[$register.Prefix] = $register.File
    }
    $outside = @{}
    foreach ($file in @($registers | ForEach-Object { $_.File } | Select-Object -Unique)) {
        $outside[$file] = New-Object 'System.Collections.Generic.List[string]'
        $document = Get-Document $file
        if ($null -eq $document) { continue }
        $current = $null
        foreach ($line in $document.Lines) {
            if ($line -match '^#{1,6}\s') {
                $current = $null
                if ($line -match '^## (?<heading>.*?)\s*$' -and $Matches['heading'] -cmatch '^(?<prefix>FR|NFR|CON|AC|T|DEC|Q|IDEA)-') {
                    $heading = $line.Substring(3).Trim()
                    $prefix = $Matches['prefix']
                    if ($owner[$prefix] -cne $file) {
                        Add-Problem $file "record $heading belongs to $($owner[$prefix])."
                    } elseif ($heading -cnotmatch ('^' + $prefix + '-' + $number + '$')) {
                        Add-Problem $file "heading must contain only a valid ID such as $prefix-001 or $prefix-1000: $line"
                    } else {
                        $register = $registers | Where-Object { $_.Prefix -ceq $prefix }
                        $current = @{ Id = $heading; Register = $register; Names = (New-Object 'System.Collections.Generic.List[string]')
                            Data = @{}; Last = '' }
                        [void]$records[$prefix].Add($current)
                    }
                }
            } elseif ($null -eq $current) {
                $outside[$file].Add($line)
            } elseif ($line -cmatch '^- (?<name>\p{Lu}[^:]*):(?<value>.*)$') {
                $fieldName = (ConvertTo-Ascii $Matches['name']).Trim()
                if ($current.Data.ContainsKey($fieldName)) {
                    Add-Problem $file ($current.Id + ": duplicate field $fieldName.")
                } else {
                    $current.Names.Add($fieldName)
                    $current.Data[$fieldName] = $Matches['value'].Trim()
                }
                $current.Last = $fieldName
            } elseif ($line -match '^\s{2,}\S' -and $current.Last) {
                $current.Data[$current.Last] = ($current.Data[$current.Last] + ' ' + $line.Trim()).Trim()
            } elseif ($line.Trim()) {
                Add-Problem $file ($current.Id + ': unexpected line outside a field: ' + $line.Trim())
            }
        }
    }
    foreach ($register in $registers) {
        foreach ($record in $records[$register.Prefix]) {
            if ($byId.ContainsKey($record.Id)) {
                Add-Problem $register.File "duplicate ID $($record.Id)."
                continue
            }
            $byId[$record.Id] = $record
            $names = @($record.Names)
            foreach ($fieldName in $names) {
                if ($register.Order -cnotcontains $fieldName) { Add-Problem $register.File ($record.Id + ": unknown field $fieldName.") }
                elseif (-not $record.Data[$fieldName]) { Add-Problem $register.File ($record.Id + ": field $fieldName is empty.") }
            }
            foreach ($fieldName in $register.Order) {
                if ($register.Optional -cnotcontains $fieldName -and $names -cnotcontains $fieldName) {
                    Add-Problem $register.File ($record.Id + ": missing field $fieldName.")
                }
            }
            $actual = @($names | Where-Object { $register.Order -ccontains $_ }) -join ', '
            $expected = @($register.Order | Where-Object { $names -ccontains $_ }) -join ', '
            if ($actual -cne $expected) {
                Add-Problem $register.File ($record.Id + ": fields must be in this order: $expected.")
            }
            $state = Get-Field $record 'Stav'
            if ($state -and $register.States -cnotcontains $state) {
                Add-Problem $register.File ($record.Id + ": invalid Stav '$state'; allowed: " + ($register.States -join ', ') +
                    '. Stav holds one value only; references belong to Schvaleni, reasons to other fields.')
            }
        }
    }

    # 5. Every mentioned ID must exist; ranges hide IDs from search.
    $mentions = New-Object System.Collections.ArrayList
    foreach ($record in $byId.Values) {
        foreach ($fieldName in $record.Names) { [void]$mentions.Add(@($record.Register.File, $record.Id, $record.Data[$fieldName])) }
    }
    foreach ($line in $outside['PROJECT.md']) { [void]$mentions.Add(@('PROJECT.md', 'text', $line)) }
    $rangePattern = '\b(?:FR|NFR|CON|AC|T|DEC|Q|IDEA)-\d+\s*(?:\baz\b|-|' + $enDash + '|\.\.)\s*(?:FR|NFR|CON|AC|T|DEC|Q|IDEA)-\d+'
    $reported = @{}
    foreach ($mention in $mentions) {
        foreach ($match in [regex]::Matches($mention[2], $idPattern)) {
            $key = $mention[0] + '|' + $mention[1] + '|' + $match.Value
            if (-not $byId.ContainsKey($match.Value) -and -not $reported.ContainsKey($key)) {
                $reported[$key] = $true
                Add-Problem $mention[0] ($mention[1] + ": unknown ID $($match.Value).")
            }
        }
        if ((ConvertTo-Ascii $mention[2]) -match $rangePattern) {
            Add-Problem $mention[0] ($mention[1] + ': ID range is not allowed; list every ID.')
        }
    }

    # 6. Rules between records (AGENTS.md sections 5.2 and 5.3).
    foreach ($prefix in @('FR', 'NFR', 'CON', 'AC')) {
        foreach ($record in $records[$prefix]) {
            if ((Get-Field $record 'Stav') -cne 'schvaleno') { continue }
            $approvals = @(Get-Ids (Get-Field $record 'Schvaleni') 'DEC' | Where-Object {
                $byId.ContainsKey($_) -and (Get-Field $byId[$_] 'Stav') -ceq 'prijato' })
            if ($approvals.Count -eq 0) {
                Add-Problem 'SPEC.md' ($record.Id + ': Stav schvaleno requires field Schvaleni with a DEC-* in Stav prijato.')
            }
        }
    }
    foreach ($decision in $records['DEC']) {
        $type = Get-Field $decision 'Typ'
        if ($type -and $decisionTypes -cnotcontains $type) {
            Add-Problem 'DECISIONS.md' ($decision.Id + ": invalid Typ '$type'; allowed: " + ($decisionTypes -join ', ') + '.')
        }
        $approval = ConvertTo-Ascii (Get-Field $decision 'Schvaleni')
        if ((Get-Field $decision 'Stav') -ceq 'prijato' -and $approval -notmatch 'Schvalil:\s*\S' -and $approval -notmatch '\bDEC-\d+') {
            Add-Problem 'DECISIONS.md' ($decision.Id + ': Stav prijato requires field Schvaleni with Schvalil, or a reference to the delegating DEC-*.')
        }
        $replaced = @(Get-Ids (Get-Field $decision 'Nahrazuje / Nahrazeno') 'DEC')
        if ((Get-Field $decision 'Stav') -ceq 'nahrazeno' -and $replaced.Count -eq 0) {
            Add-Problem 'DECISIONS.md' ($decision.Id + ': Stav nahrazeno requires the replacing DEC-* in Nahrazuje / Nahrazeno.')
        }
        foreach ($other in $replaced) {
            if ($other -ceq $decision.Id) { Add-Problem 'DECISIONS.md' ($decision.Id + ': refers to itself in Nahrazuje / Nahrazeno.') }
            elseif ($byId.ContainsKey($other) -and (Get-Ids (Get-Field $byId[$other] 'Nahrazuje / Nahrazeno') 'DEC') -cnotcontains $decision.Id) {
                Add-Problem 'DECISIONS.md' ("$other must link back to $($decision.Id) in Nahrazuje / Nahrazeno.")
            }
        }
    }
    foreach ($task in $records['T']) {
        $state = Get-Field $task 'Stav'
        if (@('k-overeni', 'dokonceno') -ccontains $state) {
            $evidence = [regex]::Match((ConvertTo-Ascii (Get-Field $task 'Overeni')), 'Vysledek:\s*(?<value>.*)$')
            if (-not $evidence.Success -or -not $evidence.Groups['value'].Value.Trim() -or $evidence.Groups['value'].Value -match '^\(vyplnit') {
                Add-Problem 'TASKS.md' ($task.Id + ": Stav $state requires a real result in Overeni -> Vysledek.")
            }
        }
        if (@('blokovano', 'zruseno') -ccontains $state -and -not (Get-Field $task 'Poznamky')) {
            Add-Problem 'TASKS.md' ($task.Id + ": Stav $state requires the reason in field Poznamky.")
        }
        foreach ($dependency in (Get-Ids (Get-Field $task 'Zavislosti') 'T')) {
            if ($dependency -ceq $task.Id) {
                Add-Problem 'TASKS.md' ($task.Id + ': task depends on itself.')
            } elseif ($byId.ContainsKey($dependency) -and @('pripraveno', 'rozpracovano', 'k-overeni', 'dokonceno') -ccontains $state -and
                @('dokonceno', 'k-overeni') -cnotcontains (Get-Field $byId[$dependency] 'Stav')) {
                # Awaiting acceptance (k-overeni) does not block dependent work (rules section 5.2).
                Add-Problem 'TASKS.md' ($task.Id + ": Stav $state but dependency $dependency is not dokonceno or k-overeni.")
            }
        }
        foreach ($ideaId in (Get-Ids (Get-Field $task 'Vazby') 'IDEA')) {
            if ($byId.ContainsKey($ideaId) -and ((Get-Field $byId[$ideaId] 'Stav') -cne 'v-task' -or
                (Get-Ids (Get-Field $byId[$ideaId] 'Vazby') 'T') -cnotcontains $task.Id)) {
                Add-Problem 'IDEAS.md' ("${ideaId}: task $($task.Id) refers to it, so Stav must be 'v-task' and Vazby must link back.")
            }
        }
    }
    foreach ($idea in $records['IDEA']) {
        if ((Get-Field $idea 'Stav') -cne 'v-task') { continue }
        $tasks = @(Get-Ids (Get-Field $idea 'Vazby') 'T')
        if ($tasks.Count -eq 0) { Add-Problem 'IDEAS.md' ($idea.Id + ": Stav 'v-task' requires a task link in Vazby.") }
        foreach ($taskId in $tasks) {
            if ($byId.ContainsKey($taskId) -and (Get-Ids (Get-Field $byId[$taskId] 'Vazby') 'IDEA') -cnotcontains $idea.Id) {
                Add-Problem 'TASKS.md' "$taskId must link back to $($idea.Id) in Vazby."
            }
        }
    }
    foreach ($question in $records['Q']) {
        if ((Get-Field $question 'Stav') -ceq 'vyreseno' -and -not (Get-Field $question 'Vysledek')) {
            Add-Problem 'PROJECT.md' ($question.Id + ': Stav vyreseno requires field Vysledek.')
        }
    }

    # 7. Phase and coverage of approved acceptance criteria.
    $phase = ''
    foreach ($line in $outside['PROJECT.md']) {
        if ((ConvertTo-Ascii $line) -match '^- Faze:\s*`?(?<value>[^`\s]*)`?\s*$') { $phase = $Matches['value']; break }
    }
    if ($null -ne (Get-Document 'PROJECT.md')) {
        if (-not $phase) { Add-Problem 'PROJECT.md' "field '- Faze:' with the phase slug is missing." }
        elseif ($phases -cnotcontains $phase) { Add-Problem 'PROJECT.md' ("invalid phase '$phase'; allowed: " + ($phases -join ', ') + '.') }
    }
    $coverage = @{}
    foreach ($criterion in $records['AC']) {
        $pattern = '\b' + [regex]::Escape($criterion.Id) + '\b'
        $coverage[$criterion.Id] = @($records['T'] | Where-Object {
            (Get-Field $_ 'Stav') -cne 'zruseno' -and (Get-Field $_ 'Vazby') -match $pattern
        } | ForEach-Object { $_.Id })
        if ((Get-Field $criterion 'Stav') -ceq 'schvaleno' -and $coverage[$criterion.Id].Count -eq 0) {
            Add-Warning 'TASKS.md' "$($criterion.Id) is schvaleno but no task covers it in Vazby (required for the active increment)."
        }
    }

    if ($Overview) {
        Write-Output ('## Faze: ' + $phase)
        Write-Output ''
        foreach ($register in $registers) {
            if ($records[$register.Prefix].Count -eq 0) { continue }
            Write-Output ('## ' + $register.File + ' ' + $register.Prefix)
            foreach ($record in $records[$register.Prefix]) {
                $title = Get-Field $record $register.Title
                if ($title.Length -gt 80) { $title = $title.Substring(0, 77) + '...' }
                Write-Output ('{0,-9} {1,-13} {2}' -f $record.Id, (Get-Field $record 'Stav'), $title)
            }
            Write-Output ''
        }
        if ($records['AC'].Count -gt 0) {
            Write-Output '## AC -> T'
            foreach ($criterion in $records['AC']) {
                Write-Output ('{0,-9} {1,-13} {2}' -f $criterion.Id, (Get-Field $criterion 'Stav'), ($coverage[$criterion.Id] -join ', '))
            }
            Write-Output ''
        }
        # Computed numerically, so the answer does not depend on text order.
        $next = New-Object 'System.Collections.Generic.List[string]'
        foreach ($register in $registers) {
            $highest = 0
            foreach ($record in $records[$register.Prefix]) {
                $value = [int]$record.Id.Substring($register.Prefix.Length + 1)
                if ($value -gt $highest) { $highest = $value }
            }
            $next.Add($register.Prefix + '-' + ([string]($highest + 1)).PadLeft(3, '0'))
        }
        Write-Output '## Next free ID'
        Write-Output ($next -join ', ')
        Write-Output ''
    }
    foreach ($warning in $warnings) { Write-Output "WARN: $warning" }
    if ($problems.Count -gt 0) {
        Write-Output "FAIL: $($problems.Count) problem(s) in documentation."
        foreach ($problem in $problems) { Write-Output "- $problem" }
        exit 1
    }
    $counts = @($registers | ForEach-Object { '{0} {1}' -f $records[$_.Prefix].Count, $_.Prefix }) -join ', '
    Write-Output ('PASS: {0}; {1} local links; {2} warning(s).' -f $counts, $linkCount, $warnings.Count)
} catch {
    [Console]::Error.WriteLine("Docs check crashed: $($_.Exception.Message)")
    exit 2
}
