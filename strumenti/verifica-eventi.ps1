# Verifica events.json prima del commit. Esce con codice 0 se il file è valido, 1 se ci sono errori.
# Uso (dalla cartella del sito):
#   powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\verifica-eventi.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\verifica-eventi.ps1 -File altro.json -Precedente vecchio.json
# Se -Precedente non è indicato e git è disponibile, confronta con la versione dell'ultimo commit.
param(
  [string]$File = "",
  [string]$Precedente = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
if (-not $File) { $File = Join-Path $root "events.json" }

$errori = New-Object System.Collections.Generic.List[string]
$avvisi = New-Object System.Collections.Generic.List[string]
function Err($m) { $script:errori.Add($m) }
function Avv($m) { $script:avvisi.Add($m) }
function Testo($v) { return ($v -is [string]) -and ($v.Trim().Length -gt 0) }
function Fine {
  foreach ($a in $avvisi) { Write-Host "AVVISO: $a" }
  foreach ($e in $errori) { Write-Host "ERRORE: $e" }
  if ($errori.Count) { Write-Host "events.json NON valido ($($errori.Count) errori): non fare il commit."; exit 1 }
  Write-Host "events.json valido: $($script:nEv) eventi, $($script:nGr) giorni, aggiornato al $($script:agg)."; exit 0
}
$script:nEv = 0; $script:nGr = 0; $script:agg = ""

# --- lettura ---
if (-not (Test-Path $File)) { Err "file non trovato: $File"; Fine }
$raw = [IO.File]::ReadAllText($File, [Text.Encoding]::UTF8)
try { $d = $raw | ConvertFrom-Json } catch { Err "il file non è JSON valido: $($_.Exception.Message)"; Fine }

$oggi = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, "W. Europe Standard Time").ToString("yyyy-MM-dd")
$reData = '^\d{4}-\d{2}-\d{2}$'
$reOra = '^([01]\d|2[0-3]):[0-5]\d$'
function DataVera($s) { $x = [DateTime]::MinValue; return [DateTime]::TryParseExact($s, "yyyy-MM-dd", [Globalization.CultureInfo]::InvariantCulture, 0, [ref]$x) }

# --- campi principali ---
foreach ($k in $d.PSObject.Properties.Name) { if ($k -notin @("aggiornato","fonte","groups","events")) { Avv "campo sconosciuto in cima al file: $k" } }
if (-not ($d.aggiornato -is [string]) -or $d.aggiornato -notmatch $reData -or -not (DataVera $d.aggiornato)) { Err "aggiornato deve essere una data AAAA-MM-GG" }
elseif ($d.aggiornato -gt $oggi) { Err "aggiornato ($($d.aggiornato)) è nel futuro (oggi a Roma è $oggi)" }
$script:agg = $d.aggiornato
if ($d.groups -isnot [array]) { Err "groups deve essere un elenco"; Fine }
if ($d.events -isnot [array] -or $d.events.Count -eq 0) { Err "events deve essere un elenco non vuoto"; Fine }

# --- giorni (groups) ---
$giorni = @{}
$i = 0
foreach ($g in $d.groups) {
  $i++; $dove = "groups[$i]"
  if (-not (Testo $g.g)) { Err "$dove senza g"; continue }
  if ($g.g -ne "rec" -and ($g.g -notmatch $reData -or -not (DataVera $g.g))) { Err "$dove g='$($g.g)': serve 'rec' o una data AAAA-MM-GG" }
  if ($giorni.ContainsKey($g.g)) { Err "$dove giorno ripetuto: $($g.g)" }
  $giorni[$g.g] = 0
  if (-not (Testo $g.title)) { Err "$dove ($($g.g)) senza title" }
  if ($null -ne $g.note -and -not ($g.note -is [string])) { Err "$dove ($($g.g)) note deve essere testo" }
  foreach ($k in $g.PSObject.Properties.Name) { if ($k -notin @("g","title","note")) { Avv "$dove campo sconosciuto: $k" } }
}
if (-not $giorni.ContainsKey("rec")) { Avv "manca il gruppo 'rec' (Sempre in corso)" }

