Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$checker = Join-Path $PSScriptRoot 'check-docs.ps1'
$temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) ('check-docs-test-' + [guid]::NewGuid().ToString('N'))
$utf8 = New-Object System.Text.UTF8Encoding($false)
$checks = 0

# This file stays ASCII; \uXXXX escapes produce the Czech text of the fixtures.
function U([string]$Text) { return [regex]::Unescape($Text) }

function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
    $script:checks++
}

function Write-Fixture([string]$Name, [string[]]$Lines) {
    $path = Join-Path $temporaryRoot $Name
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $path))
    [IO.File]::WriteAllText($path, (($Lines -join "`n") + "`n"), $utf8)
}

function Reset-Fixture {
    if ([IO.Directory]::Exists($temporaryRoot)) { [IO.Directory]::Delete($temporaryRoot, $true) }
    Write-Fixture 'README.md' @('# Projekt', '', (U '[SPEC](SPEC.md), [\u00fakol](TASKS.md#t-001), [mapa](AGENTS.md#2-mapa-dokument\u016f),'),
        '[pravidla](.claude/rules/), [web](https://example.org/x), `[v k\u00f3du](NEEXISTUJE.md)`.')
    Write-Fixture 'AGENTS.md' @('# AGENTS', '', (U '## 2. Mapa dokument\u016f'), '', 'Text.')
    Write-Fixture 'CLAUDE.md' @('# CLAUDE', '', '@AGENTS.md')
    Write-Fixture 'LOGS.md' @('# Log', '', '- 2026-01-01T00:00:00.000Z | status_changed/task | T-777 | Stav: a -> b')
    Write-Fixture 'PROJECT.md' @('# Projekt', '', (U '## F\u00e1ze'), '', (U '- F\u00e1ze: `realizace`'), '',
        (U '## Dal\u0161\u00ed krok'), '', 'Spustit T-002 (`/work-task T-xxx`).', '', '```markdown', '## Q-999', '- Stav: cokoli', '```', '',
        '### Zaznamy', '', '## Q-001', '', '- Otazka: A?', '- Blokuje: nic', '- Rozhodne: clovek', '- Stav: vyreseno',
        '- Vysledek: [DEC-001](DECISIONS.md#dec-001)', '', '## Provozni omezeni', '', 'Zadna.')
    Write-Fixture 'SPEC.md' @('# Specifikace', '', '## 3. Funkcni pozadavky (`FR-*`)', '', '### Zaznamy', '',
        '## FR-001', '', '- Nazev: A', '- Popis: B', '- Puvod: clovek', '- Stav: schvaleno', '- Schvaleni: [DEC-001](DECISIONS.md#dec-001)',
        '- Vazby: AC-001, AC-002', '', '## 5. Omezeni', '', '### Zaznamy', '',
        '## CON-001', '', '- Nazev: A', '- Omezeni: B', '- Puvod: clovek', '- Stav: navrh', '- Dopad: C', '',
        '## 6. Akceptacni kriteria', '', '### Zaznamy', '',
        '## AC-001', '', '- Pozadavek: FR-001', '- Podminky: A', '- Ocekavany vysledek: B', '- Zpusob overeni: C', '- Stav: schvaleno',
        '- Schvaleni: DEC-001', '',
        '## AC-002', '', '- Pozadavek: FR-001', '- Podminky: A', '- Ocekavany vysledek: B', '- Zpusob overeni: C', '- Stav: navrh')
    Write-Fixture 'DECISIONS.md' @('# Rozhodnuti', '', '## Vzor', '', '```markdown', '## DEC-001', '- Stav: navrh', '```', '', '## Zaznamy', '',
        '## DEC-001', '', '- Predmet: Rozsah', '- Typ: schvaleni-rozsahu', '- Kontext: A', '- Varianty: B', '- Vysledek: C',
        '- Duvod: D', '- Dusledky: E', '- Stav: prijato', '- Nahrazuje / Nahrazeno: -', '- Schvaleni:', '  - Rozsah: FR-001, AC-001',
        '  - Schvalil: clovek', '  - Datum: 2026-01-01')
    Write-Fixture 'TASKS.md' @('# Ukoly', '', '## Zaznamy', '',
        '## T-001', '', (U '- N\u00e1zev: A'), (U '- C\u00edl: B'), '- Vazby: AC-001', '- Rozsah: C', (U '- Z\u00e1vislosti: \u017e\u00e1dn\u00e9'),
        '- Riziko: D', (U '- Hotovo kdy\u017e: E'), (U '- Ov\u011b\u0159en\u00ed:'), (U '  - Pl\u00e1n: test'),
        (U '  - V\u00fdsledek: test pro\u0161el'), '- Stav: dokonceno', '',
        '## T-002', '', '- Nazev: A', '- Cil: B', '- Vazby: AC-001, IDEA-001', '- Rozsah: C', '- Zavislosti: T-001', '- Riziko: D',
        '- Hotovo kdyz: E', '- Overeni:', '  - Plan: test', '  - Vysledek: (vyplnit po provedeni)', '- Stav: pripraveno')
    Write-Fixture 'IDEAS.md' @('# Napady', '', '```markdown', '## IDEA-999', '- Stav: cokoli', '```', '',
        '## IDEA-001', '', '- Nazev: A', '- Popis: B', '- Puvod: C', '- Dopad: D', '- Stav: v-task', '- Vazby: [T-002](TASKS.md#t-002)', '',
        '## IDEA-002', '', '- Nazev: A', '- Popis: B', '- Puvod: C', '- Dopad: D', '- Stav: k-posouzeni')
    Write-Fixture '.claude/rules/evidence.md' @('---', 'paths:', '  - "TASKS.md"', '---', '# Cast', '', '[AGENTS](../../AGENTS.md)')
    Write-Fixture '.claude/skills/work-task/SKILL.md' @('---', 'name: work-task', "description: 'Popis.'", '---', '', '# Postup')
}

