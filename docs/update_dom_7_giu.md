# Update dom 7 giu 2026 - Punto situazione FlowTree engine

## Perche questo documento

Siamo arrivati a un buon punto per fermarci e decidere il perimetro.

Prima di aggiungere altre feature conviene chiarire:

- quali funzionalita deve coprire davvero l'engine;
- quali view sono essenziali;
- quali view sono solo diagnostica o demo standalone;
- quali parti possono essere unite o semplificate;
- cosa deve restare nell'app host invece che nell'engine.

L'obiettivo non e togliere subito, ma evitare che l'engine diventi troppo grande prima di aver deciso il suo ruolo.

---

## Stato attuale in breve

### Funzionalita gia coperte

- `CreatorWorld`
  - elenco pubblico creator;
  - pagina portfolio pubblica;
  - profilo di gestione riservato a owner/superadmin;
  - owner polimorfico semplice.
- `Node`
  - albero con parent opzionale;
  - node root quando `parent_id` e nil;
  - status `draft/published/archived`;
  - visibility `public/private/member`;
  - pagina pubblica filtrata su `published/public`;
  - editor tree dedicato.
- `Domain`
  - associato a `CreatorWorld`;
  - opzionalmente associato a `Node`;
  - opzionalmente configurato con `target_controller/target_action`;
  - link pubblico calcolato verso node, target o fallback.
- Layout
  - `application`: pubblico;
  - `flowtree_dashboard`: gestione/admin;
  - `flowtree_editor`: editor albero/nodi.
- Dashboard superadmin
  - diagnostica dominio/nodo corrente;
  - stats;
  - tabella pagine per ruolo;
  - elenco CreatorWorld.

### Cose gia sistemate bene

- Separazione pubblico/gestione:
  - `creator_worlds#index` e `creator_worlds#show` sono pubblici;
  - `creator_worlds#profile` e gestione owner/superadmin.
- `nodes#show` e pubblico ma non bypassa status/visibility.
- `creator_worlds/:id/nodes` e vista creator, non vista pubblica.
- Dominio senza node puo puntare al CreatorWorld.
- Dominio con node puo puntare al node pubblico o al node configurato in gestione.
- Editor tree ora non usa piu l'aside dashboard: ha il suo layout dedicato.

---

## Domanda principale

Prima di semplificare troppo bisogna decidere cosa deve essere FlowTree:

### Engine contenuti/albero

FlowTree gestisce solo:

- CreatorWorld;
- Node tree;
- NodeContent;
- Domain routing;
- visibilita base;
- layout/editor minimi.

Decisione confermata:

FlowTree resta un core engine per contenuti, albero e domini. Non gestisce per ora membership, enrollment, pagamenti, dashboard finali o business logic dell'app.

Dentro l'engine restano pero tre ruoli funzionali minimi, utili per proteggere e organizzare le viste:

- `superadmin`: gestione completa engine, domini, audit, creazione CreatorWorld;
- `creator_world`: gestione del proprio CreatorWorld, profilo e nodi;
- `utente`: accesso alle sole pagine pubbliche.

Questi ruoli non devono diventare un sistema ruoli completo. L'app host deve poter mappare i propri ruoli reali su queste tre capacita minime.


---

## Funzionalita core da tenere nell'engine

### 1. CreatorWorld

Da tenere:

- modello `CreatorWorld`;
- pagina pubblica portfolio;
- pagina gestione/profilo;
- relazione con domini;
- relazione con nodi;
- owner semplice.

Decisione confermata:

