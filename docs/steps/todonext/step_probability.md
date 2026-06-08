# STEP 03 — Gemma / Engine, Creator, Domini e Accessi




## 4. Ruoli: creator, editor, viewer


tutto il punto da segnare per il futuro per ora non è necessario: 


###  Policy object

Quando i permessi crescono, spostare la logica da controller a oggetti dedicati:

```txt
CreatorWorldPolicy
NodePolicy
```

### Problema

`CreatorWorld` oggi ha un solo `owner` polimorfico.

Questo basta per iniziare, ma non basta per collaboratori e ruoli editoriali.

### Ipotesi consigliata

Introdurre in seguito:

```txt
CreatorWorldMembership
```

Campi possibili:

```txt
creator_world_id
member polymorphic
role
status
```

Ruoli iniziali:

- `owner`
- `admin`
- `editor`
- `viewer`

### Regole

- `owner` puo gestire tutto il CreatorWorld.
- `admin` puo gestire impostazioni e nodi.
- `editor` puo creare/modificare nodi ma non cambiare owner/domains.
- `viewer` puo vedere contenuti riservati se previsto.

---






## Obiettivo

Definire bene cosa deve diventare il modulo `Node + NodeContent` prima di trasformarlo in una gemma o in un Rails Engine.

Questo step non implementa ancora nulla.

Serve a distinguere i concetti principali, così ogni punto può essere discusso e specificato meglio.

---

# 1. Forma del progetto

## Domanda

Questo sistema deve diventare una gemma semplice o un Rails Engine montabile?

## Ipotesi consigliata

Rails Engine montabile.

## Perché

Il modulo non contiene solo classi Ruby.

Contiene:

* routes
* controller
* views
* helper
* assets
* migrations
* modelli
* servizi
* logica di permessi

## Esempio futuro

```ruby
mount FlowTree::Engine => "/academy"
```

## Da specificare

* nome engine
* path di mount
* quali route devono essere pubbliche
* quali route devono essere admin/editor

---

# 2. Nome e dominio concettuale

## Domanda

Come si chiama davvero questo modulo?

## Nomi possibili

* `FlowTree`
* `ContentTree`
* `KnowledgeTree`
* `NodeFlow`
* `AcademyTree`

## Cosa rappresenta

Un contenitore gerarchico di contenuti.

Può rappresentare:

* corsi
* percorsi
* manuali
* knowledge base
* mondi navigabili
* academy
* documentazione
* aree private di contenuto

## Da specificare

* nome definitivo
* linguaggio usato nell'interfaccia
* se `Node` resta generico o viene rinominato nel namespace dell'engine

---

# 3. Node

## Domanda

Che cosa deve rappresentare un `Node`?

## Ipotesi

Un `Node` è una unità dell'albero.

Si comporta come una cartella/pagina:

* può avere figli
* ha una posizione tra fratelli
* può avere un contenuto
* può essere navigato
* può essere pubblicato o nascosto

## Campi attuali

* `title`
* `slug`
* `content_type`
* `node_type`
* `view_type`
* `description`
* `parent_id`
* `position`

## Da specificare

* quali campi restano nel `Node`
* quali campi passano in `NodeContent`
* se `description` appartiene al nodo o al contenuto
* se `view_type` appartiene al nodo o alla pubblicazione
* se un nodo puo essere pubblico/privato direttamente

---

# 4. NodeContent

## Domanda

Che cosa deve rappresentare `NodeContent`?

## Ipotesi

Ogni `Node` ha un solo `NodeContent`.

Relazione:

```txt
Node 1 -> 1 NodeContent
```

## Campi possibili

* `body_md`
* `body_html`
* `body_json`
* `editor`
* `format`
* `source_path`
* `source_checksum`
* `data`

## Da specificare

* se l'editor ufficiale resta Markdown
* se supportare Tiptap/Lexical in futuro
* se `body_html` viene salvato o generato al volo
* se `body_json` serve subito o solo in futuro
* come importare file `.md`

