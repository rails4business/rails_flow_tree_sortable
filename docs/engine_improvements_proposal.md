# Proposta di Integrazione Diretta in FlowPulse v5 (Senza Engine)
## Focus: Semplificazioni con Rails 8 `rails g authentication` e UX Stile SPA

Questo documento descrive come integrare direttamente il template dell'albero dei nodi (`rails_flow_tree_sortable`) all'interno dell'applicazione principale `flowpulse_v_5` come parte nativa del monolite, beneficiando dell'autenticazione integrata di Rails 8 e di una **UX fluida simile ad una Single Page App (SPA)** grazie a Hotwire (Turbo e Stimulus).

---

## 1. Semplificazione Database & Fusione Schema (Schema Merging)

Senza l'isolamento dell'engine, possiamo unificare le tabelle ed evitare duplicati:

* **Integrazione della Tabella `domains`:**
  * *Come funziona:* `flowpulse_v_5` ha già una tabella `domains`. Invece di creare una tabella separata o rinominarla, creiamo una migrazione semplice in `flowpulse_v_5` per estendere la tabella esistente:
    ```ruby
    class AddFlowTreeColumnsToDomains < ActiveRecord::Migration[8.1]
      def change
        add_reference :domains, :creator_world, foreign_key: true
        add_reference :domains, :node, foreign_key: { to_table: :nodes }
      end
    end
    ```
  * *Semplificazione:* Manteniamo un'unica tabella `domains` per l'intera applicazione, unificando la gestione del routing pubblico e dei domini personalizzati dei Creator.
* **Nessun Prefisso per le Tabelle:**
  * Le tabelle `nodes`, `creator_worlds`, `node_contents` e `node_hierarchies` vengono create direttamente nel database principale senza prefissi (es. `flow_tree_`), mantenendo lo schema pulito e coerente.

---

## 2. Autenticazione Nativa Rails 8 con `Current.user` (Zero Config)

Dato che `flowpulse_v_5` utilizza il generatore di autenticazione integrato di Rails 8 (`rails g authentication`), l'integrazione del contesto utente è immediata e a costo zero:

* **Integrazione di `Current`:**
  * `Current` in `flowpulse_v_5` (`app/models/current.rb`) definisce già l'attributo `session` e delega `user` a `session`.
  * Il codice del template fa già riferimento a `Current.user` come fallback principale.
  * *Semplificazione:* La sessione utente è condivisa automaticamente. Qualsiasi chiamata a `Current.user` restituirà l'utente loggato in `flowpulse_v_5` senza dover scrivere codice di raccordo.
* **Filtri di Accesso (Filtri Nativi):**
  * L'app host richiede l'autenticazione di default tramite il filtro `before_action :require_authentication` incluso nel concern `Authentication`.
  * Per le pagine dell'editor e di amministrazione dei Creator, l'accesso è protetto di default.
  * Per le rotte pubbliche dei nodi, basta usare il metodo nativo di Rails 8:
    ```ruby
    class NodesController < ApplicationController
      allow_unauthenticated_access only: [:show]
      ...
    end
    ```

---

## 3. Semplificazione UX e Layout Stile SPA (Hotwire / Turbo)

Attualmente, per creare, modificare e vedere un nodo, l'utente naviga tra più pagine separate (Tree View -> Edit Page -> New Page). Possiamo rimuovere questa frammentazione ed eliminare le ricariche di pagina intera unificando tutto in un **Workspace a due colonne** (simile a Notion o ad un moderno CMS):

### A. Spazio di Lavoro Unificato a Due Colonne (Split-Pane Workspace)
* **Come funziona:** Invece di pagine diverse, la vista principale `tree` diventa l'unico centro di controllo:
  * **Colonna di sinistra:** L'albero interattivo dei nodi (sempre visibile per muoversi velocemente).
  * **Colonna di destra:** Il pannello di lavoro avvolto in un `<turbo-frame id="node_workspace">`.
* **Interazione SPA:**
  * Quando l'utente clicca su un nodo a sinistra, la colonna di destra carica all'istante l'anteprima del nodo o il modulo di modifica senza ricaricare la barra laterale, la topbar o l'albero.

### B. Creazione e Modifica Inline tramite Cassetto (Slide-Over / Drawer)
* Invece di mostrare un modulo di modifica enorme, dividiamo il form:
  * **Editor di Testo Principale (Scrittura):** Occupa tutto lo spazio della colonna di destra per concentrarsi sulla scrittura del titolo e del testo Markdown.
  * **Pannello Impostazioni (Slug, Visibilità, Tipo, Nodo Ponte):** Spostato in un pannello collassabile laterale (Drawer/Cassetto) che si apre solo quando necessario.
  * *Vantaggio UX:* Scrittura focalizzata e pulizia visiva.

### C. Salvataggio Istantaneo con Turbo Streams
* Al clic su "Salva", il form viene inviato in background:
  * Se la validazione fallisce, gli errori vengono iniettati direttamente nel form tramite Turbo Frame.
  * Se il salvataggio va a buon fine, una risposta `Turbo Stream` aggiorna solo la riga del nodo modificato nell'albero a sinistra e mostra un banner di notifica di successo in alto (Toast notification), mantenendo lo stato dell'albero intatto (es. i rami aperti non si richiudono).

### D. Anteprima Live (Split View o Toggle Edit/Preview)
* Integrazione di un toggle rapido (Scrivi / Anteprima) all'interno del pannello di destra. L'anteprima renderizza il Markdown all'istante tramite Javascript, riducendo le richieste al server per vedere il risultato finale.

---

## 4. Semplificazione Asset & Stimulus

* **Copia Diretta dei Controller:**
  * Copiamo i controller Stimulus (`autocomplete_controller.js`, `sortable_controller.js`, `tree_controller.js`) direttamente in `app/javascript/controllers/` di `flowpulse_v_5`.
  * *Semplificazione:* Vengono rilevati e registrati automaticamente da Stimulus/Importmap/Vite senza richiedere modifiche ai nomi, importazioni relative, o configurazioni di engine-assets.

---

## 5. Prestazioni, Caching & Scalabilità

* **Caching ad Albero (Russian Doll Caching):** Implementare il caching nelle viste per evitare di ricalcolare l'albero HTML ad ogni caricamento di pagina.
* **Denormalizzazione Target dei Nodi Ponte:** Memorizzare il target finale risolto direttamente nel database per evitare query ricorsive quando gli utenti visitano un link-ponte.
* **Autocompletamento con Ricerca Server-side:** Modificare la ricerca dei nodi ponte per effettuare una chiamata fetch paginata (ad es. `/nodes/autocomplete.json?q=`), evitando di caricare centinaia di nodi nel DOM all'avvio del modulo.
