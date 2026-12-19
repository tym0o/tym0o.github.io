# Verlinkt neue Websites auf der Startseite und laedt alles zu GitHub hoch.
# Start per Doppelklick auf "Websites veroeffentlichen.cmd".
param([switch]$Ja)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$seite = 'https://tym0o.github.io/'
$utf8 = New-Object Text.UTF8Encoding($false)
$start = Join-Path $PSScriptRoot 'index.html'

function Stop-Mit([string]$text) { Write-Host ''; Write-Host $text -ForegroundColor Red; exit 1 }
function Invoke-Git { & git @args; if ($LASTEXITCODE -ne 0) { Stop-Mit "Fehler bei: git $($args[0]). Es wurde nichts weiter gemacht." } }

if ((git branch --show-current) -ne 'main') { Stop-Mit 'Der Ordner steht nicht auf dem Branch "main". Bitte erst dorthin wechseln.' }

# 1. Startseite an die vorhandenen Ordner anpassen
$html = [IO.File]::ReadAllText($start, $utf8)
$neu = @()
$ordner = @(Get-ChildItem -LiteralPath $PSScriptRoot -Directory | Where-Object { $_.Name -notmatch '^\.' })
foreach ($o in $ordner) {
  $index = Join-Path $o.FullName 'index.html'
  if (-not (Test-Path -LiteralPath $index)) { Write-Host "Hinweis: '$($o.Name)' hat keine index.html und wird nicht verlinkt." -ForegroundColor Yellow; continue }
  $link = [Uri]::EscapeDataString($o.Name) + '/'
  if ($html.Contains("href=`"$link`"")) { continue }
  $inhalt = [IO.File]::ReadAllText($index, $utf8)
  $titel = [Net.WebUtility]::HtmlEncode($o.Name); $info = ''
  if ($inhalt -match '(?is)<title[^>]*>\s*([^<]+?)\s*</title>') { $titel = $Matches[1] -replace '\s+', ' ' }
  if ($inhalt -match '(?is)<meta\s+name="description"\s+content="([^"<>]*)"') { $info = $Matches[1] -replace '\s+', ' ' }
  $zeile = "  <a href=`"$link`"><b>$titel</b><span>$info</span></a>`n"
  $ende = $html.LastIndexOf('</main>')
  if ($ende -lt 0) { Stop-Mit 'In der index.html im Hauptordner fehlt </main>, deshalb kann ich den Link nicht einfuegen.' }
  $html = $html.Insert($ende, $zeile)
  $neu += $link
}
# Links zu geloeschten Ordnern entfernen
$html = [regex]::Replace($html, '(?m)^[ \t]*<a href="([^"/:]+)/">.*</a>[ \t]*\r?\n', {
  param($m)
  if (Test-Path -LiteralPath (Join-Path $PSScriptRoot ([Uri]::UnescapeDataString($m.Groups[1].Value)))) { $m.Value } else { '' }
})
if ($html -cne [IO.File]::ReadAllText($start, $utf8)) { [IO.File]::WriteAllText($start, $html, $utf8) }

# 2. Zeigen, was sich geaendert hat
Invoke-Git -c core.safecrlf=false add -A
$status = @(git -c core.quotepath=false diff --cached --name-status)
Invoke-Git fetch -q origin
$offen = [int](git rev-list --count origin/main..main)
if (-not $status.Count -and -not $offen) { Write-Host ''; Write-Host 'Alles ist schon online. Es gibt nichts Neues.' -ForegroundColor Green; exit 0 }
if ($status.Count) {
  Write-Host ''; Write-Host 'Das wird veroeffentlicht (A = neu, M = geaendert, D = geloescht, R = umbenannt):'
  $status | ForEach-Object { Write-Host "  $_" }
  $gross = @(git -c core.quotepath=false diff --cached --name-only --diff-filter=d | Where-Object { (Get-Item -LiteralPath $_).Length -gt 95MB })
  if ($gross.Count) { Stop-Mit "Zu gross fuer GitHub (hoechstens 100 MB): $($gross -join ', ')" }
  Write-Host ''; Write-Host 'Achtung: Alles davon kann danach jeder im Internet sehen.' -ForegroundColor Yellow
  $text = ''
  if (-not $Ja) { $text = Read-Host 'Was hast du geaendert? Kurz eintippen oder nur Enter druecken (n = abbrechen)' }
  if ($text -eq 'n') { Write-Host 'Abgebrochen. Es wurde nichts hochgeladen.'; exit 0 }
  if (-not $text) { $text = if ($neu.Count) { 'Neue Website: ' + (($neu | ForEach-Object { [Uri]::UnescapeDataString($_.TrimEnd('/')) }) -join ', ') } else { 'Websites aktualisiert' } }
  # Text ueber eine Datei uebergeben, damit Umlaute und Anfuehrungszeichen heil bleiben
  $datei = [IO.Path]::GetTempFileName()
  try { [IO.File]::WriteAllText($datei, $text, $utf8); Invoke-Git commit -q -F $datei } finally { Remove-Item -LiteralPath $datei }
}

# 3. Hochladen
if ([int](git rev-list --count main..origin/main)) { Invoke-Git pull -q --rebase origin main }
Invoke-Git push -q origin main
Write-Host ''; Write-Host 'Fertig hochgeladen. In ein paar Minuten ist es online:' -ForegroundColor Green
Write-Host "  $seite"
$neu | ForEach-Object { Write-Host "  $seite$_" }
Write-Host 'Siehst du noch den alten Stand, warte kurz und lade mit Strg+F5 neu.'
