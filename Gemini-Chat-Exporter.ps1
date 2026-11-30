<#
.SYNOPSIS
    Estrattore di conversazioni da AI (Gemini, DeepSeek, ecc.).
.DESCRIPTION
    Legge un file Markdown, estrae i turni User/Response e li esporta in TXT.
    (Il supporto HTML è previsto per la v1.1: vedere TODO nel codice.)
.PARAMETER InputFile
    Percorso del file Markdown di input. Se omesso, apre la finestra di dialogo.
.PARAMETER Mode
    'user' (solo prompt) o 'full' (prompt + response). Se omesso, chiede interattivamente.
.EXAMPLE
    .\PS-AiConversationExtractor.ps1 -InputFile "chat.md" -Mode full
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false, Position = 0)]
    [string]$InputFile,

    [Parameter(Mandatory = $false)]
    [ValidateSet('user', 'full')]
    [string]$Mode
)

# ============================================================
# FUNZIONI DI PULIZIA
# ============================================================

function Remove-MarkdownEscape {
    param([string]$Text)
    return [regex]::Replace($Text, '\\([!.\-?()\[\]*_#`~>])', '$1')
}

function Clear-Block {
    param([string]$Text)
    $Text = [regex]::Replace($Text, '(?m)^\s*-{2,}\s*$', '')
    $Text = Remove-MarkdownEscape -Text $Text
    $Text = $Text.Trim()

    if ($Text.EndsWith('*') -and -not $Text.EndsWith('**')) {
        $Text = $Text.Substring(0, $Text.Length - 1).Trim()
    }
    return $Text
}

function Get-SafeFileName {
    param([string]$Name)
    return [regex]::Replace($Name, '[<>:"/\\|?*]', '_')
}

# ============================================================
# ESTRAZIONE TURNI
# ============================================================

function Get-ConversationTurns {
    param(
        [string]$Text,
        [bool]$IncludeResponse
    )

    $Text = $Text.Replace("`r`n", "`n").Replace("`r", "`n")

    $turnPattern = '(?msi)^\s*\*?\s*(User\s+prompt|Response)\s*:\s*(.*?)(?=^\s*(?:\*?\s*User\s+prompt\s*:|Response\s*:|---\s*$)|\Z)'

    $estratti = [System.Collections.Generic.List[object]]::new()

    foreach ($match in [regex]::Matches($Text, $turnPattern)) {
        $ruolo = $match.Groups[1].Value.Trim().ToLower()
        $contenuto = Clear-Block -Text $match.Groups[2].Value

        if ([string]::IsNullOrWhiteSpace($contenuto)) { continue }

        if ($ruolo.StartsWith('user')) {
            $estratti.Add([PSCustomObject]@{ role = 'user'; content = $contenuto })
        }
        elseif ($ruolo -eq 'response' -and $IncludeResponse) {
            $estratti.Add([PSCustomObject]@{ role = 'response'; content = $contenuto })
        }
    }

    return $estratti
}

# ============================================================
# INPUT UTENTE
# ============================================================

function Read-ModeChoice {
    while ($true) {
        $scelta = (Read-Host "Vuoi solo lo user o anche il response? [u = solo user / a = anche response]").Trim().ToLower()
        if ($scelta -in @('u', 'user', 'solo user', '1')) { return $false }
        if ($scelta -in @('a', 'anche', 'response', 'anche response', '2')) { return $true }
        Write-Host "Scelta non valida. Digita 'u' per solo user oppure 'a' per anche response." -ForegroundColor Yellow
    }
}

function Select-MarkdownFile {
    try {
        Add-Type -AssemblyName System.Windows.Forms | Out-Null

        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title = "Scegli il file della conversazione (solo .md o .markdown)"
        $dialog.Filter = "File Markdown (*.md;*.markdown)|*.md;*.markdown"
        $dialog.Multiselect = $false

        if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }

        $percorso = Get-Item -LiteralPath $dialog.FileName
        if ($percorso.Extension.ToLower() -notin @('.md', '.markdown')) {
            Write-Host "Errore: il file '$($percorso.Name)' non è un Markdown." -ForegroundColor Red
            return $null
        }
        return $percorso
    }
    catch {
        Write-Host "Finestra di dialogo non disponibile: inserisci il percorso a mano." -ForegroundColor Yellow
        $percorso = (Read-Host "Percorso completo del file da analizzare").Trim().Trim('"')
        if ([string]::IsNullOrWhiteSpace($percorso)) { return $null }

        $p = Get-Item -LiteralPath $percorso -ErrorAction SilentlyContinue
        if (-not $p) { Write-Host "File non trovato: $percorso" -ForegroundColor Red; return $null }
        if ($p.Extension.ToLower() -notin @('.md', '.markdown')) {
            Write-Host "Errore: il file '$($p.Name)' non è un Markdown." -ForegroundColor Red
            return $null
        }
        return $p
    }
}

# ============================================================
# RENDERER DI OUTPUT
# ============================================================