function Edit-Fixture([string]$Name, [string]$Old, [string]$New) {
    $path = Join-Path $temporaryRoot $Name
    $text = [IO.File]::ReadAllText($path, $utf8)
    if (-not $text.Contains($Old)) { throw "Fixture $Name does not contain: $Old" }
    [IO.File]::WriteAllText($path, $text.Replace($Old, $New), $utf8)
}

function Invoke-Checker([int]$ExpectedCode, [string]$ExpectedText, [string]$Options = '') {
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = (Join-Path $PSHOME 'powershell.exe')
    $start.Arguments = '-NoProfile -NonInteractive -File "' + $checker + '" -ProjectRoot "' + $temporaryRoot + '" ' + $Options
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $utf8
    $process = [Diagnostics.Process]::Start($start)
    try {
        $output = $process.StandardOutput.ReadToEnd()
        $errors = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        Assert-True ($process.ExitCode -eq $ExpectedCode) "Exit code $($process.ExitCode), expected $ExpectedCode for '$ExpectedText'. $output $errors"
        Assert-True ($output.Contains($ExpectedText)) "Expected output '$ExpectedText', got: $output $errors"
        return $output
    } finally { $process.Dispose() }
}

try {
    foreach ($scriptPath in @($checker, $PSCommandPath)) {
        $tokens = $null
        $parseErrors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$parseErrors)
        Assert-True ($parseErrors.Count -eq 0) "PowerShell syntax errors in $scriptPath."
        Assert-True (-not ([IO.File]::ReadAllText($scriptPath) -match '[^\x00-\x7F]')) "$scriptPath must stay ASCII for PowerShell 5.1."
    }

    Reset-Fixture
    [void](Invoke-Checker 0 'PASS: 1 FR, 0 NFR, 1 CON, 2 AC, 2 T, 1 DEC, 1 Q, 2 IDEA; 8 local links; 0 warning(s).')
    $overview = Invoke-Checker 0 'PASS:' '-Overview'
    Assert-True ($overview -match '(?m)^T-002\s+pripraveno\s+A\s*$') 'Overview must list records with their Stav and title.'
    Assert-True ($overview -match '(?m)^AC-001\s+schvaleno\s+T-001, T-002\s*$') 'Overview must map each AC to its tasks.'
    Assert-True ($overview.Contains('## Faze: realizace')) 'Overview must show the phase.'
    Assert-True ($overview.Contains('FR-002, NFR-001, CON-002, AC-003, T-003, DEC-002, Q-002, IDEA-003')) 'Overview must list the next free IDs.'
    foreach ($file in [IO.Directory]::GetFiles($temporaryRoot, '*.md', 'AllDirectories')) {
        [IO.File]::WriteAllText($file, [IO.File]::ReadAllText($file, $utf8).Replace("`n", "`r`n"), $utf8)
    }
    [void](Invoke-Checker 0 'PASS:')

    Reset-Fixture
    [IO.File]::Delete((Join-Path $temporaryRoot 'IDEAS.md'))
    Edit-Fixture 'TASKS.md' ', IDEA-001' ''
    [IO.File]::Delete((Join-Path $temporaryRoot 'CLAUDE.md'))
    [void](Invoke-Checker 0 'PASS: 1 FR, 0 NFR, 1 CON, 2 AC, 2 T, 1 DEC, 1 Q, 0 IDEA;')

    # Awaiting acceptance does not block dependent work.
    Reset-Fixture
    Edit-Fixture 'TASKS.md' 'Stav: dokonceno' 'Stav: k-overeni'
    Edit-Fixture 'TASKS.md' 'Stav: pripraveno' 'Stav: rozpracovano'
    [void](Invoke-Checker 0 'PASS:')

    Reset-Fixture
    Edit-Fixture 'TASKS.md' "- Vazby: AC-001`n" "- Vazby: DEC-001`n"
    Edit-Fixture 'TASKS.md' '- Vazby: AC-001, IDEA-001' '- Vazby: IDEA-001'
    [void](Invoke-Checker 0 'WARN: TASKS.md: AC-001 is schvaleno but no task covers it')

    Reset-Fixture
    Write-Fixture 'AGENTS.md' (@('# AGENTS', '', (U '## 2. Mapa dokument\u016f')) + @(1..200 | ForEach-Object { "Radek $_." }))
    [void](Invoke-Checker 0 'WARN: AGENTS.md: 203 lines')

    Reset-Fixture
    Edit-Fixture 'TASKS.md' '- Vazby: AC-001, IDEA-001' '- Vazby: AC-1000, IDEA-001'
    Edit-Fixture 'SPEC.md' '## AC-002' '## AC-1000'
    Edit-Fixture 'SPEC.md' 'Vazby: AC-001, AC-002' 'Vazby: AC-001, AC-1000'
    [void](Invoke-Checker 0 'PASS:')
    $overview = Invoke-Checker 0 'PASS:' '-Overview'
    Assert-True ($overview.Contains('AC-1001')) 'Next free IDs must be computed numerically above 999.'

    $cases = @(
        @{ Expect = 'link target does not exist: MISSING.md'; Edits = @(, @('README.md', '(SPEC.md)', '(MISSING.md)')) },
        @{ Expect = 'link target does not exist: spec.md'; Edits = @(, @('README.md', '(SPEC.md)', '(spec.md)')) },
        @{ Expect = 'link leaves the project'; Edits = @(, @('README.md', '(SPEC.md)', '(../outside.md)')) },
        @{ Expect = 'anchor does not exist: TASKS.md#t-077'; Edits = @(, @('README.md', 'TASKS.md#t-001', 'TASKS.md#t-077')) },
        @{ Expect = 'anchor does not exist: AGENTS.md#2-mapa-dokumentu'; Edits = @(, @('README.md', (U 'dokument\u016f)'), 'dokumentu)')) },
        @{ Expect = 'link target does not exist: ../../MISSING.md'; Edits = @(, @('.claude/rules/evidence.md', '../../AGENTS.md', '../../MISSING.md')) },
        @{ Expect = 'heading must contain only a valid ID such as T-001 or T-1000'; Edits = @(, @('TASKS.md', '## T-002', '## T-02')) },
        @{ Expect = 'heading must contain only a valid ID such as DEC-001'; Edits = @(, @('DECISIONS.md', "## DEC-001`n`n- Predmet", "## DEC-001: Rozsah`n`n- Predmet")) },
        @{ Expect = 'record T-003 belongs to TASKS.md'; Edits = @(, @('SPEC.md', '## CON-001', "## T-003`n`n## CON-001")) },
        @{ Expect = 'duplicate ID T-001'; Edits = @(, @('TASKS.md', '## T-002', '## T-001')) },
        @{ Expect = "invalid Stav 'dokonceno 2026-11-01'"; Edits = @(, @('TASKS.md', 'Stav: dokonceno', 'Stav: dokonceno 2026-11-01')) },
        @{ Expect = "invalid Stav 'schvaleno (DEC-001)'"; Edits = @(, @('SPEC.md', '- Stav: schvaleno', '- Stav: schvaleno (DEC-001)')) },
        @{ Expect = "invalid Stav 'v task'"; Edits = @(, @('IDEAS.md', 'Stav: k-posouzeni', 'Stav: v task')) },
        @{ Expect = 'DEC-001: fields must be in this order'; Edits = @(, @('DECISIONS.md', "- Duvod: D`n- Dusledky: E", "- Dusledky: E`n- Duvod: D")) },
        @{ Expect = 'T-002: missing field Riziko'; Edits = @(, @('TASKS.md', "- Riziko: D`n- Hotovo kdyz", '- Hotovo kdyz')) },
        @{ Expect = 'DEC-001: unknown field Poznamka'; Edits = @(, @('DECISIONS.md', '- Stav: prijato', "- Poznamka: x`n- Stav: prijato")) },
        @{ Expect = 'DEC-001: unexpected line outside a field'; Edits = @(, @('DECISIONS.md', '- Duvod: D', "Volny text.`n- Duvod: D")) },
        @{ Expect = 'IDEA-002: field Popis is empty'; Edits = @(, @('IDEAS.md', "- Popis: B`n- Puvod: C`n- Dopad: D`n- Stav: k-posouzeni", "- Popis:`n- Puvod: C`n- Dopad: D`n- Stav: k-posouzeni")) },
        @{ Expect = 'T-001: duplicate field Riziko'; Edits = @(, @('TASKS.md', ("- Riziko: D`n" + (U '- Hotovo kdy\u017e')), ("- Riziko: D`n- Riziko: X`n" + (U '- Hotovo kdy\u017e')))) },
        @{ Expect = 'T-002: unknown ID AC-077'; Edits = @(, @('TASKS.md', '- Vazby: AC-001, IDEA-001', '- Vazby: AC-077, IDEA-001')) },
        @{ Expect = 'T-002: unknown ID T-01.'; Edits = @(, @('TASKS.md', '- Zavislosti: T-001', '- Zavislosti: T-01')) },
        @{ Expect = 'PROJECT.md: text: unknown ID T-009'; Edits = @(, @('PROJECT.md', 'Spustit T-002', 'Spustit T-009')) },
        @{ Expect = 'ID range is not allowed'; Edits = @(, @('PROJECT.md', 'Spustit T-002', (U 'Spustit T-001 a\u017e T-002'))) },
        @{ Expect = 'FR-001: Stav schvaleno requires field Schvaleni'; Edits = @(, @('SPEC.md', "- Schvaleni: [DEC-001](DECISIONS.md#dec-001)`n", '')) },
        @{ Expect = 'AC-001: Stav schvaleno requires field Schvaleni'; Edits = @(, @('DECISIONS.md', 'Stav: prijato', 'Stav: ke-schvaleni')) },
        @{ Expect = 'DEC-001: Stav prijato requires field Schvaleni'; Edits = @(, @('DECISIONS.md', '  - Schvalil: clovek', '  - Podminky: zadne')) },
        @{ Expect = "DEC-001: invalid Typ 'rozsah'"; Edits = @(, @('DECISIONS.md', 'Typ: schvaleni-rozsahu', 'Typ: rozsah')) },
        @{ Expect = 'DEC-001: Stav nahrazeno requires the replacing DEC-*'; Edits = @(, @('DECISIONS.md', 'Stav: prijato', 'Stav: nahrazeno')) },
        @{ Expect = 'DEC-001: refers to itself'; Edits = @(, @('DECISIONS.md', 'Nahrazeno: -', 'Nahrazeno: DEC-001')) },
        @{ Expect = 'T-001: Stav dokonceno requires a real result'; Edits = @(, @('TASKS.md', (U 'test pro\u0161el'), '(vyplnit po provedeni)')) },
        @{ Expect = 'T-002: Stav k-overeni requires a real result'; Edits = @(, @('TASKS.md', 'Stav: pripraveno', 'Stav: k-overeni')) },
        @{ Expect = 'T-002: Stav blokovano requires the reason in field Poznamky'; Edits = @(, @('TASKS.md', 'Stav: pripraveno', 'Stav: blokovano')) },
        @{ Expect = 'T-002: Stav pripraveno but dependency T-001 is not dokonceno or k-overeni'; Edits = @(, @('TASKS.md', 'Stav: dokonceno', 'Stav: rozpracovano')) },
        @{ Expect = 'T-002: task depends on itself'; Edits = @(, @('TASKS.md', 'Zavislosti: T-001', 'Zavislosti: T-002')) },
        @{ Expect = 'T-002 must link back to IDEA-001'; Edits = @(, @('TASKS.md', '- Vazby: AC-001, IDEA-001', '- Vazby: AC-001')) },
        @{ Expect = "IDEA-001: task T-002 refers to it, so Stav must be 'v-task'"; Edits = @(, @('IDEAS.md', 'Stav: v-task', 'Stav: odlozeno')) },
        @{ Expect = "IDEA-002: Stav 'v-task' requires a task link"; Edits = @(, @('IDEAS.md', 'Stav: k-posouzeni', 'Stav: v-task')) },
        @{ Expect = 'Q-001: Stav vyreseno requires field Vysledek'; Edits = @(, @('PROJECT.md', "- Vysledek: [DEC-001](DECISIONS.md#dec-001)`n", '')) },
        @{ Expect = "invalid phase 'hotovo'"; Edits = @(, @('PROJECT.md', '`realizace`', '`hotovo`')) },
        @{ Expect = 'with the phase slug is missing'; Edits = @(, @('PROJECT.md', (U '- F\u00e1ze: `realizace`'), 'Faze je realizace.')) },
        @{ Expect = 'CLAUDE.md: the import @AGENTS.md'; Edits = @(, @('CLAUDE.md', '@AGENTS.md', '`@AGENTS.md`')) },
        @{ Expect = 'CLAUDE.md: first line must be a level-1 heading'; Edits = @(, @('CLAUDE.md', '# CLAUDE', 'CLAUDE')) },
        @{ Expect = "frontmatter name must be 'work-task'"; Edits = @(, @('.claude/skills/work-task/SKILL.md', 'name: work-task', 'name: jiny')) },
        @{ Expect = 'frontmatter must start on the first line'; Edits = @(, @('.claude/skills/work-task/SKILL.md', "---`nname:", "`n---`nname:")) },
        @{ Expect = 'frontmatter of a rule part must contain paths'; Edits = @(, @('.claude/rules/evidence.md', 'paths:', 'globs:')) },
        @{ Expect = 'IDEAS.md: unclosed code fence'; Edits = @(, @('IDEAS.md', "- Stav: cokoli`n``````", '- Stav: cokoli')) }
    )
    foreach ($case in $cases) {
        Reset-Fixture
        foreach ($edit in $case.Edits) { Edit-Fixture $edit[0] $edit[1] $edit[2] }
        [void](Invoke-Checker 1 $case.Expect)
    }

    Reset-Fixture
    Edit-Fixture 'DECISIONS.md' "- Nahrazuje / Nahrazeno: -" "- Nahrazuje / Nahrazeno: DEC-002"
    $path = Join-Path $temporaryRoot 'DECISIONS.md'
    [IO.File]::AppendAllText($path, ("`n## DEC-002`n`n- Predmet: Nove`n- Typ: technicke-rozhodnuti`n- Kontext: A`n- Varianty: B`n" +
        "- Vysledek: C`n- Duvod: D`n- Dusledky: E`n- Stav: navrh`n- Nahrazuje / Nahrazeno: -`n"), $utf8)
    [void](Invoke-Checker 1 'DEC-002 must link back to DEC-001')

    Reset-Fixture
    [IO.File]::Delete((Join-Path $temporaryRoot 'LOGS.md'))
    [void](Invoke-Checker 1 'LOGS.md: file is missing')
    Write-Output "PASS: $checks checks (isolated fixtures, project documents untouched)."
} finally {
    if ([IO.Directory]::Exists($temporaryRoot)) { [IO.Directory]::Delete($temporaryRoot, $true) }
}
