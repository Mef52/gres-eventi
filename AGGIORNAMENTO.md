# Aggiornamento automatico del programma (`events.json`)

Queste sono le istruzioni per chi aggiorna il programma: l'attività pianificata di Claude, oppure una persona che lo fa a mano. Si lavora **solo** sul file `events.json` e non si tocca nient'altro.

- **Quando:** ogni giorno dal mercoledì alla domenica alle **09:00 ora di Roma** (Europe/Rome).
- **Fonte:** <https://gresart671.org/calendario/> e le pagine dei singoli eventi. La biglietteria <https://ticket.gresart671.org/> serve solo per i link di prenotazione.
- **Risultato:** un commit di `events.json` in questo repository, oppure nessun commit se non ci sono novità, più un breve riepilogo.

## Cosa NON fare mai

- Non modificare file diversi da `events.json`: niente `index.html`, `sw.js`, regole o script.
- Non toccare il database Firebase. Le sedi scelte a mano nella pagina per gli eventi "da confermare" (`sedi/eventi`) stanno lì e l'aggiornamento non le deve sovrascrivere.
- Non aggiungere al repository file con nomi di colleghi, turni o orari di lavoro (`dati-privati/`, `backup/`).
- Non cambiare l'`id` di un evento che esiste già: la sede scelta a mano è collegata all'`id`.
- Non inventare informazioni. Se una cosa non è scritta nella fonte, non va messa (vedi `venue: "?"` e le frasi "La pagina non dice…").

## Procedura

1. `git pull` per partire dall'ultima versione.
2. Leggi il calendario e apri **ogni** pagina evento da oggi in poi, compresi gli eventi ricorrenti e le mostre in corso.
3. Confronta con `events.json`:
   - **nuovo evento** → aggiungilo;
   - **evento cambiato** (orario, data, prezzo, prenotazione, sede, annullato) → aggiorna i campi;
   - **evento passato** (`g` prima di oggi) → toglilo, insieme al suo giorno in `groups` se resta vuoto;
   - **evento ricorrente finito** (la data in `wsub`, es. "fino al 16 dicembre 2026", è passata) → toglilo;
   - **evento annullato** dal sito → toglilo e segnalalo nel riepilogo.
4. Se **non c'è nessuna differenza di contenuto** rispetto al file attuale, fermati: **non** cambiare `aggiornato` e **non** fare commit.
5. Se ci sono differenze, metti `aggiornato` = data di oggi (AAAA-MM-GG, ora di Roma).
6. Lancia la verifica e controlla che finisca con "events.json valido":
   ```
   powershell -NoProfile -ExecutionPolicy Bypass -File strumenti\verifica-eventi.ps1
   ```
   Se trova **ERRORI**, correggili. Se non riesci a correggerli, non fare il commit e scrivi il problema nel riepilogo. Gli **AVVISI** non bloccano, ma leggili.
7. Commit e push:
   ```
   git add events.json
   git commit -m "Programma aggiornato al AAAA-MM-GG: +N nuovi, M modificati, K tolti"
   git push
   ```
   Il controllo `.githooks/pre-commit` ripete la verifica e blocca il commit se il file non è valido.

### Quando fermarsi senza commit

- Il sito non risponde, risponde con errori o mostra una pagina diversa dal solito (manutenzione, login, pagina vuota).
- La verifica segnala che sparisce più della metà degli eventi futuri: di solito vuol dire che il sito è stato letto male.
- Una pagina evento è in contraddizione con il calendario (data od orario diversi) e non si capisce quale sia giusta. In questo caso lascia l'evento com'è e segnalalo.

## Forma di `events.json`

```json
{
  "aggiornato": "2026-12-10",
  "fonte": "https://gresart671.org/calendario/",
  "groups": [ { "g": "rec", "title": "Sempre in corso", "note": "Mostra, visite e corsi ricorrenti" },
              { "g": "2026-12-19", "title": "Sabato 19 dicembre" } ],
  "events": [ { "id": "…", "g": "…", "times": ["…"], "venue": "…", "kind": "…", "slot": ["…","…"],
                "bk": { "t": "…", "need": true }, "title": "…", "sub": "…", "desc": ["…"],
                "book": { "text": "…" } } ]
}
```

### `groups` (i giorni)
- Un elemento per ogni giorno che ha eventi del sito, più `"rec"` ("Sempre in corso") per mostre, visite e corsi ricorrenti.
- `title`: giorno della settimana e data in italiano con la maiuscola, es. `"Sabato 19 dicembre"`. Aggiungi l'anno solo se è diverso da quello in corso, es. `"Venerdì 15 gennaio 2027"`.
- `note` (facoltativa): poche parole sul giorno, es. `"Open All · primo giorno"`. Non scrivere "Oggi": la pagina lo calcola da sola.
- Non servono giorni senza eventi: i giorni con soli turni o eventi del Calendario progetti la pagina li aggiunge da sola.

### `events` (le schede)

