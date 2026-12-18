# Eventi gres art 671 e gres+

Sito e app per Android con il programma degli eventi di **gres art 671** e **gres+** (Bergamo). Per i colleghi ci sono anche le maschere, il personale GRES, i turni, il Calendario progetti e gli orari di lavoro.

- **Indirizzo:** `https://mef52.github.io/gres-eventi/` (GitHub Pages, HTTPS)
- **Programma eventi:** `events.json`, aggiornato in automatico dal mercoledì alla domenica alle 9:00 (ora di Roma)
- **Dati dei colleghi:** nel database Firebase (Firestore, server a Milano), visibili solo a chi ha fatto l'accesso con un'email ammessa
- **Fuso orario:** sempre Europe/Rome. Tema chiaro dalle 8:00 alle 17:00, scuro dalle 17:00 alle 8:00.

## Installare l'app sul telefono (Android / Samsung)

1. Apri l'indirizzo del sito in **Chrome**.
2. Menu **⋮ → Installa app**, oppure tocca il riquadro "Installa" se compare in basso.
3. L'app si apre a schermo intero, con l'icona G nella schermata Home.
4. Al primo avvio scrivi la tua email, apri il link che ti arriva (controlla lo spam) **dallo stesso telefono**, e da lì in poi resti collegato.

## Aggiungere un collega

