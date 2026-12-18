# Crea (una volta sola) l'account Firebase "sync-orari", usato per copiare gli orari di lavoro
# dal Google Calendar al sito, e salva le sue credenziali su questo PC.
# - La password è generata a caso dallo script e non viene mai mostrata.
# - È cifrata con Windows (DPAPI): solo il tuo utente Windows, su questo PC, può leggerla.
# - Il file finisce in dati-privati\, che non va mai nel repository.
# - L'account può fare solo ciò che permettono le regole (solo la raccolta "lavoro").
# Uso (dalla cartella del sito):
#   powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\imposta-sync-lavoro.ps1
# Per rifarlo da capo: cancella l'utente in Firebase > Authentication e il file dati-privati\sync-lavoro.cred.
param([string]$Email = "sync-orari@gres-eventi.web.app")
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root "dati-privati\sync-lavoro.cred"
if (Test-Path $out) { Write-Host "Esiste già dati-privati\sync-lavoro.cred: niente da fare."; exit 0 }
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null

$cfg = [IO.File]::ReadAllText((Join-Path $root "firebase-config.js"))
$apiKey = [regex]::Match($cfg, 'apiKey:\s*"([^"]+)"').Groups[1].Value

# password casuale di 40 caratteri, mai stampata
$chars = [char[]]'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!#%+-_'
$bytes = New-Object byte[] 40
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$plain = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })

try {
  $body = @{ email = $Email; password = $plain; returnSecureToken = $true } | ConvertTo-Json
  $r = Invoke-RestMethod -Method Post -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey" -ContentType "application/json" -Body $body
} catch {
  $msg = $_.ErrorDetails.Message
  Write-Host "Creazione dell'account NON riuscita. $msg"
  exit 1
}
$sec = ConvertTo-SecureString $plain -AsPlainText -Force
$plain = $null
@{ email = $Email; uid = $r.localId; password = ($sec | ConvertFrom-SecureString) } | ConvertTo-Json | Set-Content -Path $out -Encoding UTF8
Write-Host "Account creato: $Email"
Write-Host "Credenziali salvate cifrate in dati-privati\sync-lavoro.cred"
Write-Host "UID: $($r.localId)"
