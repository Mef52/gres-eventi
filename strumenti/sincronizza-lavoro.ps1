# Copia gli orari di lavoro dal Google Calendar ("Lavoro" nel calendario Importanti) al sito (raccolta "lavoro").
# Il file -Eventi lo prepara l'attività pianificata di Claude leggendo il calendario:
#   { "da": "AAAA-MM-GG", "a": "AAAA-MM-GG", "giorni": { "AAAA-MM-GG": { "from": "HH:MM", "to": "HH:MM" }, ... } }
# Regole:
#   - dal giorno di oggi in poi, il calendario comanda: giorni nuovi o con orario diverso vengono scritti (fonte "calendario");
#   - un giorno scritto in passato dalla sincronizzazione e ora sparito dal calendario viene tolto;
#   - un orario inserito a mano nella pagina, in un giorno senza "Lavoro" nel calendario, non viene mai toccato;
#   - prima di qualsiasi modifica salva un backup JSON degli orari in backup\.
# Uso:
#   powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\sincronizza-lavoro.ps1 -Eventi dati-privati\lavoro-calendario.json [-Prova]
param(
  [Parameter(Mandatory = $true)][string]$Eventi,
  [switch]$Prova
)
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = Split-Path $PSScriptRoot -Parent
$oggi = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, "W. Europe Standard Time").ToString("yyyy-MM-dd")
$reData = '^\d{4}-\d{2}-\d{2}$'; $reOra = '^([01]\d|2[0-3]):[0-5]\d$'

# --- calendario ---
if (-not (Test-Path $Eventi)) { Write-Host "ERRORE: file non trovato: $Eventi"; exit 1 }
$ev = [IO.File]::ReadAllText((Resolve-Path $Eventi), [Text.Encoding]::UTF8) | ConvertFrom-Json
if ($ev.da -notmatch $reData -or $ev.a -notmatch $reData -or $null -eq $ev.giorni) { Write-Host "ERRORE: il file deve avere da, a e giorni"; exit 1 }
$cal = @{}
foreach ($p in $ev.giorni.PSObject.Properties) {
  $f = $p.Value.from; $t = $p.Value.to
  if ($p.Name -notmatch $reData -or $f -notmatch $reOra -or $t -notmatch $reOra -or $f -eq $t) { Write-Host "ERRORE: giorno non valido nel file: $($p.Name) $f-$t"; exit 1 }
  if ($p.Name -ge $oggi) { $cal[$p.Name] = @{ from = $f; to = $t } }
}

# --- accesso con l'account di sincronizzazione ---
$credFile = Join-Path $root "dati-privati\sync-lavoro.cred"
if (-not (Test-Path $credFile)) { Write-Host "ERRORE: manca dati-privati\sync-lavoro.cred: lancia prima strumenti\imposta-sync-lavoro.ps1"; exit 1 }
$cred = Get-Content $credFile -Raw | ConvertFrom-Json
$cfg = [IO.File]::ReadAllText((Join-Path $root "firebase-config.js"))
$apiKey = [regex]::Match($cfg, 'apiKey:\s*"([^"]+)"').Groups[1].Value
$proj = [regex]::Match($cfg, 'projectId:\s*"([^"]+)"').Groups[1].Value
$sec = $cred.password | ConvertTo-SecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
try {
  $auth = Invoke-RestMethod -Method Post -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey" -ContentType "application/json" -Body (@{ email = $cred.email; password = $plain; returnSecureToken = $true } | ConvertTo-Json)
} catch { Write-Host "ERRORE: accesso con l'account di sincronizzazione non riuscito."; exit 1 } finally { $plain = $null }
$H = @{ Authorization = "Bearer $($auth.idToken)" }
$base = "https://firestore.googleapis.com/v1/projects/$proj/databases/(default)/documents/lavoro"

# --- orari attuali nel sito ---
$cur = @{}; $tok = $null
do {
  $u = "${base}?pageSize=300" + $(if ($tok) { "&pageToken=$tok" } else { "" })
  $r = Invoke-RestMethod -Headers $H -Uri $u
  foreach ($d in @($r.documents)) {
    if (-not $d) { continue }
    $id = $d.name.Split('/')[-1]
    $cur[$id] = @{ from = $d.fields.from.stringValue; to = $d.fields.to.stringValue; fonte = $d.fields.fonte.stringValue }
  }
  $tok = $r.nextPageToken
} while ($tok)

# --- cosa cambiare ---
$scrivi = @(); $togli = @()
foreach ($g in ($cal.Keys | Sort-Object)) {
  $c = $cur[$g]
  if (-not $c -or $c.from -ne $cal[$g].from -or $c.to -ne $cal[$g].to -or $c.fonte -ne "calendario") {
    $prima = if ($c) { "$($c.from)-$($c.to)" + $(if ($c.fonte -ne "calendario") { " (a mano)" } else { "" }) } else { "nessuno" }
    $scrivi += [pscustomobject]@{ giorno = $g; from = $cal[$g].from; to = $cal[$g].to; prima = $prima }
  }
}
foreach ($g in ($cur.Keys | Sort-Object)) {
  if ($cur[$g].fonte -eq "calendario" -and $g -ge $oggi -and $g -ge $ev.da -and $g -le $ev.a -and -not $cal.ContainsKey($g)) { $togli += $g }
}

if (-not $scrivi.Count -and -not $togli.Count) { Write-Host "Nessuna novità: gli orari del sito coincidono con il calendario."; exit 0 }
foreach ($s in $scrivi) { Write-Host ("SCRIVO  {0}  {1}-{2}  (prima: {3})" -f $s.giorno, $s.from, $s.to, $s.prima) }
foreach ($g in $togli) { Write-Host ("TOLGO   {0}  {1}-{2}  (non c'è più nel calendario)" -f $g, $cur[$g].from, $cur[$g].to) }
if ($Prova) { Write-Host "Prova: nessuna modifica fatta."; exit 0 }

# --- backup prima di modificare ---
$bk = Join-Path $root ("backup\lavoro-" + (Get-Date -Format "yyyy-MM-dd_HHmmss") + ".json")
New-Item -ItemType Directory -Force (Split-Path $bk) | Out-Null
[IO.File]::WriteAllText($bk, ($cur | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
Write-Host "Backup degli orari: $bk"

foreach ($s in $scrivi) {
  $body = @{ fields = @{ from = @{ stringValue = $s.from }; to = @{ stringValue = $s.to }; fonte = @{ stringValue = "calendario" } } } | ConvertTo-Json -Depth 5
  Invoke-RestMethod -Method Patch -Headers $H -Uri "$base/$($s.giorno)" -ContentType "application/json; charset=utf-8" -Body $body | Out-Null
}
foreach ($g in $togli) { Invoke-RestMethod -Method Delete -Headers $H -Uri "$base/$g" | Out-Null }
Write-Host ("Fatto: {0} scritti, {1} tolti." -f $scrivi.Count, $togli.Count)