---

# 5. Creator

## Domanda

Chi crea e gestisce i contenuti?

## Esempi

* insegnante
* professionista
* coach
* autore
* azienda
* admin

## Ipotesi

Il creator non deve essere deciso dall'engine.

L'app host deve poter scegliere il model.

## Opzione A — configurazione

```ruby
FlowTree.configure do |config|
  config.creator_class = "User"
end
```

## Opzione B — polimorfismo

```ruby
belongs_to :creator, polymorphic: true
```

## Da specificare

* il creator è un `User`, un `Profile`, un `Account` o altro?
* un creator può avere più alberi?
* un albero può avere più creator?
* esistono ruoli diversi tra owner, editor e collaborator?

---

# 6. Viewer / Traveler

## Domanda

Chi naviga e consuma i contenuti?

## Esempi

* studente
* cliente
* paziente
* utente iscritto
* visitatore pubblico

## Ipotesi

Il viewer vede solo ciò a cui ha accesso.

Non deve vedere automaticamente tutto l'albero.

## Da specificare

* il viewer è autenticato o può essere anonimo?
* può vedere contenuti pubblici senza login?
* può essere iscritto a più servizi?
* come si chiama nell'app: viewer, traveler, student, customer?

---

# 7. Owner / Account / Workspace

## Domanda

A chi appartiene un albero?

## Ipotesi

Un albero non dovrebbe appartenere direttamente solo a un singolo nodo.

Serve un contenitore più alto.

Possibili nomi:

* `Workspace`
* `Account`
* `Project`
* `Library`
* `Publication`

## Da specificare

* il root node appartiene a un workspace?
* il creator lavora dentro un workspace?
* un workspace può avere più publication?
* un workspace può avere più domini?

---

# 8. Publication

## Domanda

Che cosa viene pubblicato?

## Ipotesi

Non si pubblica direttamente un `Node`.

Si pubblica una `Publication` che punta a un root node.

```txt
Publication -> root_node
```

## Publication contiene

* root node
* creator/owner
* titolo pubblico
* stato pubblicazione
* dominio associato
* regole generali di accesso

## Da specificare

* può esistere più di una publication per lo stesso albero?
* una publication può pubblicare solo un ramo?
* una publication può essere draft/published/archived?
* la show pubblica passa sempre da publication?

---

# 9. Domain

## Domanda

Da dove entra l'utente?

## Ipotesi

Il dominio punta a una publication, non direttamente a un node.

```txt
Domain -> Publication -> root_node
```

## Esempio

```txt
corso-postura.it -> Postura Academy -> Mondo Postura
```

## Da specificare

* un dominio può avere una sola publication?
* una publication può avere più domini?
* come si gestiscono sottodomini?
* come si gestisce localhost/dev?
* cosa succede se il dominio non è associato a nulla?

---

# 10. AccessRule

## Domanda

Chi può vedere cosa?

## Ipotesi

La `show` pubblica non deve decidere i permessi direttamente.

Serve un livello dedicato.

## Possibili API

```ruby
NodeAccess.visible?(node, viewer:, publication:)
```

oppure:

```ruby
VisibleNodesQuery.new(viewer:, publication:).call
```

## Accessi possibili

* pubblico
* privato
* solo iscritti
* solo creator
* solo utenti con servizio attivo
* disponibile dopo una certa data
* disponibile dopo completamento di un altro nodo

## Da specificare

* le regole stanno sul nodo o sulla publication?
* una regola vale anche per tutti i figli?
* i figli possono sovrascrivere la regola del padre?
* cosa vede un utente senza permesso?

---

# 11. Service / Subscription / Enrollment

## Domanda

Come si collega un contenuto a un servizio venduto o assegnato?

## Ipotesi

Il `Node` non deve gestire direttamente pagamenti o abbonamenti.