- la creazione di un `CreatorWorld` resta solo `superadmin`;
- il ruolo `creator_world` gestisce un mondo gia creato/assegnato;
- `creator_world` non e, per ora, un ruolo self-service per aprire nuovi mondi.
- `CreatorWorld::STATUSES` resta `draft/published/archived` per ora;
- il `superadmin` governa il contenitore `CreatorWorld`, non i contenuti operativi del mondo;
- il `superadmin` puo rendere non pubblico/spegnere un CreatorWorld cambiandone stato o attivazione;
- il `creator_world` resta responsabile dei nodi e dei contenuti del proprio mondo.
- un `CreatorWorld` e pubblico solo quando `status = published` e `active = true`;
- `status` descrive lo stato del mondo, `active` resta l'interruttore rapido stabile del superadmin.
- se un `CreatorWorld` non e pubblico (`draft`, `archived` o `active = false`), le pagine pubbliche non devono mostrare portfolio o nodi di quel mondo agli utenti normali;
- i domini collegati a un CreatorWorld non pubblico non devono bypassare questo blocco;
- `creator_worlds#profile` resta accessibile al `creator_world` per gestione, salvo futura regola di blocco piu forte.
- `creator_worlds#index` e l'elenco pubblico dei creator di mondi e deve mostrare solo CreatorWorld pubblici (`status = published` e `active = true`);
- superadmin e creator vedono draft/archived/non active nelle viste di gestione, non nella directory pubblica.
- `creator_worlds#show` resta un portfolio pubblico snello: nome, descrizione, domini collegati e conteggi;
- nel Portfolio Creator pubblico mostrare solo domini `active`;
- nel Portfolio Creator pubblico il conteggio domini deve contare solo domini `active`;
- nel Portfolio Creator pubblico il conteggio nodi deve contare solo nodi `published/public`;
- domini non attivi restano visibili solo in gestione/audit;
- `creator_worlds#show` non deve mostrare la lista dei root node pubblici come contenuti disponibili.
- `creator_worlds#profile` resta la console di gestione del mondo: stato, domini collegati, root node e ingresso all'albero/editor.
- in `creator_worlds#profile` e nell'editor il `creator_world` vede tutti i nodi del proprio mondo, inclusi `draft`, `private` e `member`;
- i conteggi di gestione possono includere tutti i nodi, distinguendo eventualmente i pubblici.
- nella UI pubblica usare il termine "Creator"; `CreatorWorld` resta nome tecnico interno del modello/codice.
- nei menu/aside del ruolo `creator_world`, la voce verso `creator_worlds#profile` deve chiamarsi "Gestione Creator".
- nella UI pubblica, `creator_worlds#show` deve essere chiamata "Portfolio Creator".
- `creator_worlds#edit` e configurazione del contenitore CreatorWorld e resta solo `superadmin`.
- per ora anche nome/descrizione/testi del Portfolio Creator restano configurazione del contenitore, quindi solo `superadmin`;
- il `creator_world` lavora sui nodi e sui contenuti, non sul profilo contenitore.
- nella dashboard superadmin, i link dell'elenco CreatorWorld devono puntare a `creator_worlds#edit`, non a `creator_worlds#profile`;
- `creator_worlds#profile` resta la destinazione del ruolo `creator_world`.

Da chiarire:

- `owner` resta polimorfico oppure diventa solo riferimento astratto configurabile dall'host?
- l'engine deve sapere cos'e un creator oppure riceve solo un owner esterno?
- il portfolio pubblico deve essere personalizzabile dall'host?

### 2. Node tree

Da tenere:

- albero gerarchico;
- root node con `parent_id nil`;
- ordinamento;
- spostamento nodi;
- editor dedicato;
- pagina pubblica node;
- status e visibility base.

Da chiarire:

- quanti `view_type` servono davvero adesso? (solo show per ora metteremo un estensione dopo per altre cose che dici?)
- `content_type`, `node_type`, `view_type` sono tutti necessari o possono essere accorpati?
- la vista pubblica dei node deve essere una sola con partial per tipo?

Decisione confermata sui campi tipo:

- `content_type` resta: descrive che cosa contiene/fa il nodo, per esempio `page`, `book`, `questionnaire`, `lesson`, `exercise`, `video`, `download`;
- `node_type` resta: descrive il ruolo del nodo nell'albero, per esempio `root`, `section`, `chapter`, `lesson`, `step`;
- `view_type` resta: descrive come renderizzare il nodo, per ora quasi sempre `default`;
- per ora questi campi non devono introdurre logiche forti o ramificazioni complesse;
- se in futuro diventano duplicati, si potranno accorpare con una migrazione mirata.

Esempi:

```txt
node_type: section
content_type: questionnaire
view_type: default
```

```txt
node_type: lesson
content_type: video
view_type: default
```

Decisione confermata:

- `visibility: member` resta come riferimento futuro;
- per ora `member` non ha logica di iscrizione/accesso dedicata;
- nel comportamento pubblico, `member` va trattato come non pubblico, quindi come `private`;
- la visibilita pubblica reale resta `status = published` + `visibility = public`.
- ogni `Node` appartiene sempre a un `CreatorWorld`;
- il `creator_world` puo creare, modificare, spostare e pubblicare i nodi del proprio mondo;
- `Node#new`, `Node#edit`, `Node#tree`, `Node#move`, `Node#update` e gestione operativa dei nodi sono accessibili solo al `creator_world` proprietario del mondo;
- il `superadmin` non lavora sui nodi come flusso normale: amministra il contenitore, i domini e lo stato del mondo;
- nella UI superadmin non va esposto l'editor/albero nodi come azione principale;
- un eventuale audit read-only dei nodi per superadmin va progettato separatamente in futuro;
- l'utente normale vede solo nodi `published/public` appartenenti a CreatorWorld pubblici/attivi.

### 3. Domain

Da tenere:

- dominio associato a CreatorWorld;
- dominio opzionalmente associato a node;
- fallback al CreatorWorld quando non c'e node;
- active;
- host/canonical/locale.

Da chiarire:

- `target_controller/target_action` deve restare nell'engine o e troppo host-specific?
- se resta, va trattato come escape hatch tecnico per superadmin.
- se si elimina, il dominio punta solo a node o CreatorWorld.

Decisione confermata:

Il flusso del dominio deve seguire quello gia previsto dall'app host:

```txt
1. target_controller + target_action
2. node_id
3. creator_world
4. fallback tecnico / non configurato
```

Distinzione importante:

- `target_controller/target_action` e la destinazione di atterraggio quando presente;
- `node_id`, se presente insieme al target, resta riferimento/contesto/entry point del dominio;
- se non c'e target, `node_id` diventa la destinazione pubblica;
- se non ci sono target e node, `creator_world` diventa la destinazione pubblica verso il Portfolio Creator.
- nella UI di configurazione dominio, `node_id` va chiamato "Entry point / Nodo di contesto", non solo "Nodo Radice".
- `Domain.primary` non serve nel perimetro attuale e va rimosso;
- `Domain.canonical_host` resta come dato per eventuale canonical/redirect SEO, ma per ora non richiede logica forte nel template;
- `Domain.locale` resta per gestire lingua/localizzazione del dominio.

Un dominio con solo `creator_world` e configurato correttamente: punta al "Portfolio Creator".

Un dominio risolve pubblicamente solo se:

```txt
domain.active = true
creator_world.status = published
creator_world.active = true
```

Se `domain.active = false`, oppure il CreatorWorld collegato non e pubblico, il fallback standalone dell'engine e `creator_worlds_path`.

Questa priorita deve valere ovunque si apre un dominio:

- card dominio nel portfolio CreatorWorld;
- selector dominio in dashboard;
- bottoni di test/apertura destinazione;
- redirect/fallback pubblico.

Quindi `target_controller/target_action` resta parte del modello, non solo un escape hatch. Serve per completare il comportamento dell'app host.

### 4. Visibilita pubblica

Da tenere:

- `published/public` come regola base per anonimi;
- redirect/fallback quando un node non e pubblico;
- dominio che non bypassa i permessi.

Da rimandare:

- `member` vero;
- paywall;
- iscrizioni;
- login richiesto;
- policy complete.

Queste parti sono gia segnate in `docs/steps/todonext/step_0005.md`.

---

## View che si possono unire o semplificare

### CreatorWorld views

View attuali:

- `creator_worlds/index.html.erb`
- `creator_worlds/show.html.erb`
- `creator_worlds/profile.html.erb`
- `creator_worlds/new.html.erb`
- `creator_worlds/edit.html.erb`
- `creator_worlds/_form.html.erb`

Possibili semplificazioni:

- `show` resta portfolio pubblico.
- `profile` resta dashboard gestione mondo.
- `new/edit/_form` ok, possono restare.
- `index` deve essere davvero "directory pubblica creator", non elenco gestionale.

Da evitare:

- non far tornare `show` una pagina gestionale;
- non duplicare in `profile` e `show` gli stessi blocchi con logiche diverse.

Possibile estrazione:

- partial unica per card dominio pubblica;
- partial unica per stat CreatorWorld;
- partial unica per riepilogo node count/domains count.

### Nodes views

View attuali:

- `nodes/index.html.erb`
- `nodes/show.html.erb`
- `nodes/tree.html.erb`
- `nodes/new.html.erb`
- `nodes/edit.html.erb`
- `nodes/_form.html.erb`
- `nodes/_tree_view.html.erb`
- `nodes/_reading_nav.html.erb`
- `nodes/_node.html.erb`

Possibili semplificazioni:

- `tree` e l'editor vero: deve restare separato.
- `show` e lettura pubblica: deve restare separato.
- `new/edit/_form` ok.
- `index` e ambiguo: oggi puo essere globale o scoped al CreatorWorld.

Decisione consigliata:

- `creator_worlds/:creator_world_id/nodes` = vista creator per gestire root nodes.
- `/nodes` index non deve restare come pagina autonoma.

Decisione confermata:

- la gestione nodi deve essere sempre contestualizzata a un CreatorWorld:

```txt
/creator_worlds/:creator_world_id/nodes
```

- `/nodes` non deve essere una vista pubblica;
- `/nodes` non deve stare nei menu di ruolo;
- `/nodes` non deve essere usata come "vista globale nodi root";
- puo restare solo `GET /nodes/:id` per la pagina pubblica del singolo nodo;
- `GET /nodes` index va rimosso.

Da valutare:

- `nodes/_node.html.erb` e ancora usato davvero?
- `nodes/_reading_nav.html.erb` puo diventare parte stabile della public show oppure essere rimosso se ridondante.

### Domains views

View attuali:

- `domains/index.html.erb`
- `domains/show.html.erb`
- `domains/new.html.erb`
- `domains/edit.html.erb`
- `domains/_form.html.erb`

Possibili semplificazioni:

- `index` solo superadmin.
- `new/edit` possono usare form unica, gia corretto.
- `show` resta utile come dettaglio/audit dominio, ma non deve essere pubblico.

Domanda:

- serve davvero una pagina `domains#show` o basta `edit` + `index`?

Decisione confermata:

- `domains#index` resta elenco globale solo `superadmin`;
- `creator_worlds/:creator_world_id/domains/:id` resta pagina `show` privata per `creator_world` e `superadmin`;
- `creator_worlds/:creator_world_id/domains/:id/edit` resta pagina di configurazione solo `superadmin`;
- `creator_worlds/:creator_world_id/domains/new` resta solo `superadmin`;
- `creator_world` puo vedere/auditare il dominio collegato al suo mondo, ma non configurarlo;
- nessuna pagina dominio va trattata come pagina pubblica utente.

### Superadmin views

View attuale:

- `superadmin/index.html.erb`

Oggi fa troppe cose:

- diagnostica dominio;
- diagnostica host;
- stats;
- tabella pagine per ruolo;
- elenco CreatorWorld;
- forse altro sotto.

Possibile semplificazione:

- tenerla come dashboard standalone/dev dell'engine;
- non considerarla UI finale da montare nell'app host;
- usare la tabella ruoli come audit temporaneo;
- in futuro separare:
  - `Superadmin / Overview`;
  - `Superadmin / Route map`;
  - `Superadmin / CreatorWorlds`;
  - `Superadmin / Domains`.

Pero prima di separarla, meglio capire cosa l'app host ha gia.

---

## Layout e menu

### Layout attuali

- `application`
  - pubblico semplice.
- `flowtree_dashboard`
  - dashboard con role selector, domain selector, sidebar.
- `flowtree_editor`
  - editor tree con aside albero.

Questa divisione e buona.

### Cosa semplificare

Il layout dashboard oggi contiene selezione ruolo e dominio per simulazione/dev.

Nel prodotto finale:

- il ruolo attivo dovrebbe arrivare dall'app host;
- il dominio corrente dovrebbe arrivare dal request host o da Current;
- l'engine non dovrebbe imporre menu globali all'app host;
- l'app host dovrebbe poter sostituire sidebar/topbar.

Suggerimento:

- mantenere `flowtree_dashboard` come layout standalone/dev;
- rendere in futuro partial/menu sovrascrivibili dall'host;
- evitare di trasformare il role selector del template in logica definitiva.

---

## Ruoli: stato e direzione

### Ruoli nel template engine

Oggi il template ragiona su:

- superadmin;
- creator_world;
- utente normale.

Questo serve per testare le viste.

Decisione confermata:

- l'utente normale non ha necessariamente un menu FlowTree globale;
- il flusso reale dell'utente e domain-first:

```txt
dominio del Creator -> target/node/Portfolio Creator
```