| campo | cosa contiene |
|---|---|
| `id` | minuscole, numeri e trattini, preso dal titolo: `riotta-eroi`, `open-academy-museo`. Se lo stesso spettacolo è in più giorni, aggiungi il giorno: `pinocchio-26`, `pinocchio-27`. **Mai cambiarlo** per eventi già presenti. |
| `g` | data `AAAA-MM-GG`, oppure `"rec"` per gli eventi sempre in corso. |
| `times` | orari come si leggono sulla scheda: `["18:30"]`, `["10:00–21:00"]` (con il trattino lungo –), più repliche `["11:30","14:30","16:00"]`, ricorrenti `["Mer 18:30"]`, `["Sab 16 · 18","Dom 11 · 16"]`. |
| `wsub` | facoltativo, una riga piccola sotto l'orario: `"fino al 10 gennaio 2027"`, `"tre repliche"`, `"giornata intera"`. |
| `venue` | `"671"` se la fonte dice gres art 671 o lo spazio espositivo; `"plus"` se dice gres+; **`"?"` se la sala non è indicata**. Non dedurla dal tipo di evento. |
| `kind` | tipo in italiano, breve: `Mostra`, `Visita guidata`, `Laboratorio`, `Incontro`, `Presentazione di libro`, `Concerto`, `DJ set`, `Teatro per bambini`, `Lezione aperta`, `Convegno`… Per le rassegne: `"Concerto · Le Cannibale"`. |
| `slot` | `["inizio","fine"]` in formato `HH:MM`, serve a capire quali maschere sono in turno. Se la fine non è indicata stimala: incontri, presentazioni e lezioni 2 ore; teatro per bambini 1 ora (o la durata indicata); concerti 1 ora per artista. Mezzanotte si scrive `"00:00"`. |
| `bk` | etichetta di prenotazione: `t` breve e `need` = `true` se serve prenotare o pagare, `false` se è libero. Esempi: `"Gratuito"` (false), `"Gratuito · prenotazione obbligatoria"`, `"Biglietto online"`, `"Biglietto online · 15 € (member 10 €)"`, `"A pagamento · prevendita via mail"`, `"Prenotazione · member dall’1/1, tutti dall’8/1"`. |
| `title` | titolo dell'evento come sul sito. |
| `sub` | una riga: chi lo fa e in che rassegna, separati da ` · `. Es. `"Con Michele Bertolini · Politecnico delle Arti di Bergamo"`. |
| `desc` | 1–3 paragrafi in **italiano semplice**: che cos'è, chi lo fa, a chi è adatto. Scrivi con parole tue e non copiare il testo del sito. Spiega i termini tecnici, niente toni pubblicitari. Se serve, dì che "non servono conoscenze di…". |
| `book` | come si prenota, vedi sotto. |

### `book` (come prenotare), come nelle schede attuali
- `text`: prezzo, riduzioni, da quando si prenota, dove. Telefoni e WhatsApp vanno **dentro il testo**, es. `"Per domande: telefono o WhatsApp +39 352 2832734 negli orari di apertura."`
- Se si prenota **via mail**: `text` finisce con `"…scrivi a"` o `"Per partecipare scrivi una mail a:"`, l'indirizzo va in `email` (la pagina mostra il pulsante "Copia indirizzo") e quello che viene dopo va in `after`, es. `"Posti disponibili fino a esaurimento."`
- Se si prenota **online**: `links` = `[{"l":"Prenota","u":"https://ticket.gresart671.org/acquisto/evento.aspx?ID=…"}]`. Il testo del pulsante è corto: "Prenota", "Acquista il biglietto", "Prenota una replica", "Pagina di prenotazione".
- Se non c'è prenotazione: `"Ingresso gratuito. Sulla pagina ufficiale non è indicata una prenotazione."`
- Se la sala non è indicata (`venue: "?"`), chiudi `text` (o `after`, se c'è l'email) con `"La pagina non dice in quale sala si svolge."`
- Se manca il prezzo: `"La pagina non indica un prezzo."`

## Riepilogo da scrivere alla fine

Breve, in italiano, con:
1. **Esito:** commit fatto (con il messaggio), oppure "nessuna novità, nessun commit", oppure "fermato" con il motivo.
2. **Nuovi eventi:** data, titolo.
3. **Modificati:** data, titolo e cosa è cambiato (orario, prezzo, prenotazione, sede…).
4. **Tolti:** passati, finiti o annullati. Gli annullati vanno segnalati a parte.
5. **Da controllare a mano:**
   - eventi con `venue: "?"`, da scegliere con doppio clic nella pagina;
   - eventi a cui il sito ha appena dato la sede, e che prima erano "?": la scelta fatta a mano non vale più;
   - orari di fine stimati;
   - prenotazioni che aprono nei prossimi 7 giorni;
   - contraddizioni trovate nel sito;
   - avvisi della verifica.

## Testo per l'attività pianificata

Prompt da usare nell'attività pianificata di Claude (ogni giorno alle 09:00, Europe/Rome, mercoledì–domenica, cartella di lavoro = questo repository):

> Aggiorna il programma eventi seguendo esattamente le istruzioni del file AGGIORNAMENTO.md in questa cartella: leggi https://gresart671.org/calendario/ e le pagine evento, aggiorna solo events.json, lancia la verifica, fai commit e push solo se ci sono novità e la verifica è valida, poi scrivi il riepilogo come indicato.