Il `Node` dichiara quale accesso richiede.

Un servizio esterno decide se l'utente ha accesso.

## Modelli possibili

* `Service`
* `Subscription`
* `Enrollment`
* `AccessGrant`

## Esempio

```txt
Service: Corso Postura Base
Subscription: Mario iscritto al Corso Postura Base
AccessRule: questo ramo richiede Corso Postura Base
```

## Da specificare

* il servizio vive dentro l'engine o nell'app host?
* l'engine deve solo chiedere accesso?
* l'iscrizione è temporale?
* esiste scadenza?
* esiste accesso manuale assegnato da creator/admin?

---

# 12. Public Show

## Domanda

Come deve funzionare la vista pubblica?

## Ipotesi attuale

La `show` è una vista tipo articolo/libro.

Contiene:

* breadcrumb
* titolo
* descrizione
* contenuto
* navigazione `Precedente / Su / Successivo`
* link ai figli

## Da specificare

* la show deve mostrare solo contenuti accessibili
* come mostrare contenuti bloccati
* se mostrare i figli non accessibili
* se mostrare CTA di iscrizione
* se mostrare branding del creator/publication

---

# 13. Admin Tree

## Domanda

Come deve funzionare la parte gestionale?

## Ipotesi attuale

La parte admin/editor è la `tree`.

Contiene:

* aside con albero
* main con info nodo
* tab content
* edit mode
* ordinamento
* spostamento cartelle/nodi

## Da specificare

* chi può entrare nella tree?
* ruoli necessari per modificare
* differenza tra editor e owner
* se la tree deve stare dentro engine o app host
* se la UI deve essere personalizzabile

---

# 14. Import Markdown

## Domanda

Come importare cartelle e file `.md`?

## Ipotesi

Una cartella diventa un `Node`.

Un file `.md` diventa un child `Node` con `NodeContent`.

## Esempio

```txt
corso/
  introduzione.md
  modulo-1/
    lezione-1.md
    lezione-2.md
```

diventa:

```txt
Corso
  Introduzione
  Modulo 1
    Lezione 1
    Lezione 2
```

## Da specificare

* ordinamento da nome file o frontmatter
* gestione slug
* gestione update/reimport
* cancellazione dei file rimossi
* supporto frontmatter YAML
* immagini e asset collegati

---

# 15. Cosa mettere nell'engine

## Dentro l'engine

Probabilmente:

* `Node`
* `NodeContent`
* tree admin
* public show
* ordinamento
* import markdown
* helper markdown
* configurazione creator/viewer
* visibilità base
* migrations installabili

## Fuori dall'engine

Probabilmente:

* pagamenti
* Stripe
* CRM
* email marketing
* autenticazione completa
* billing
* gestione commerciale del servizio

## Da specificare

* quanto deve essere opinionated l'engine
* quali parti devono essere overrideabili
* quali view devono poter essere sostituite dall'app host

---

# 16. Roadmap consigliata

## Step A — Stabilizzare modulo interno

* separare bene public show e admin tree
* consolidare `NodeContent`
* migliorare renderer markdown
* sistemare import `.md`

## Step B — Introdurre ownership

* creator
* owner
* workspace/account

## Step C — Introdurre publication

* publication
* root node
* stato pubblicazione

## Step D — Introdurre domain

* domain
* host
* lookup da request host

## Step E — Introdurre accessi

* access rule
* visible query
* controllo su show/tree

## Step F — Preparare estrazione engine

* namespace
* install generator
* migrations
* routes montabili
* views overrideabili

---

# Sintesi

La direzione consigliata è:

```txt
Rails Engine montabile per creare alberi di contenuti pubblicabili,
associabili a creator, domini, servizi e regole di accesso.
```

Prima di estrarlo bisogna specificare bene i punti sopra.

Ogni punto può diventare una mini-decisione o uno step tecnico successivo.