# --- eventi ---
$ids = @{}
$campi = @("id","g","times","wsub","venue","kind","slot","bk","title","sub","desc","book")
$i = 0
foreach ($e in $d.events) {
  $i++; $dove = "events[$i]"
  if (-not (Testo $e.id)) { Err "$dove senza id"; continue }
  $dove = "evento '$($e.id)'"
  if ($e.id -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { Err "$dove id: solo lettere minuscole, numeri e trattini" }
  if ($ids.ContainsKey($e.id)) { Err "$dove id ripetuto" }
  $ids[$e.id] = $e
  foreach ($k in $e.PSObject.Properties.Name) { if ($k -notin $campi) { Avv "$dove campo sconosciuto: $k" } }

  if (-not (Testo $e.g) -or -not $giorni.ContainsKey($e.g)) { Err "$dove g='$($e.g)' non è tra i giorni di groups" } else { $giorni[$e.g]++ }
  if ($e.times -isnot [array] -or $e.times.Count -eq 0) { Err "$dove times deve essere un elenco non vuoto" }
  else { foreach ($t in $e.times) { if (-not (Testo $t)) { Err "$dove times contiene un valore vuoto" } } }
  if ($null -ne $e.wsub -and -not (Testo $e.wsub)) { Err "$dove wsub deve essere testo" }
  if ($e.venue -notin @("671","plus","?")) { Err "$dove venue='$($e.venue)': usa '671', 'plus' o '?'" }
  if (-not (Testo $e.kind)) { Err "$dove senza kind" }
  if ($e.slot -isnot [array] -or $e.slot.Count -ne 2 -or $e.slot[0] -notmatch $reOra -or $e.slot[1] -notmatch $reOra) { Err "$dove slot deve essere [""HH:MM"",""HH:MM""]" }
  if ($null -eq $e.bk -or -not (Testo $e.bk.t) -or -not ($e.bk.need -is [bool])) { Err "$dove bk deve essere {t: testo, need: true/false}" }
  if (-not (Testo $e.title)) { Err "$dove senza title" }
  if (-not (Testo $e.sub)) { Err "$dove senza sub" }
  if ($e.desc -isnot [array] -or $e.desc.Count -eq 0) { Err "$dove desc deve essere un elenco di paragrafi" }
  else { foreach ($p in $e.desc) { if (-not (Testo $p)) { Err "$dove desc contiene un paragrafo vuoto" } } }
  if ($null -eq $e.book -or -not (Testo $e.book.text)) { Err "$dove book.text mancante" }
  else {
    foreach ($k in $e.book.PSObject.Properties.Name) { if ($k -notin @("text","email","after","links")) { Avv "$dove campo sconosciuto in book: $k" } }
    if ($null -ne $e.book.email -and ($e.book.email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$')) { Err "$dove book.email non valida" }
    if ($null -ne $e.book.after -and -not (Testo $e.book.after)) { Err "$dove book.after deve essere testo" }
    if ($null -ne $e.book.after -and $null -eq $e.book.email) { Avv "$dove book.after senza email: la pagina lo mostra solo insieme all'email" }
    if ($null -ne $e.book.links) {
      if ($e.book.links -isnot [array]) { Err "$dove book.links deve essere un elenco" }
      else { foreach ($l in $e.book.links) { if (-not (Testo $l.l) -or -not ($l.u -is [string]) -or $l.u -notmatch '^https://\S+$') { Err "$dove link non valido (servono l e u con https://)" } } }
    }
  }
  if ($e.g -ne "rec" -and $e.g -lt $oggi) { Avv "$dove è di un giorno passato ($($e.g)): si può togliere" }
}
foreach ($k in $giorni.Keys) { if ($giorni[$k] -eq 0 -and $k -ne "rec") { Avv "il giorno $k in groups non ha eventi" } }
$script:nEv = $d.events.Count; $script:nGr = $d.groups.Count

# --- confronto con la versione precedente ---
$prevRaw = $null
if ($Precedente) { if (Test-Path $Precedente) { $prevRaw = [IO.File]::ReadAllText($Precedente, [Text.Encoding]::UTF8) } }
elseif (Get-Command git -ErrorAction SilentlyContinue) {
  Push-Location $root
  try { $prevRaw = (& git show HEAD:events.json 2>$null) -join "`n" } catch { $prevRaw = $null }
  Pop-Location
}
if ($prevRaw) {
  try {
    $p = $prevRaw | ConvertFrom-Json
    $futuriPrima = @($p.events | Where-Object { $_.g -eq "rec" -or $_.g -ge $oggi })
    $spariti = @($futuriPrima | Where-Object { -not $ids.ContainsKey($_.id) })
    foreach ($s in $spariti) { Avv "evento futuro tolto rispetto alla versione precedente: $($s.id) ($($s.g))" }
    if ($futuriPrima.Count -ge 4 -and $spariti.Count * 2 -gt $futuriPrima.Count) {
      Err "spariscono $($spariti.Count) eventi futuri su $($futuriPrima.Count): probabile lettura sbagliata del sito"
    }
    foreach ($q in $p.events) {
      if ($ids.ContainsKey($q.id) -and $q.venue -eq "?" -and $ids[$q.id].venue -ne "?") { Avv "evento '$($q.id)': la sede passa da '?' a '$($ids[$q.id].venue)' (la scelta fatta a mano nella pagina non vale più)" }
    }
  } catch { Avv "versione precedente non leggibile: confronto saltato" }
}
Fine