- i nodi pubblici sono relativi al dominio/ingresso configurato;
- quando un dominio ha `node_id`, la navigazione pubblica dei nodi deve essere limitata al sottoalbero pubblico di quel node;
- il node configurato dal dominio diventa l'ingresso/breadcrumb root dell'esperienza pubblica;
- quando un dominio non ha `node_id`, l'utente arriva al Portfolio Creator, salvo presenza di `target_controller/target_action`;
- `target_controller/target_action` vince come destinazione di atterraggio, ma non annulla il valore di `node_id` come contesto del dominio.
- `/creator_worlds` resta directory pubblica standalone/fallback, non voce principale obbligatoria per l'utente finale.

### Ruoli nell'app host

Dall'audit dell'app host emergono:

- traveler;
- demo;
- creator;
- operator;
- professional;
- admin;
- superadmin.

L'idea futura e dividere `operator` in:

- insegnante;
- tutor.

Possibile set futuro:

- superadmin;
- admin;
- creator;
- insegnante;
- tutor;
- professionista;
- utente/traveler;
- demo.

### Suggerimento

Non mettere tutti questi ruoli dentro FlowTree adesso.

Meglio:

- FlowTree espone azioni minime e helper/autorizzazioni leggere;
- l'app host decide quali ruoli reali possono fare cosa;
- niente membership/enrollment/policy complete nell'engine per ora.

---

## Cose candidate a essere eliminate o ridotte

### Da non eliminare subito

- `creator_worlds#show`
- `creator_worlds#profile`
- `nodes#show`
- `nodes#tree`
- `domains` admin
- dashboard superadmin standalone

Sono utili per testare il perimetro.

### Da ridurre appena possibile

- duplicazioni tra `creator_worlds#show` e `profile`;
- `nodes#index`, perche la gestione nodi deve passare da `creator_worlds/:creator_world_id/nodes`;
- `domains#show` se non diventa audit read-only;
- testo descrittivo troppo abbondante dentro UI finale;
- role selector definitivo dentro engine;
- domain selector definitivo dentro engine.

### Da spostare fuori dall'engine se diventa prodotto host

- gestione completa ruoli;
- demo mode;
- dashboard utente finale;
- pagamenti/iscrizioni reali;
- menu principale dell'app;
- landing e pagine marketing.

---

## Prossima analisi consigliata

Prima di implementare Step 0005, fare una mini-specifica:

### 1. Cosa deve fare un utente anonimo?

- vedere elenco creator?
- vedere portfolio mondo?
- vedere nodi pubblici?
- se un nodo e privato, dove va?

### 2. Cosa deve fare un creator?

- creare mondo?
- modificare solo il suo mondo?
- creare root node?
- pubblicare nodi?
- collegare domini o solo superadmin puo farlo?

### 3. Cosa deve fare superadmin?

- tutto?
- domini?
- audit route?
- override dominio?
- impersonare/simulare ruoli?

### 4. Cosa deve fare l'app host?

- login;
- ruoli;
- demo mode;
- dashboard finale;
- abbonamenti/iscrizioni;
- menu principale;
- root dell'app.

---

## Roadmap proposta

### Fase 1 - Stabilizzare perimetro engine

- confermare che FlowTree resta core contenuti/albero/domini;
- segnare `flowtree_dashboard` come layout standalone/dev;
- lasciare `flowtree_editor` come layout editor ufficiale;
- pulire la distinzione public vs management.

### Fase 2 - Semplificare view

- estrarre partial dominio pubblica;
- estrarre partial stats CreatorWorld;
- rimuovere/tenere rimosso `GET /nodes` index, lasciando la gestione nodi solo nested nel CreatorWorld;
- decidere destino `domains#show`;
- ridurre duplicazioni tra profile/show.

### Fase 3 - Step 0005 progettuale

- friendly slug;
- override host app.

Nota: membership, enrollment e policy complete restano fuori perimetro per ora. Si potranno riprendere solo quando l'app host avra chiarito il proprio modello ruoli/accessi.

### Fase 4 - Integrazione host

- montare o simulare engine nell'app vera;
- mappare ruoli host su permessi FlowTree;
- sostituire dashboard/menu engine con aside host;
- lasciare all'engine solo partial/layout necessari.

---

## Decisione consigliata oggi

Non tagliare ancora funzionalita.

Prima decidere:

```txt
FlowTree engine = core contenuti/albero/domini + ruoli funzionali minimi
Host app = ruoli reali, dashboard finali, iscrizioni, business logic
```

Se questa decisione viene confermata, allora la prossima pulizia puo essere molto piu serena:

- meno pagine doppie;
- meno ruoli dentro il template;
- meno menu provvisori;
- piu hook e partial sovrascrivibili.
