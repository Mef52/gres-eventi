# Configurare Firebase (una volta sola)

Firebase è il database condiviso: nomi delle maschere, personale GRES, turni, calendario progetti, sedi scelte a mano e orari di lavoro. Si usa il piano gratuito **Spark**: non serve la carta di credito.

## 1. Crea il progetto

1. Vai su <https://console.firebase.google.com> con il tuo account Google.
2. **Crea un progetto** → nome per esempio `gres-eventi`.
3. Quando chiede **Google Analytics**, disattivalo (non serve e raccoglie dati).

## 2. Crea il database

1. Menu a sinistra: **Build → Firestore Database → Crea database**.
2. Scegli **modalità produzione**.
3. Località: **`europe-west8` (Milano)**. Attenzione: non si può cambiare dopo.
4. Apri la scheda **Regole**, cancella tutto, incolla il contenuto del file `firestore.rules` e premi **Pubblica**.

## 3. Attiva l'accesso con link via email

1. **Build → Authentication → Inizia**.
2. Scheda **Metodo di accesso** → **Email/password** → attiva **Email/password** e anche **Link via email (accesso senza password)** → Salva.
3. Scheda **Impostazioni → Domini autorizzati**: `localhost` c'è già. Quando il sito sarà su GitHub Pages aggiungi `TUONOME.github.io`.

Le email di accesso arrivano da Firebase (mittente `noreply@…firebaseapp.com`): avvisa i colleghi di controllare lo spam la prima volta. Il piano gratuito ha un limite giornaliero di email di accesso. Basta però entrare una volta: poi l'accesso resta valido su quel dispositivo.

## 4. Registra l'app web e copia la configurazione

1. Icona ingranaggio → **Impostazioni progetto** → in basso **Le tue app** → icona **`</>`** (Web).
2. Nome `gres-web`, **senza** Firebase Hosting → Registra.
3. Copia i valori `apiKey`, `authDomain`, `projectId`, `appId` dentro `firebase-config.js` (oppure incollali a Claude).

Questi valori **non sono segreti**: identificano il progetto e sono visibili a chiunque apra il sito. I dati sono protetti dalle regole del punto 2, che fanno entrare solo le email ammesse.

Facoltativo, per una protezione in più: in <https://console.cloud.google.com> → **API e servizi → Credenziali** → la chiave "Browser key" → **Limitazioni delle applicazioni: referrer HTTP** → aggiungi `https://TUONOME.github.io/*` e `http://localhost:8765/*`.

## 5. Decidi chi può entrare

1. **Firestore Database → Dati → Avvia raccolta** → ID raccolta: `ammessi`.
2. Per ogni collega crei un documento:
   - **ID documento** = la sua email **tutta in minuscolo** (es. `mario.rossi@gmail.com`);
   - un campo qualsiasi, per esempio `nome` = `Mario`.
3. Metti per prima la tua email.

Per togliere l'accesso a qualcuno basta cancellare il suo documento: dal ricaricamento successivo non vede più nulla.

## 6. Importa i dati (una volta sola)

I dati attuali dell'artefatto sono già stati esportati in `dati-privati/seed-data.json` (file privato, **non** va nel repository). Dentro ci sono anche gli orari di lavoro (raccolta `lavoro`).

1. Apri `strumenti/admin.html` dal sito (in locale: `http://localhost:8765/strumenti/admin.html`).
2. Accedi con la tua email.
3. **Scarica backup JSON** (all'inizio sarà vuoto, va bene così).
4. Scegli `dati-privati/seed-data.json` → **Importa**.
5. Da quel momento i colleghi devono usare solo il nuovo sito: le modifiche fatte nel vecchio artefatto non arrivano più qui.
