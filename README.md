# Gemini-Chat-Exporter

**Esporta le conversazioni Gemini da Markdown a TXT pulito.**

![Screenshot](screenshot.png)

## 🎯 Perché questo tool?

Gemini esporta le conversazioni in un file Markdown. Per un flusso di lavoro di archiviazione, indicizzazione o semplice rilettura, però, il testo grezzo è pieno di marcatori (`**`, `#`, `---`) che ne rendono difficile la consultazione.

Questo tool nasce da un bisogno reale: **estrarre il testo pulito** da queste esportazioni, eliminando la formattazione superflua e mantenendo solo i turni di conversazione (utente e risposta), pronti per essere salvati, ricercati o riutilizzati.

Fa parte della **[Fabry Toolbox](https://github.com/fabrytoolbox/)**, una raccolta di utility PowerShell nate da esigenze concrete. Come il suo "fratello" [DeepSeek-Chat-Exporter](https://github.com/fabrytoolbox/DeepSeek-Chat-Exporter), si occupa di estrarre conversazioni da chatbot AI, ma è specificamente tarato sul formato di esportazione di Gemini.

## ✨ Caratteristiche

- **Estrazione pulita**: rimuove i marcatori Markdown (`**`, `*`, `#`, `---`) e converte i link in testo semplice.
- **Modalità selezionabile**: puoi scegliere se estrarre solo i prompt dell'utente (`user`) o l'intera conversazione, risposte incluse (`full`).
- **Interfaccia doppia**: usa la CLI con parametri per l'automazione, oppure lancia lo script senza argomenti per un'interfaccia guidata con finestra di dialogo.
- **Log delle operazioni**: ogni esecuzione viene registrata in `estrazione.log` con timestamp, numero di turni e durata.
- **Output in TXT**: il risultato è un file di testo semplice, perfetto per essere indicizzato, ricercato o archiviato. *(Il supporto HTML è in roadmap per la v1.1, in linea con DeepSeek-Chat-Exporter).*

## 🚀 Installazione

Nessuna dipendenza esterna. Basta avere **PowerShell 5.1** o superiore (incluso in Windows 10/11).

1.  Scarica il file `Gemini-Chat-Exporter.ps1`.
2.  (Opzionale) Metti lo script in una cartella del tuo `PATH` per richiamarlo da qualsiasi posizione.
3.  Se PowerShell blocca l'esecuzione, sbloccalo con:
    ```powershell
    Unblock-File .\Gemini-Chat-Exporter.ps1

Oppure esegui con -ExecutionPolicy Bypass.

🕹️ Uso
Modalità interattiva (la più semplice)
Lancia lo script senza argomenti. Si aprirà una finestra di dialogo per scegliere il file .md e ti verrà chiesto se includere le risposte.

.\Gemini-Chat-Exporter.ps1

Modalità CLI (per automazione)
Specifica il file e la modalità direttamente da riga di comando.

# Estrarre solo i prompt dell'utente
.\Gemini-Chat-Exporter.ps1 -InputFile "chat.md" -Mode user

# Estrarre l'intera conversazione (prompt + risposte)
.\Gemini-Chat-Exporter.ps1 -InputFile "chat.md" -Mode full

L'output verrà salvato nella stessa cartella del file di input, con il suffisso _estratto.txt

🧠 Come funziona
Il cuore dello script è una regex che riconosce i turni di conversazione nel formato di esportazione di Gemini, delimitati da User prompt: e Response:.

# Regex semplificata (la versione completa gestisce anche i separatori ---)
```powershell
$turnPattern = '(?msi)^\s*\*?\s*(User\s+prompt|Response)\s*:\s*(.*?)(?=^\s*(?:\*?\s*User\s+prompt\s*:|Response\s*:|\Z)'
```


Una volta estratti i blocchi, una serie di funzioni di pulizia rimuove i marcatori Markdown e normalizza gli spazi, producendo il testo finale.

📋 Roadmap
v1.0 (attuale): Estrazione da Markdown a TXT, modalità user/full, CLI e GUI di selezione file.

v1.1: Aggiunta del renderer HTML, per allinearsi a DeepSeek-Chat-Exporter.

v1.2 (opzionale): GUI "Matrix" per coerenza con il resto della Fabry Toolbox.

🔗 Tool correlati
DeepSeek-Chat-Exporter — Stessa logica, per le conversazioni DeepSeek.

Fabry Toolbox — La raccolta completa delle utility.

📬 Contatti
Per segnalazioni o idee, apri una Issue in questo repository.