1. Apri la [console Firebase](https://console.firebase.google.com) → il progetto → **Firestore Database → Dati**.
2. Raccolta **`ammessi`** → **Aggiungi documento**.
3. **ID documento** = la sua email **tutta in minuscolo**. Aggiungi un campo qualsiasi, per esempio `nome` = `Mario`.
4. Mandagli l'indirizzo del sito: entra con quella email.

Il nome che compare nei turni è un'altra cosa: si aggiunge dalla pagina, scheda **Gestione**, negli elenchi **Maschere** o **Personale GRES**.

## Togliere l'accesso a un collega

Non c'è un codice condiviso: ognuno entra con la propria email. Per togliere l'accesso a qualcuno cancella il suo documento dalla raccolta `ammessi`. Dal ricaricamento successivo della pagina non vede più nomi né turni. Gli altri colleghi non devono fare niente.

Se un telefono viene perso o passa a un'altra persona: cancella l'email da `ammessi` e poi rimettila. Oppure in **Authentication → Utenti** disattiva l'utente.

## Lanciare a mano l'aggiornamento del programma

- **Dall'app Claude:** apri le attività pianificate, trova "Aggiorna programma GRES" e premi **Esegui ora**.
- **Da una sessione Claude Code** aperta in questa cartella, scrivi:
  > Aggiorna il programma eventi seguendo esattamente le istruzioni di AGGIORNAMENTO.md.
- **A mano:** modifica `events.json` seguendo [AGGIORNAMENTO.md](AGGIORNAMENTO.md), poi:
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\verifica-eventi.ps1
  git add events.json
  git commit -m "Programma aggiornato al AAAA-MM-GG"
  git push
  ```
  Dopo il push il sito si aggiorna in 1–2 minuti. I telefoni prendono il programma nuovo alla prossima apertura dell'app.

L'attività pianificata gira **su questo PC**: alle 9:00 il computer deve essere acceso e l'app Claude aperta.

## Orari di lavoro dal Google Calendar

Gli eventi **"Lavoro"** del calendario **Importanti** finiscono da soli negli orari di lavoro del sito (fascia scura nel tabellone, asterisco verde).

- **Quando:** ogni giorno alle 8:00 e alle 14:00, con l'attività pianificata **"Sincronizza orari di lavoro GRES"** dell'app Claude (PC acceso, app aperta). Per farla subito: **Esegui ora**.
- **Come:** Claude legge il calendario e scrive `dati-privati/lavoro-calendario.json`; lo script `strumenti/sincronizza-lavoro.ps1` fa un backup in `backup/`, scrive i giorni nuovi o cambiati e toglie quelli spariti dal calendario.
- **Orari scritti a mano** nella pagina in un giorno senza "Lavoro" nel calendario non vengono mai toccati. In un giorno con "Lavoro" vince il calendario.
- **Sicurezza:** usa l'account Firebase `sync-orari@gres-eventi.web.app`, che può leggere e scrivere **solo** gli orari di lavoro (regola in `firestore.rules`). La sua password è casuale, nessuno la conosce ed è salvata cifrata (Windows DPAPI) in `dati-privati/sync-lavoro.cred`, solo su questo PC.
- **Per disattivarla:** sospendi l'attività pianificata. Per toglierla del tutto: cancella l'utente `sync-orari` in Firebase → Authentication e il file `dati-privati/sync-lavoro.cred`.
- **Su un altro PC:** `powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\imposta-sync-lavoro.ps1` crea un nuovo account; poi va aggiornato il suo UID in `firestore.rules` e ripubblicata la regola.

## Dove si vedono i dati

| cosa | dove |
|---|---|
| programma eventi | `events.json` in questo repository (la cronologia dei commit mostra ogni aggiornamento) |
| maschere, personale GRES | Firestore → raccolta `roster` (documenti `all` e `staff`) |
| turni per giorno | Firestore → `giorni/AAAA-MM-GG` |
| Calendario progetti | Firestore → `extra` |
| sede scelta a mano per eventi "da confermare" | Firestore → `sedi/eventi` (l'aggiornamento automatico non la tocca mai) |
| orari di lavoro (fascia scura nel tabellone e asterisco verde) | Firestore → `lavoro/AAAA-MM-GG`, modificabili dalla pagina, scheda **Gestione**, sezione **Orari di lavoro** |
| chi può entrare | Firestore → `ammessi` |
| chi è entrato | Firebase → Authentication → Utenti |

### Backup

Apri **`/strumenti/admin.html`** sul sito, accedi e premi **Scarica backup JSON**. Fallo prima di ogni modifica fatta a mano ai dati e ogni tanto per sicurezza. Dalla stessa pagina si può reimportare un backup: il pulsante si attiva solo dopo aver scaricato un backup nuovo.

I backup e `dati-privati/seed-data.json` contengono nomi di colleghi: **non vanno mai nel repository**, che è pubblico. Il file `.gitignore` li esclude già.

## File del progetto

| file | a cosa serve |
|---|---|
| `index.html` | la pagina (grafica gestionale con Tabler: menu laterale su computer, barra in basso su telefono; schede Programma, Progetti, Gestione e pannello Contatti) |
| `classica/index.html` | la versione precedente della pagina, tenuta come riserva per qualche settimana |
| `anteprima/index.html` | l'anteprima "tabellone" non scelta (si può togliere) |
| `events.json` | programma eventi del sito |
| `firebase-config.js` | indirizzo del progetto Firebase (non segreto) |
| `firestore.rules` | regole di sicurezza del database (da incollare nella console) |
| `manifest.webmanifest`, `sw.js`, `icone/` | app installabile e funzionamento senza rete |
| `strumenti/admin.html` | backup e importazione dei dati |
| `strumenti/verifica-eventi.ps1` | controllo di `events.json` prima del commit |
| `strumenti/sincronizza-lavoro.ps1`, `strumenti/imposta-sync-lavoro.ps1` | orari di lavoro dal Google Calendar al sito |
| `strumenti/disegna-icone.ps1` | ridisegna le icone |
| `.githooks/pre-commit` | blocca i commit con `events.json` non valido |
| `AGGIORNAMENTO.md` | istruzioni per l'aggiornamento del programma |
| `CONFIGURAZIONE-FIREBASE.md` | come è stato creato il progetto Firebase |

## Note per chi modifica il codice

- Dopo ogni modifica a `sw.js`, o se i telefoni non vedono una modifica alla pagina, aumenta `VERSIONE` in `sw.js`.
- Dopo aver clonato il repository, attiva il controllo pre-commit con `git config core.hooksPath .githooks`.
- Il piano gratuito di Firebase manda poche email di accesso al giorno: basta entrare una volta per dispositivo.
