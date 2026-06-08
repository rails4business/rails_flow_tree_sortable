# STEP NEXT — Cose da Sistemare

## Stato attuale rapido

Il progetto ha gia una buona base:

- `CreatorWorld` contiene il mondo del creator.
- `Node` appartiene a un `CreatorWorld`.
- `NodeContent` contiene il corpo editoriale del nodo.
- `Domain` puo puntare a un `CreatorWorld` e opzionalmente a un nodo di ingresso.
- `nodes#show` e gia la vista pubblica principale del nodo.
- `creator_worlds#profile` e usata come vista gestionale del mondo/albero.

La parte da chiarire ora e la separazione tra:

- pubblico
- creator/owner del CreatorWorld
- superadmin
- utente iscritto o con ruolo specifico

---

## 1. CreatorWorld: separare show pubblico e profile gestionale

### Problema

Oggi `CreatorWorldsController` ha `before_action :authorize_superadmin` su tutte le azioni.

Questo significa che anche:

- `GET /creator_worlds/:id`
- `GET /creator_worlds/:id/profile`

sono trattate come area superadmin.

### Decisione desiderata

- `GET /creator_worlds/:id/profile` deve essere aperta solo al creator/owner del `CreatorWorld` o al superadmin.
- `GET /creator_worlds/:id` la teniamo privata e genereremo un altro controller per la parte pubblica aperta a tutti, ma in futuro, non ora.


---

## 2. Node: vista pubblica per ruolo e iscrizione

### Problema

Oggi `nodes#show` usa `visible_nodes_scope`, che dipende soprattutto da:

- dominio master `flowpulse.net`
- `Current.node`
- dominio corrente

Manca pero una regola esplicita del tipo:


bisogna aggiungere 
- visibility: public private member 

e poi stato di pubblicazione


---

## 3. Iscrizioni: modello minimo

per ora andiamo solo pubblico privato member in futuro vedremo come fare

---



## 4. Rotte e nomi da chiarire

### Situazione

Le rotte attuali sono:

```txt
GET /creator_worlds/:id
GET /creator_worlds/:id/profile
GET /creator_worlds/:creator_world_id/nodes
GET /nodes/:id
```

### Proposta

Tenere:

- `/creator_worlds/:id` deve diventare pubblico e spostare tutte le cose admin in /creator_worlds/:id/profile.
- `/creator_worlds/:id/profile` come dashboard creator.
- `/nodes/:id` come pagina pubblica del nodo.

### Dettaglio importante

La vista pubblica non deve linkare percorsi gestionali se l'utente non ha permesso.

Esempio:

- niente pulsanti modifica/nuovo nodo

---

## 5. Domini e accesso pubblico

### Stato

`Domain` puo gia collegarsi a:

- `node` (che può essere un nodo root o un sottonodo così che ci possono essere dei domini che partono da figli di nodi) se il dominio non ha target_controller e target_action punta a nodes/:id

- creator_words sono proprietari a cui sono stati affidati dei domini.

- creator_world (quando il dominio non ha nessun node se il dominio non ha target_controller e target_action allora punta a creator_worlds/:id) un dominio può puntare a  e (per esempio markpostura.it e punta a una pagina ) sarà da modificare questo anche il db... 



### Cosa sistemare

- Se un dominio punta a un `CreatorWorld`, la home del dominio dovrebbe mostrare lo `show` pubblico del CreatorWorld o il nodo radice pubblico.
- Se un dominio punta a un `node`, la navigazione pubblica deve partire da quel nodo.
- Il dominio non deve diventare l'unica logica di accesso: i permessi del nodo devono restare leggibili anche senza dominio dedicato.

### Test da aggiungere

- dominio pubblico vede solo nodi pubblici.
- dominio con entry node mostra solo quel ramo.
- dominio non deve bypassare `visibility`, iscrizione o ruolo.

---

## 6. Suggerimenti extra

### A. Pubblicazione separata da visibilita da implementare

Conviene distinguere:

```txt
status: draft/published/archived
visibility: public/members/private
```

Perche un nodo puo essere `published` ma non pubblico.

### B. Slug pubblici sarebbe da implementare friendly id che dici? 
Ora le rotte usano `:id`.

In futuro meglio valutare URL pubblici con slug:

```txt
/worlds/:world_slug
/w/:world_slug/:node_slug
```

Non e urgente, ma va tenuto presente prima di stabilizzare SEO e link condivisibili.

### C. Current user adapter


Current.user Current.profile Current.domain e Curren.node
Se questo modulo diventera engine/gemma, non deve assumere `current_user` fisso.

Serve una configurazione tipo:

```ruby
config.current_user_method = :current_user
config.current_owner_method = :current_profile
```

### D. Policy object

Quando i permessi crescono, spostare la logica da controller a oggetti dedicati:

```txt
CreatorWorldPolicy
NodePolicy
```

Non serve farlo tutto subito, ma e la direzione pulita.

---

## Ordine consigliato dei prossimi lavori

1. Sistemare `CreatorWorldsController`: `show` pubblico, `profile` solo owner/superadmin.
2. Pulire le view pubbliche rimuovendo link gestionali quando non autorizzati.
3. Aggiungere `status/visibility` sui node o almeno `visibility`.
4. Aggiornare `visible_nodes_scope` per rispettare la visibilita.
5. Aggiungere test per accesso pubblico, owner, superadmin.
6. Definire modello minimo `Enrollment`.
7. Solo dopo, introdurre ruoli avanzati e membership collaborative.

---

## Prima checklist operativa

- [ ] Decidere se `creator_worlds#show` mostra solo mondi `published`.
- [ ] Implementare permesso owner/superadmin per `creator_worlds#profile`.
- [ ] Rendere pubblica la show del CreatorWorld.
- [ ] Separare link pubblici da link gestionali nelle view.
- [ ] Decidere campo `nodes.visibility`.
- [ ] Aggiungere filtro pubblico per `nodes#show`.
- [ ] Nascondere figli non accessibili nella pagina pubblica del nodo.
- [ ] Far rispettare i permessi anche a breadcrumb e reading navigation.
- [ ] Disegnare `Enrollment` minimo.
- [ ] Disegnare `CreatorWorldMembership` solo dopo la prima stabilizzazione.