<#
    RENDERER TXT (unico disponibile in v1.0)

    TODO v1.1: aggiungere qui un renderer HTML.
    Basterà creare una funzione Write-HtmlOutput con la stessa firma
    (param: $Turni, $OutputPath, $IncludeResponse) e uno switch
    nel main per scegliere quale renderer usare. La logica di
    estrazione (Get-ConversationTurns) rimane invariata.
#>
function Write-TxtOutput {
    param(
        [object[]]$Turni,
        [string]$OutputPath,
        [bool]$IncludeResponse
    )

    $separatore = if ($IncludeResponse) { "`n`n---`n`n" } else { "`n`n" }

    $righe = foreach ($turno in $Turni) {
        if ($IncludeResponse) {
            "[$($turno.role.ToUpper())]`n$($turno.content)"
        }
        else {
            $turno.content
        }
    }

    $testoFinale = $righe -join $separatore
    $testoFinale = [regex]::Replace($testoFinale, '\n{3,}', "`n`n").Trim() + "`n"

    # Scrittura senza BOM (compatibile PS 5.1 e PS 7+)
    [System.IO.File]::WriteAllText(
        $OutputPath,
        $testoFinale,
        [System.Text.UTF8Encoding]::new($false)
    )
}

# ============================================================
# LOG
# ============================================================

function Write-LogEntry {
    param([string]$LogPath, [string]$Message)
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Add-Content -Path $LogPath -Value "[$timestamp] $Message" -Encoding UTF8
}

# ============================================================
# MAIN
# ============================================================

Write-Host "=== Estrattore Conversazioni AI ===" -ForegroundColor Cyan

# 1. Input
if ($InputFile) {
    $inputPath = Get-Item -LiteralPath $InputFile -ErrorAction SilentlyContinue
    if (-not $inputPath) { Write-Host "File non trovato: $InputFile" -ForegroundColor Red; exit 1 }
}
else {
    $inputPath = Select-MarkdownFile
}

if (-not $inputPath) { Write-Host "Nessun file valido selezionato." -ForegroundColor Red; exit 1 }

if ($inputPath.Extension.ToLower() -notin @('.md', '.markdown')) {
    Write-Host "Errore: il file '$($inputPath.Name)' non è un Markdown." -ForegroundColor Red
    exit 1
}

# 2. Modalità
$includeResponse = if ($Mode) { $Mode -eq 'full' } else { Read-ModeChoice }

# 3. Lettura
try {
    $contenuto = Get-Content -LiteralPath $inputPath.FullName -Raw -Encoding UTF8
}
catch {
    Write-Host "Errore di lettura: $_" -ForegroundColor Red
    exit 1
}

# 4. Estrazione
$inizio = Get-Date
$turni = Get-ConversationTurns -Text $contenuto -IncludeResponse $includeResponse
$durata = (Get-Date) - $inizio

if (-not $turni -or $turni.Count -eq 0) {
    Write-Host "Nessun turno riconosciuto nel file." -ForegroundColor Yellow
    exit 1
}

# 5. Output (sempre TXT in v1.0)
$stem = Get-SafeFileName -Name $inputPath.BaseName
$outputPath = Join-Path $inputPath.DirectoryName "$($stem)_estratto.txt"

if ($outputPath -eq $inputPath.FullName) {
    $outputPath = Join-Path $inputPath.DirectoryName "$($stem)_estratto_2.txt"
}

try {
    Write-TxtOutput -Turni $turni -OutputPath $outputPath -IncludeResponse $includeResponse
}
catch {
    Write-Host "Non riesco a scrivere '$outputPath': $_" -ForegroundColor Red
    exit 1
}

# 6. Log
$logPath = Join-Path $inputPath.DirectoryName "estrazione.log"
$modalitaStr = if ($includeResponse) { 'user + response' } else { 'solo user prompt' }
$outputSize = (Get-Item $outputPath).Length

Write-LogEntry -LogPath $logPath -Message (
    "File: $($inputPath.Name) | Turni: $($turni.Count) | Modalità: $modalitaStr | " +
    "Formato: txt | Tempo: $($durata.TotalSeconds.ToString('F2'))s | Output: $(Split-Path $outputPath -Leaf)"
)

# 7. Riepilogo
Write-Host ""
Write-Host "Fatto! Estratti $($turni.Count) elementi ($modalitaStr) in " -ForegroundColor Green -NoNewline
Write-Host "'$outputPath'" -ForegroundColor Cyan -NoNewline
Write-Host " ($outputSize byte, $($durata.TotalSeconds.ToString('F2'))s)."

# Dettaglio per ruolo (solo se includeResponse è true)
if ($includeResponse) {
    $userCount = ($turni | Where-Object { $_.role -eq 'user' }).Count
    $responseCount = ($turni | Where-Object { $_.role -eq 'response' }).Count
    Write-Host "  Dettaglio: $userCount prompt utente, $responseCount risposte" -ForegroundColor DarkGray
}

Write-Host "Log: $logPath" -ForegroundColor Gray