# YouTube-Helfer fuer Schnittplatz. Laeuft nur auf diesem PC (localhost) und nutzt yt-dlp.
param([string]$YtDlp, [switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
$port = 8723
$origins = @('https://tym0o.github.io', "http://localhost:$port")
$work = Join-Path $env:TEMP 'Schnittplatz-YouTube'

function Find-YtDlp {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
  (Get-Command yt-dlp -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
}
if (-not $YtDlp) { $YtDlp = Find-YtDlp }
if (-not $YtDlp -and $NoBrowser) { return }
if (-not $YtDlp) {
  Write-Host 'Es fehlt noch yt-dlp, das die Videos laedt. Windows installiert es samt FFmpeg und Deno ueber winget.'
  if ((Read-Host 'Jetzt installieren? (j/n)') -ne 'j') { return }
  winget install --id yt-dlp.yt-dlp --exact --source winget
  $YtDlp = Find-YtDlp
  if (-not $YtDlp) { Write-Host 'yt-dlp wurde nicht gefunden. Bitte dieses Fenster schliessen und den Helfer neu starten.'; return }
}

# Auf Wunsch startet der Helfer unsichtbar mit Windows (Verknuepfung im Autostart-Ordner)
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'Schnittplatz YouTube-Helfer.lnk'
if (-not $NoBrowser -and -not (Test-Path -LiteralPath $link)) {
  Write-Host 'Der Helfer kann ab jetzt unsichtbar mit Windows starten. Dann brauchst du dieses Fenster nie wieder.'
  Write-Host 'Rueckgaengig: Windows-Taste + R, shell:startup eingeben, Verknuepfung loeschen.'
  if ((Read-Host 'Automatisch starten? (j/n)') -eq 'j') {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $s.TargetPath = "$PSHOME\powershell.exe"; $s.WindowStyle = 7
    $s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -NoBrowser"
    $s.Save()
    Write-Host 'Eingerichtet.'
  }
}

function Send-Bytes($res, [int]$code, [string]$type, [byte[]]$data) {
  $res.StatusCode = $code; $res.ContentType = $type; $res.ContentLength64 = $data.Length
  $res.OutputStream.Write($data, 0, $data.Length)
}
function Send-Json($res, [int]$code, $obj) {
  Send-Bytes $res $code 'application/json; charset=utf-8' ([Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json -Compress)))
}
function Read-Shared([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return '' }
  $fs = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
  try { (New-Object IO.StreamReader($fs)).ReadToEnd() } finally { $fs.Dispose() }
}

$jobs = @{}
$listener = New-Object Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try { $listener.Start() } catch { Write-Host "Der Helfer laeuft anscheinend schon (Port $port ist belegt)."; if (-not $NoBrowser) { Start-Process "http://localhost:$port/" }; return }
Write-Host 'YouTube-Helfer laeuft. Fenster offen lassen, solange du Videos einfuegst.'
Write-Host "Schnittplatz: http://localhost:$port/"
if (-not $NoBrowser) { Start-Process "http://localhost:$port/" }

try {
  while ($listener.IsListening) {
    # Kurz warten statt blockieren, damit Strg+C funktioniert
    $wait = $listener.GetContextAsync()
    while (-not $wait.AsyncWaitHandle.WaitOne(300)) { }
    $ctx = $wait.GetAwaiter().GetResult(); $req = $ctx.Request; $res = $ctx.Response
    try {
      $path = $req.Url.AbsolutePath
      $origin = $req.Headers['Origin']
      if ($origin -and $origins -notcontains $origin) { Send-Json $res 403 @{ error = 'Diese Webseite darf den Helfer nicht benutzen.' }; continue }
      if ($origin) {
        $res.Headers['Access-Control-Allow-Origin'] = $origin
        $res.Headers['Vary'] = 'Origin'
        $res.Headers['Access-Control-Allow-Headers'] = 'X-Schnittplatz'
        $res.Headers['Access-Control-Allow-Methods'] = 'GET, POST'
        $res.Headers['Access-Control-Allow-Private-Network'] = 'true'
      }
      if ($req.HttpMethod -eq 'OPTIONS') { $res.StatusCode = 204; continue }

      if ($path -eq '/' -or $path -eq '/index.html') {
        $res.Headers['Cache-Control'] = 'no-cache'
        Send-Bytes $res 200 'text/html; charset=utf-8' ([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'index.html')))
        continue
      }
      if (-not $path.StartsWith('/api/')) { Send-Json $res 404 @{ error = 'Nicht gefunden' }; continue }
      if ($req.Headers['X-Schnittplatz'] -ne '1') { Send-Json $res 403 @{ error = 'Nicht erlaubt' }; continue }

      if ($path -eq '/api/start' -and $req.HttpMethod -eq 'POST') {
        $id = $req.QueryString['id']; $h = $req.QueryString['res']
        if ($id -notmatch '\A[A-Za-z0-9_-]{11}\z' -or $h -notmatch '\A(1080|720|480)\z') { Send-Json $res 400 @{ error = 'Ungueltiger Link' }; continue }
        $job = [Guid]::NewGuid().ToString('N'); $dir = Join-Path $work $job
        New-Item -ItemType Directory -Force $dir | Out-Null
        $arg = "--no-playlist --newline --color never --windows-filenames -N 8 --match-filters !is_live -S vcodec:h264,res:$h,acodec:aac " +
          "--merge-output-format mp4 --remux-video mp4 --progress-template `"download:P %(progress._percent_str)s`" " +
          "-o `"$dir\%(title).100B.%(ext)s`" -- `"https://www.youtube.com/watch?v=$id`""
        $p = Start-Process -FilePath $YtDlp -ArgumentList $arg -PassThru -WindowStyle Hidden -RedirectStandardOutput "$dir\out.log" -RedirectStandardError "$dir\err.log"
        $null = $p.Handle # noetig, damit ExitCode spaeter lesbar ist
        $jobs[$job] = @{ p = $p; dir = $dir }
        Write-Host "Lade $id ..."
        Send-Json $res 200 @{ job = $job }; continue
      }

      $key = [string]$req.QueryString['job']; $job = $jobs[$key]
      if (-not $job) { Send-Json $res 404 @{ error = 'Unbekannter Auftrag' }; continue }
      $file = Get-ChildItem -LiteralPath $job.dir -Filter *.mp4 | Where-Object { $_.Name -notmatch '\.(f\d+[^.]*|temp)\.mp4$' } | Select-Object -First 1

      if ($path -eq '/api/status') {
        if (-not $job.p.HasExited) {
          $m = [regex]::Matches((Read-Shared "$($job.dir)\out.log"), 'P\s+([\d.]+)%'); $pc = 0.0
          if ($m.Count) { $pc = [double]::Parse($m[$m.Count - 1].Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) }
          Send-Json $res 200 @{ state = 'running'; percent = $pc }
        } elseif ($job.p.ExitCode -eq 0 -and $file) {
          Send-Json $res 200 @{ state = 'done'; name = $file.Name }
        } else {
          $e = (Read-Shared "$($job.dir)\err.log") -split "`r?`n" | Where-Object { $_ -match '^ERROR' } | Select-Object -Last 1
          if (-not $e) { $e = 'Das Video konnte nicht geladen werden (Livestreams gehen nicht).' }
          Write-Host $e
          Remove-Item -LiteralPath $job.dir -Recurse -Force; $jobs.Remove($key)
          Send-Json $res 200 @{ state = 'error'; error = [string]$e }
        }
      } elseif ($path -eq '/api/file' -and $file -and $job.p.HasExited) {
        $res.ContentType = 'video/mp4'; $res.ContentLength64 = $file.Length
        $fs = [IO.File]::OpenRead($file.FullName)
        try { $fs.CopyTo($res.OutputStream) } finally { $fs.Dispose() }
        Remove-Item -LiteralPath $job.dir -Recurse -Force; $jobs.Remove($key)
        Write-Host 'Eingefuegt.'
      } else { Send-Json $res 404 @{ error = 'Nicht gefunden' } }
    } catch { Write-Host "Fehler: $($_.Exception.Message)"; try { $res.StatusCode = 500 } catch { } }
    finally { try { $res.Close() } catch { } }
  }
} finally {
  foreach ($j in $jobs.Values) { if (-not $j.p.HasExited) { $j.p.Kill() } }
  $listener.Close()
}
