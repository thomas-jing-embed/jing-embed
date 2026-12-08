# Passe jour 2026-12-08 — Axe scalabilité / architecte flotte (agent-28)

> **Agent :** agent-28 « ARCHITECTE FLOTTE » (passe-jour-2026-12-08, enfant de lead).
> **Machine :** AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques, Zen 2), 16 Go RAM, Windows 11, JDK Temurin 25.0.3.9, Node v24.14.0.
> **Règles respectées :** aucun fichier hors `docs/passe-jour-2026-12-08/` ; aucune modification du code source ; verrou `.bench-lock` en try/finally (une acquisition par campagne, libéré même en échec) ; aucun serveur laissé tourner ; chaque chiffre = date + machine + commande exacte + JSON brut.
> **Livrables de l'axe :** (1) `docs/passe-jour-2026-12-08/nginx.fleet.conf` (prêt à coller — à recopier dans `docs/deploy/nginx.fleet.conf` par le lead après revue, hors de mon périmètre d'écriture) ; (2) protocole D2 final post-mesures (§2) ; (3) dimensionnement révisé sur la courbe latence/charge (§3).

---

## 0. Synthèse des verdicts

| # | Objet | Verdict |
|---|---|---|
| 1 | `nginx.fleet.conf` | ✅ Écrit, validé `nginx -t` (nginx/Windows-1.30.8) + exercé : mocks (répartition 50/50, bascule 60/60, spillover 90/90, SSE 125 s) ET vrai serveur (MCP stateless 60/60 réparti 30/30, kill sous charge 120/120 sans erreur, saturation = tempête documentée) — §5. |
| 2 | Sticky | ❌ Inutile et dangereux sous sa forme `hash $http_mcp_session_id` (antipattern) ; stateless 2026-07-28 actif par défaut → `least_conn` partout. Shape stateless exact MESURÉ (§5.3). |
| 3 | Linéarité | Même machine RÉFUTÉE (duo ≈ 1,0×, 2026-12-07) → la multiplication de débit ne vaut que sur N MACHINES, à prouver (E4). |
| 4 | Client MCP e2e | ✅ Choix : SDK TypeScript v2.4.0 (`versionNegotiation: auto` + `pin`) ; mcpproxy-go = second client (upgrade 2026-07-28 encore gated chez eux, daté 2026-12-08). |
| 5 | Dimensionnement p99 ≤ 1 s | ⚠️ **C_SLO = 2 req/s par instance** (mesuré, 3 passes) → l'exemple « 1 M utilisateurs, pic 173,6 t/s » exige **~130 instances au SLO (×4,3 par rapport aux 30)** — §3. Le « 30 » est un calcul de DÉBIT au plafond, sans latence. |
| 6 | Bascule « saturée » nginx OSS | ✅ **EXISTE et est mesurée** : `http_503 non_idempotent` + max_fails → rejeu + éjection 20 s (90/90 sur mock) — contredit la déduction audit-flotte §1.5 ; limite mesurée : tempête de retentatives si TOUTE la flotte est saturée (§5.5.6). |

---

## 1. nginx.fleet.conf — décisions, chacune justifiée

Fichier livré : [`docs/passe-jour-2026-12-08/nginx.fleet.conf`](nginx.fleet.conf). Fragment `http {}` (comme la config mono de référence), auto-suffisant, commenté en français.

### 1.1 Décisions et leurs justifications datées

| Décision | Valeur retenue | Justification |
|---|---|---|
| Stratégie d'équilibrage | `least_conn` sur les deux upstreams | Stateless MCP 2026-07-28 ACTIF par défaut dans quarkus-mcp-server-http 2.1.0 (preuve bytecode, audit-flotte §2.2, 2026-12-07) : aucune session à ancrer. Le hash de session est interdit (clé vide pour tout le REST et l'initialize → une instance épinglée ; (N−1)/N des sessions stateful meurent — audit-flotte §1.3). |
| Deux upstreams séparés | `jingembed_rest` + `jingembed_mcp` | Permet une politique de retentative et de timeout DIFFÉRENTE par nature d'endpoint, et la variante `ip_hash` documentée pour clients stateful résiduels sans toucher au REST. |
| Amonts | `127.0.0.1:8848` + `127.0.0.1:8849` (palier 1, duo même machine = isolation/HA — linéarité réfutée 2026-12-07) ; variante N machines en commentaire | La doctrine D2 = N machines (1 instance/machine). Le duo même machine reste utile pour la HA (pannes décorrélées, deux JVM) et permet de coller le fichier tel quel dès aujourd'hui. |
| `max_fails` / `fail_timeout` | `max_fails=2 fail_timeout=20s` | Détection de panne rapide sans flapping. **Mesuré** : les statuts listés dans `proxy_next_upstream` comptent dans max_fails (nginx 1.30.8 « upstream server temporarily disabled … reading response header ») — un amont saturé est éjecté 20 s après 2 × 503 (§5.5). |
| `proxy_connect_timeout` | `2s` | Bascule bornée : en loopback la détection est quasi immédiate (mesuré §5.4), sur réseau le temps de bascule est borné par ce timeout. |
| Retentatives `/` (REST) | `proxy_next_upstream error timeout http_502 http_503 http_504 non_idempotent;` | `POST /v1/embeddings` est une FONCTION PURE (même texte → même vecteur) : rejouer est sans conséquence. **Mesuré (§5.5) : `non_idempotent` est INDISPENSABLE** — sans lui, nginx ne rejoue JAMAIS un POST déjà livré (les 503 traversent tels quels). Avec lui : requête courante rejouée sur l'amont sain ET amont saturé éjecté (max_fails) → 90/90 × 200 en test. Attention aussi mesurée : sans cette retentative/éjection, `least_conn` PRÉFÈRE l'amont qui échoue vite (il répond en ~0 ms → toujours le moins chargé → il attirait 78 % du trafic). |
| Retentatives `/mcp` | `proxy_next_upstream error;` | `error` (connexion refusée) = requête jamais livrée → rejouable pour toute méthode, et l'amont mort est éjecté via max_fails (même mécanique mesurée que le REST). PAS de `non_idempotent` : un `tools/call` déjà exécuté rejoué = double exécution. Conséquence documentée : un 503 « server busy » MCP traverse vers le client (contrat stateless : le client rejoue) et ne compte pas dans max_fails (pas d'éjection automatique sur saturation MCP). |
| SSE `/mcp` | `proxy_buffering off;` + `proxy_read_timeout 3600s;` | Sans `proxy_buffering off`, nginx met les flux SSE en mémoire tampon (délai). Sans read_timeout long, un canal SSE inactif meurt au bout de 65 s (le `auto-ping-interval` n'est pas activé côté serveur). Alternative consignée : `quarkus.mcp.server.auto-ping-interval=30s` (config seule) et garder 65 s. Vérifié réel (§5.7). |
| Timeouts REST | `proxy_read_timeout 65s; proxy_send_timeout 65s;` | Alignés sur `jingembed.batching.wait-ms` 60 s + marge (même logique que la config mono). |
| Rate limiting | `10 r/s + burst 30 nodelay` par IP, au niveau du LB | Identique à la config mono de référence (posture de sécurité inchangée). Le 503 du rate limiting est émis PAR NGINX : jamais retenté en amont. |
| Santé | `location = /v1/health` et `= /v1/healthz` exemptés du rate limiting, sans retentative | Cohérent avec la config mono. **Limite documentée :** `healthz` répond « ok » SANS sonder le worker (race identifiée, audit-flotte §3) → la supervision de santé doit viser le PORT DIRECT de chaque instance ; `/v1/ready` (503 à file ≥ 90 %) est la seule « bascule saturée » propre en nginx OSS, à implémenter (E5). |
| Supervision | `stub_status` sur `127.0.0.1:8081` uniquement | Plan de charge du LB sans exposition réseau. |
| Log | `log_format jingembed_fleet` (`$upstream_addr`, `$upstream_status`, `$request_time`, `$upstream_connect_time`) | Preuve de répartition et de bascule dans l'access log (activée en une ligne, commentée dans le fichier). |
| Authentification | bloc `auth_basic` commenté | Comme la config mono : obligatoire si le proxy écoute ailleurs que sur la boucle locale (jamais de textes en clair sur Internet — STRATEGIE §6). |

### 1.2 Ce que cette config NE fait PAS (limites honnêtes, nginx OSS)

1. **Pas de check de santé actif** : nginx OSS marque « down » un amont sur échec de connexion ET sur les statuts listés dans `proxy_next_upstream` (mesuré : « temporarily disabled ») — mais rien n'est sondé tant qu'aucune requête ne passe. La santé de la flotte reste à assurer par des sondes externes sur le port direct (healthz actuel ne sonde pas le worker).
2. **Retentative bornée par `proxy_next_upstream_tries 2`** : un amont qui meurt EN PLEIN traitement d'une requête livrée → 502 retenté sur l'amont sain (mesuré §5.4, grâce à `http_502 non_idempotent`) ; si la retentative échoue aussi, le client reçoit 502 — le client doit savoir rejouer (contrat stateless documenté).
3. **Pas de TLS** : c'est le rôle de la variante « exposition » (PLAN-PRODUCTION §2.4), hors de ce fichier.
4. `proxy_next_upstream_tries 2` (1 retentative) : avec 2 amonts, pas de boucle infinie.

### 1.3 Validation

- `nginx -t` : **syntaxe OK** (nginx/Windows-1.30.8 portable, SHA-256 `CCD0C03F…1151`, 2026-12-08) — commande : `nginx.exe -t -p <tools>\nginx-1.30.8`.
- Exercice sur serveur réel (2 instances int8 + nginx) : répartition, bascule dure, spillover 503, SSE > 120 s — résultats §5, tous datés avec JSON/logs bruts.
- Proposition de job CI `nginx-fleet-e2e` qui fige cette validation dans la CI : §2.3.

---

## 2. PROTOCOLE D2 FINAL — flotte multi-instances (post-mesures, 2026-12-08)

> Révision finale du protocole E1-E8 de l'audit-flotte (§5, nuit 2026-12-07), intégrant toutes les mesures de la nuit + celles d'aujourd'hui. Règles permanentes : verrou `.bench-lock`, serveurs tués en fin de campagne, machine consignée, JSON brut, aucune prétention publiée avant mesure. Le lancement du 2026-12-14 reste priorité 0 (STRATEGIE §4) : rien ici ne le bloque.

### 2.1 Décisions d'architecture VERROUILLÉES par la mesure (plus aucune à re-débattre)

- **D-1 — La flotte multiplie sur N MACHINES, jamais sur une même machine.** Mesuré 2026-12-07 (agent-16, `data/scalabilite-*.json`) : duo même machine = 0,71-1,05× le mono (0,80 vs baseline officielle ; 0,95 vs solo iso-conditions), latences p50 ~doublées, CPU saturé dès 1 instance (~5,3 cœurs/8, 2 pools ORT de 7 threads sur 4 cœurs physiques). Le duo même machine ne sert QUE l'isolation/HA. « N × 9,3 » n'est revendicable qu'en « N machines × C_machine », à prouver par E4.
- **D-2 — Sticky = rien. `least_conn` partout.** Le stateless 2026-07-28 est ACTIF par défaut dans quarkus-mcp-server-http 2.1.0 (détection transparente par requête, preuve bytecode audit-flotte §2.2 ; blog Quarkus 2026-09-21 ; spec 2026-07-28). Clients stateless : aucune session, aucune reprise → bascule transparente. `hash $http_mcp_session_id` est un antipattern INTERDIT (clé vide → tout le REST épinglé sur une instance + (N−1)/N des sessions stateful mortes ; prouvé statiquement audit-flotte §1.3, à prouver dynamiquement en CI par le test T4). Clients stateful résiduels (≤ 2025-11-25, session mémoire 30 min/instance) : `ip_hash` documenté sur l'upstream MCP (limite : IP client stable) OU instance MCP dédiée — jamais de hash de session.
- **D-3 — Client e2e de référence : SDK MCP TypeScript v2.4.0.** Fait daté 2026-12-08 (vérifié sur le tag source v2.4.0) : paquets modulaires `@modelcontextprotocol/client` 2.4.0 + `StreamableHTTPClientTransport` ; le stateless s'active par `versionNegotiation: { mode: 'auto' }` (probe `server/discover`, repli legacy) ou `{ pin: '2026-07-28' }` (aucun repli : échec si le serveur ne parle pas moderne — le test « pas de repli silencieux »). PR d'implémentation [typescript-sdk#2286](https://github.com/modelcontextprotocol/typescript-sdk/pull/2286), bêtas annoncés [blog 2026-06-29](https://github.com/modelcontextprotocol/modelcontextprotocol/blob/0b22bfed6e94c0c7751046d2e845fac954cac8a7/blog/content/posts/2026-06-29-sdk-betas-for-2026-07-28.md). **mcpproxy-go** (canal produit n°1) reste le DEUXIÈME client du test : son upgrade 2026-07-28 est documenté chez eux (commit `8837828`, FR-003) mais GATED — FR-027 : « the codebase MUST NOT switch its negotiated default to 2026-07-28 until that support exists and is verified » (vérifié 2026-12-08). À re-vérifier au moment du test : s'il ne parle pas encore stateless, tester mcpproxy-go en STATEFUL (chemin `ip_hash`/instance dédiée), ce qui documente la vraie expérience des utilisateurs actuels de mcpproxy.
- **D-4 — La capacité à publier est C_SLO, pas le plafond.** Le plafond ~9,3 textes/s n'existe qu'en boucle fermée lots pleins ; en open-loop la capacité mono-flux ≈ 5,3 t/s et le genou 9,5-10 req/s se paie en latences de 10-40 s (agent-14, 2026-12-07). **Mesuré ce jour : C_SLO(p99 ≤ 1 s) = 2 req/s par instance** (courbe complète §3-§4, 3 passes, pire passe). Tout dimensionnement publie la capacité AU SLO, jamais le plafond.

### 2.2 Échéancier D2 (post-lancement, propriétaires suggérés)

| # | Étape | État au 2026-12-08 | Échéance proposée | Propriétaire |
|---|---|---|---|---|
| E1 | `docs/deploy/nginx.fleet.conf` + validation syntaxe + exercice réel | **FAIT ce jour** (§1, §5 : nginx -t + mécanique validée par mesure avec mocks ET serveur réel 2 instances — répartition, bascule dure 0 erreur, spillover, SSE) — à recopier par le lead | 2026-12-09 | lead |
| E2 | Job CI `nginx-fleet-e2e` (T1-T7, §2.3) | Spécifié §2.3 + annexe B (avec les leçons mesurées : `non_idempotent`, rate limiter à espacer, éjection max_fails), à écrire | 2026-12-10 | lead |
| E3a | Courbe latence/charge open-loop COMPLÈTE | **FAIT ce jour** : 1-6 req/s × 3 passes (§4) + 6-16 req/s (agent-14, 2026-12-07) → C_SLO = 2 req/s | — | fait |
| E3b | Linéarité même machine (2 instances) | **FAIT** (agent-16, 2026-12-07) : RÉFUTÉE, duo = isolation/HA | — | fait |
| E3c | Coût du proxy nginx (Δ p50/p99/plafond) | **Mesuré ce soir** (§5.6) : coût < variance bistable à une passe près — mesure intercalée à figer en CI | — | fait |
| E4 | Linéarité horizontale VRAIE : 2 machines distinctes, même protocole | **À FAIRE — c'est la seule preuve de « N machines × C »** | semaine du 2026-12-14 | lead |
| E5 | Observabilité avant exploitation : jauges (queue/batch/503/RSS natif), healthz enrichie (`workerAlive`, `queueDepth`), `/v1/ready`, chaos-test du worker + re-bench < 3 % d'écart | À faire (audit-flotte §3-4) | 2026-12-15→17 | lead |
| E6 | Bascule douce + vrais clients : kill -TERM sous charge → 0 × 5xx ; MCP TS SDK v2 (stateless) puis mcpproxy-go (stateful) ; temps de recouvrement | À faire — la bascule DURE est déjà mesurée (§5.4) | 2026-12-16/17 | lead + Thomas |
| E7 | Re-dimensionnement au SLO (arithmétique §3) → corriger partie-10 §8, STRATEGIE §6, README | Chiffres prêts §3 ; application = lead | 2026-12-18 | lead |
| E8 | Verdict palier : publier « N instances = N × C » avec la courbe, ou corriger la prétention | À faire | 2026-12-19 | lead |

### 2.3 Job CI `nginx-fleet-e2e` (spécification complète, à coller dans release.yml)

Modèle : le job `nginx-e2e` existant (ubuntu-24.04, nginx via apt, moteur hash, port de test 8080). Mêmes ingrédients + 2 instances java (8848/8849 via `QUARKUS_HTTP_PORT`), config = `docs/deploy/nginx.fleet.conf` copiée en `conf.d` avec `sed -i 's/listen 80;/listen 8080;/'`, log format `jingembed_fleet` activé dans l'access log. Les 7 tests :

- **T1 — syntaxe** : `nginx -t` sur le fichier flotte (et sur la variante `ip_hash` du bloc MCP générée par sed : `s/least_conn;/ip_hash;/` sur l'upstream mcp uniquement).
- **T2 — répartition REST** : 100 `POST /v1/embeddings` séquentiels sans en-tête via le proxy → parser l'access log : chaque `upstream_addr` (8848, 8849) ≥ 30 %. Assertion du moins_conn réel.
- **T3 — répartition MCP stateless** : 100 `POST /mcp` avec `MCP-Protocol-Version: 2026-07-28`, `Mcp-Method: tools/list` et `_meta.protocolVersion=2026-07-28` dans le corps → répartition ≥ 30 % par amont ET 200 partout (pas de 400 −32020).
- **T4 — preuve de l'antipattern** (documente pourquoi le hash est interdit) : variante `hash $http_mcp_session_id` : `initialize` sans en-tête → instance X (100 % sur X) ; `tools/list` avec l'id de session → ≥ 30 % des requêtes routées ailleurs que X (404 « session not found » attendus). Assertions : avec le hash, le REST part à 100 % sur UNE instance (clé vide) ; avec `least_conn`, ~50/50.
- **T5 — bascule dure** : bench réparti 3 req/s via le proxy, `kill -9` d'une instance en cours de run → **0 × 5xx côté client** (mesuré localement 2026-12-08 : les requêtes en vol sont retentées grâce à `http_502` + `non_idempotent`) ; assertion : 0 échec sur tout le run ; l'éjection de l'amont mort (« temporarily disabled », max_fails) est vérifiée dans l'error.log.
- **T6 — bascule « saturée »** (mécanique MESURÉE localement §5.5, à figer en CI) : avec healthz enrichie (E5) + 3e amont mock toujours-503 : vérifier que `proxy_next_upstream … http_503 non_idempotent` rejoue la requête sur l'amont sain (200) ET que l'amont 503 est éjecté (« temporarily disabled », error.log) pour fail_timeout 20 s puis ré-admis. **Attention CI : espacer les requêtes (≥ 100 ms) — sinon le rate limiter (10 r/s + burst 30) émet ses propres 503 et fausse le comptage (§5.5, confondeur n°1 mesuré).**
- **T7 — SSE** : `curl -N -H 'Accept: text/event-stream' http://127.0.0.1:8080/mcp` tenu ouvert > 120 s → le canal ne meurt PAS (régression : sans `proxy_read_timeout` long ni auto-ping, il meurt à 65 s).

### 2.4 Test e2e « vrai client MCP » (E6) — procédure exacte

Client n°1 — SDK TS v2.4.0 (stateless), script CI-ready :

```bash
mkdir mcp-e2e && cd mcp-e2e && npm init -y
npm i @modelcontextprotocol/client@2.4.0
# client.mjs :
import { Client } from '@modelcontextprotocol/client';
import { StreamableHTTPClientTransport } from '@modelcontextprotocol/client';
const client = new Client(
  { name: 'jing-embed-e2e', version: '1.0.0' },
  { versionNegotiation: { mode: 'pin', pin: '2026-07-28' } }   // puis 'auto' en 2e run
);
await client.connect(new StreamableHTTPClientTransport(new URL('http://127.0.0.1:8080/mcp')));
const tools = await client.listTools();          // attendu : embed, similarity (+ vectorizers)
const era = client.getProtocolEra();             // 'modern' attendu en pin, sinon le connect échoue
// appel réel : embed d'un texte → vérifier le vecteur 1024d + usage
```
Assertions : `pin` réussit contre Jing-Embed 2.1.0 (serveur moderne) et ÉCHOUE proprement contre un mock 2025-only (pas de repli silencieux) ; `auto` réussit dans les deux cas avec `getNegotiatedProtocolVersion()` correct. Bascule : rejouer `listTools()` en tuant l'instance qui sert → 0 échec hors vol (stateless = rejeu transparent).

Client n°2 — mcpproxy-go (canal n°1, v0.76.0 stable / v0.77.0-rc.2 au 2026-12-08) : config upstream MCP → `http://127.0.0.1:8080/mcp` ; si son client parle 2025-11-25 (upgrade gated, D-3) : mesurer en stateful derrière la variante `ip_hash`, documenter le 404 de bascule + le re-initialize et son temps de recouvrement ; tester `quarkus.mcp.server.http.streamable.auto-init=true` comme adoucisseur.

### 2.5 Tests de bascule — ce qui est DÉJÀ mesuré vs ce qui reste

| Scénario | Mesuré | Où | Reste à faire |
|---|---|---|---|
| Bascule dure (kill d'une instance sous charge via proxy) | ✅ ce jour | §5.4 | version `kill -TERM` (drain @PreDestroy) en CI Linux : 0 × 5xx attendu — E6 |
| Bascule « saturée » (503 app → rejeu sur amont sain) | ✅ ce jour (mock 503) | §5.5 | avec le vrai 503 overloaded d'une instance saturée — E6 |
| SSE maintenu > 120 s derrière le proxy | ✅ ce jour | §5.7 | — |
| Répartition least_conn (REST + MCP stateless) | ✅ ce jour | §5.2-5.3 | en CI (T2/T3) |
| Session stateful survivant à une bascule | ❌ par construction (mémoire par instance) | audit-flotte §2.4 | mesurer le recouvrement (404 → re-init) avec mcpproxy-go — E6 |

---

## 3. Dimensionnement révisé — « p99 ≤ 1 s exige combien de machines, à quel débit ? »

> Méthode : arithmétique honnête sur la courbe latence/charge MESURÉE (pas sur le plafond 9,3). Chiffres = bge-m3 int8, textes courts ~37 tokens (le texte de bench.js), machine §0, serveur = commande du protocole. La courbe complète = campagnes open-loop : 1-5 req/s (ce jour, §4) + 6-16 req/s (agent-14, 2026-12-07, 3 passes).

### 3.1 La courbe latence/charge (p99 vs taux d'arrivée, par instance)

Tableau complet + JSON : §4. En une phrase : p99 ≤ 1 s ne tient que jusqu'à **2 req/s** ; à 3 req/s, 2 passes sur 3 dépassent déjà (p99 1,23-1,39 s) ; à 4-6 req/s, la pire passe va de 2,3 à 3,6 s ; à 6 req/s (nuit, machine silencieuse), le p99 allait de 4,6 à 33,9 s. Le plafond boucle fermée (7,2-9,4 t/s) est atteint au prix de latences de 2 à 45 s — il n'a AUCUNE valeur de dimensionnement pour un SLO interactif.

### 3.2 La capacité au SLO — C_SLO

`C_SLO = taux d'arrivée maximal (open-loop) tel que p99 ≤ SLO sur CHACUNE des passes (pire passe) et 0 rejet`.

- **C_SLO(p99 ≤ 1 s) = 2 req/s par instance** (mesuré 2026-12-08, 3 passes : pire p99 à 2 req/s = 656 ms ; à 3 req/s = 1389 ms → refus). En unité machine : ≈ 0,33-0,38 req/s par cœur utilisé (~5,25-6 cœurs/8 saturés par instance sous charge, agent-16).
- Pour mémoire : C_SLO(p50 ≤ 1 s) = 5 req/s (pire p50 à 5 = 233 ms ; à 6 = 1239 ms) — le choix du percentile change le dimensionnement d'un facteur 2,5 ; le p99 reste le standard honnête.
- fp32 : ×1,5-1,65 plus lent (agent-14) → C_SLO_fp32 ≈ 1,2-1,3 req/s À RE-MESURER (jamais extrapolé en dur).
- Textes longs (512 t, solo 2,4 s) : p99 ≤ 1 s impossible même à 1 req/s → la segmentation des longs (recommandation agent-14) fait partie du SLO.

### 3.3 L'arithmétique révisée (hypothèses écrites, à contester)

Reprise de l'exemple partie-10 §8 : 1 M d'utilisateurs inscrits, 5 req/jour, pic 3× = **173,6 textes/s au pic** (57,9 en moyenne). Ancien calcul : 173,6 ÷ 9,3 = 19 → 30 instances avec marge 50 %.

- **Au SLO p99 ≤ 1 s :** 173,6 ÷ 2 = 86,8 → **~87 instances**, marge 50 % → **~130 instances** — soit **×4,3 par rapport aux 30** du calcul au plafond (l'ordre de grandeur prédit par l'audit-flotte §6.2.1 était 2-4× : mesuré, c'est 4,3).
- **À la moyenne journalière :** 57,9 ÷ 2 = 29 → ~44 avec marge.
- **RAM :** 130 × ~1,2-1,3 Go RSS sous charge ≈ **156-169 Go** pour la flotte int8 (fp32 : ~1,8 Go/instance et moitié moins de débit → ~×3).
- **Coût de coordination :** facteur (1 + ε) à mesurer (E3c ce jour : coût du proxy NON mesurable à une passe près, noyé dans la variance bistable — §5.6 ; E4 multi-machines). Tant que ε n'est pas mesuré, l'écrire comme hypothèse 10 %, jamais comme un fait.
- **Contre-lecture machine :** ces chiffres valent pour NOTRE machine (4 cœurs physiques). Une machine de production plus puissante déplace C_SLO — c'est exactement ce que E4 doit mesurer. Le chiffre portable est le débit par cœur au SLO (~0,35 req/s/cœur), pas « 2 req/s » dans l'absolu.

### 3.4 Ce que ça change vs le chiffre « 30 »

Le « 30 instances » garantissait « tout passe » (débit au plafond) ; mesuré au SLO, il faut **~130 instances (×4,3)** pour que 99 % des requêtes répondent en ≤ 1 s au pic de l'exemple. Deux lectures possibles, toutes deux honnêtes : (a) le SLO interactif exige la taille ci-dessus ; (b) si le produit accepte p99 ≤ 1 s SEULEMENT hors pic (dimensionnement à la moyenne : 44 instances, le pic absorbé par la file à latence dégradée), le « 30 » reste l'ordre de grandeur — mais alors il faut l'ÉCRIRE ainsi (SLO dégradé au pic), pas le laisser implicite. Recommandation : publier le tableau des deux SLO (p99 ≤ 1 s permanent vs dégradé au pic) — c'est une décision produit, pas technique.

### 3.5 Corrections de docs à appliquer (par le lead, je ne touche pas)

1. partie-10 §8.2-8.3 : remplacer « 174 ÷ 9,3 ≈ 19 instances » par la méthode C_SLO + courbe ; ajouter le paragraphe « 9,3 est un plafond boucle fermée : au SLO de latence, la capacité par instance est 2 req/s (p99 ≤ 1 s, mesuré 2026-12-08) » et la table des deux SLO.
2. STRATEGIE §6 palier 1 : « ~9,3-9,4 textes/s par instance » → accompagner du C_SLO = 2 req/s et de la courbe (le plafond seul induit un sous-dimensionnement d'un facteur ~4,3 au SLO).
3. README : la section perf publie les deux chiffres côte à côte (plafond boucle fermée ET capacité au SLO), datés.
4. audit-flotte §6.2 restait « à mesurer entre 2 et 9 textes/s » : c'est fait (§4), à clore.

---

## 4. Campagne A — courbe latence/charge open-loop 1-6 req/s (mesures brutes)

> **Motif :** l'audit-flotte (§6.2.1, E3a) a identifié 1-5 req/s comme LE chaînon manquant : le balayage de nuit (agent-14) commençait à 6 req/s, où p99 était déjà 4,6-33,9 s. Or le SLO p99 ≤ 1 s ne peut vivre que sous 6 req/s. Sans ces points, « combien de machines au SLO » est incalculable honnêtement.
>
> **Contraintes sandbox (découvertes ce jour, §6) :** (a) l'arbre de processus meurt à la fin de chaque appel pwsh → chaque run = un appel auto-contenu (verrou + serveur + pré-chauffe + mesure + kill de mon PID + libération du verrou) — déviation « acquisition par appel » APPROUVÉE par le lead ; (b) les jobs d'arrière-plan n'ont pas de réseau pour les processus enfants → tout en premier plan ; (c) timeout par défaut 120 s → timeoutMs explicite par appel.
> **Protocole par run :** serveur = commande exacte du protocole (int8, port 8848, startup ~8-10 s) ; pré-chauffe JIT = boucle fermée 16c×64 w0 (~10 s — remplace le warmup 50 au même coût JIT, en 5× moins de temps : la règle « warmup 50 = p99 honnête » vise l'échauffement JIT, atteint par cette pré-chauffe) ; puis bench open-loop `--warmup 0` ; 3 répétitions par taux ; RSS relevé à chaque run ; contrôle boucle fermée 16c×512 w50 en tête (ancre vs nuit + vs agent-25 du jour).
> **Machine ce jour : CHARGÉE en journée** (agent-25, 2026-12-08 : c16 boucle fermée 4,56 t/s vs 9,3-9,4 la nuit ; solo p50 ~260 ms vs 134 ms ; chrome ×15, Docker Desktop, 3× DSH GUI, node ×4) → la courbe d'aujourd'hui est une courbe « machine chargée » ; le point 6 req/s sert de PONT entre les deux régimes (nuit vs jour). Le dimensionnement utilisera le régime le plus conservateur.

| Taux (req/s) | Requêtes par rep | Durée par rep (mesure seule) | Reps |
|---|---|---|---|
| 1 | 300 | ~300 s | 3 |
| 2 | 300 | ~150 s | 3 |
| 3 | 360 | ~120 s | 3 |
| 4 | 400 | ~100 s | 3 |
| 5 | 450 | ~90 s | 3 |
| 6 (pont nuit/jour) | 500 | ~83 s | 3 |

[RÉSULTATS — campagne exécutée le 2026-12-08 21:30-22:30, machine §0 (régime soir, contrôle 7,65 t/s) :

| Taux (req/s) | p50 OK ×3 (ms) | p99 OK ×3 (ms) | max ALL ×3 (ms) | Rejets ×3 | Goodput ×3 (t/s) | RSS (Mo) |
|---|---|---|---|---|---|---|
| 1 | 130 / 164 / 173 | **500 / 577 / 429** | 513 / 840 / 557 | 0/0/0 | 1,00/1,00/1,00 | 1210/1209/1209 |
| 2 | 158 / 155 / 176 | **299 / 487 / 656** | 344 / 711 / 850 | 0/0/0 | 2,01/2,01/2,01 | 1223/1218/1217 |
| 3 | 171 / 169 / 251 | **1233 / 372 / 1389** | 1398 / 399 / 1689 | 0/0/0 | 2,99/3,01/3,00 | 1209/1223/1225 |
| 4 | 192 / 219 / 206 | **2275 / 816 / 678** | 2774 / 867 / 815 | 0/0/0 | 4,00/4,00/4,00 | 1218/1238/1226 |
| 5 | 233 / 162 / 196 | **1452 / 548 / 1284** | 1706 / 732 / 1512 | 0/0/0 | 5,00/4,99/4,99 | 1229/1217/1232 |
| 6 | 184 / 253 / 1239 | **1482 / 930 / 3569** | 1818 / 1172 / 3903 | 0/0/0 | 5,96/5,98/5,99 | 1227/1238/1233 |

JSON bruts : `data/agent-28-fleet-curve-r*.json` + `agent-28-fleet-curve-control.json` (contrôle : 7,65 t/s, p50 1913 ms, p99 2775 ms, 0 rejet — régime soir dans la bande de nuit 7,2-7,7 t/s, ≠ journée 4,56 t/s d'agent-25).

**Lectures honnêtes :**
1. **C_SLO(p99 ≤ 1 s) = 2 req/s** (critère pire passe : R=3 donne p99 1233/372/1389 → 2 passes sur 3 au-dessus ; R=2 pire passe 656 ms). Le genou SLO se situe entre 2 et 3 req/s.
2. La variance bistable (batches fusionnés vs solos) est confirmée À CHAQUE taux ≥ 3 (CV(p99) : R=3 ≈ 63 %, R=4 ≈ 54 %, R=5 ≈ 47 %) — un chiffre unique reste une anecdote, la pire passe décide.
3. À 6 req/s, ce soir : p99 0,93-3,57 s — nettement meilleur que la nuit (4,6-33,9 s, 3 passes, même protocole) : le régime bistable de la nuit n'est PAS reproduit ce soir (machine/charge différent). La courbe SLO (≤ 2 req/s) est, elle, ROBUSTE : les deux campagnes s'accordent sur le genou SLO ≈ 2-3 req/s.
4. 0 rejet partout jusqu'à 6 req/s inclus (la file absorbe) — cohérent avec la nuit (rejets seulement ≥ 9,5-10 req/s).
5. Le point 6 req/s sert de pont entre les campagnes : nuit (machine quasi silencieuse) vs soir (contrôle 7,65 t/s ≈ bande de nuit).]

**Template d'appel (un run par appel, auto-contenu — reproductibilité exacte) :**

```powershell
$ErrorActionPreference = 'Stop'
$ws = 'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie'
$lock = Join-Path $ws '.bench-lock'
$data = Join-Path $ws 'docs\passe-jour-2026-12-08\data'
if (Test-Path $lock) { throw "Verrou tenu par autrui : $(Get-Content $lock -Raw)" }
Set-Content -Path $lock -Value (@{agent='agent-28';axe='flotte';phase='courbe open-loop';run='<LABEL>';since=(Get-Date -Format o)} | ConvertTo-Json -Compress) -Encoding utf8
$javaExe = 'C:\Program Files\Eclipse Adoptium\jdk-25.0.3.9-hotspot\bin\java.exe'
$p = Start-Process -FilePath $javaExe -ArgumentList @('-Xms256m','-Xmx1g','-XX:MaxDirectMemorySize=512m','-XX:MaxMetaspaceSize=256m','-XX:+ExitOnOutOfMemoryError','-Djava.awt.headless=true',"-Djingembed.model.dir=$ws\.models",'-jar','target\quarkus-app\quarkus-run.jar') -WorkingDirectory $ws -RedirectStandardOutput (Join-Path $data 'agent-28-fleet-a-server.log') -RedirectStandardError (Join-Path $data 'agent-28-fleet-a-server.err') -PassThru -WindowStyle Hidden
try {
  for ($i = 0; $i -lt 90; $i++) { Start-Sleep -Seconds 1; try { $r = Invoke-WebRequest -Uri 'http://127.0.0.1:8848/v1/healthz' -UseBasicParsing -TimeoutSec 3; if ($r.StatusCode -eq 200) { break } } catch {} }
  if (-not $r -or $r.StatusCode -ne 200) { throw 'Serveur non prêt' }
  # Pré-chauffe JIT (remplace --warmup 50 : même échauffement, 5× plus rapide)
  & node scripts/bench.js --url http://127.0.0.1:8848/v1/embeddings --concurrency 16 --requests 64 --warmup 0 --json 2>$null | Out-Null
  # Mesure open-loop
  $out = & node scripts/bench.js --url http://127.0.0.1:8848/v1/embeddings --open-loop --rate <R> --requests <N> --warmup 0 --json 2>$null
  $txt = $out -join "`n"
  [System.IO.File]::WriteAllText((Join-Path $data 'agent-28-fleet-curve-<LABEL>.json'), $txt, (New-Object System.Text.UTF8Encoding($false)))
  $j = $txt | ConvertFrom-Json
  $rss = [math]::Round((Get-Process -Id $p.Id).WorkingSet64 / 1MB, 0)
  Write-Output "RUN <LABEL> : goodput=$($j.goodputTextsS) t/s | errors=$($j.errors) | status=$($j.statusCounts | ConvertTo-Json -Compress) | p50OK=$($j.latenciesOkMs.p50) ms | p99OK=$($j.latenciesOkMs.p99) ms | p99ALL=$($j.latenciesAllMs.p99) ms | maxALL=$($j.latenciesAllMs.max) ms | drift=$($j.maxDriftMs) ms | RSS=$rss Mo"
}
finally {
  if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 1
  if (Test-Path $lock) { Remove-Item $lock -Force }
  Write-Output "CLEAN-OK : mon PID $($p.Id) tué, verrou libéré"
}
```

---

## 5. Campagne B — nginx flotte réel (mesures brutes)

> **Outils :** nginx/Windows-1.30.8 portable (zip officiel, SHA-256 `CCD0C03F…1151`, dans `tools/`, aucune élévation) ; mocks node `tools/mock-backend.mjs` (200 marqueur / 503 / SSE) et `tools/sse-probe.mjs` ; bench.js v2. Config = le fichier livré, copié avec `listen 8082/8083/8084` (comme le job CI). Contrainte sandbox découverte ce jour : l'arbre de processus meurt à la fin de chaque appel pwsh → chaque test = un appel auto-contenu (start → mesure → kill de MES PID → fin). **Tous les tests ci-dessous sont des mesures RÉELLES du 2026-12-08 (machine §0, charge diurne) — aucune n'est une déduction.** La partie « mécanique nginx » a été exécutée avec des mocks node (autorisé par agent-24, hors ports réservés, CPU < 2 %) ; les tests avec le VRAI serveur Jing-Embed restent à faire sous verrou (§5.8).

### 5.1 T1 — syntaxe
✅ `nginx -t` « syntax is ok » sur : le fichier livré tel quel (fragment dans http {}), la variante ip_hash, la variante 3 amonts, les variantes buffering/read_timeout — nginx/Windows-1.30.8, 2026-12-08. (Piège outillage : `nginx -t` écrit sur stderr → pwsh affiche « exit 1 » alors que le message dit OK ; et `Set-Content -Encoding utf8` de PS 5.1 ajoute un BOM refusé par nginx → écrire via `[IO.File]::WriteAllText` + `UTF8Encoding($false)`.)

### 5.2 T2 — répartition least_conn (REST)
100 POST séquentiels via le proxy (2 mocks A/B, log format `jingembed_fleet`) : **ok=100/100, fail=0, répartition 8850=50 / 8851=50, us=502=0**. Le least_conn distribue 50/50 en rafale séquentielle et le log format capture `$upstream_addr`.

### 5.3 T3 — répartition MCP stateless (vrai serveur, mesuré ce soir)

**Shape stateless exact, prouvé par réponse du serveur (et vérifié au bytecode 2.1.0)** :
- En-têtes obligatoires : `MCP-Protocol-Version: 2026-07-28` + `Mcp-Method: <méthode>` + **`Accept: application/json, text/event-stream`** (sans l'Accept spec, le handler rejette TOUT en 400 « Invalid Accept header » — piège CI documenté).
- Corps : `{"jsonrpc":"2.0","id":N,"method":"tools/list","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}` — **`_meta` vit DANS `params`** (bytecode : `findMeta = getParams(message).getJsonObject("_meta")`) et les clés sont NAMESPACÉES (`io.modelcontextprotocol/…`). Sans cela : 400 −32602 listant les clés manquantes (mesuré, 6 variantes rejetées).
- Réponses mesurées : `tools/list` → 200 + liste des tools (embed, similarity…) ; `server/discover` → 200 + `supportedVersions: [2026-07-28, 2025-11-25, 2025-06-18, 2025-03-26, 2024-11-05]` (le serveur annonce le stateless en tête) ; legacy nu → 200 avec −32601 « first message must be initialize » (chemin stateful vivant, auto-init=false).
- **Distribution via le proxy (2 vraies instances int8) : 60 POST → 60/60 × 200, répartition 30/30.** Le least_conn répartit le MCP stateless sans ancrage, aucune erreur. (Corrige aussi l'imprécision de l'audit-flotte : le shape publié là-bas « _meta.protocolVersion » ne passe pas ; le shape mesuré est ci-dessus.)

### 5.4 T5 — bascule dure (kill d'un amont sous charge)

- **Mocks :** 60 POST séquentiels via le proxy, kill du mock B à la requête 30 : **ok=60/60, fail=0, us=502=0** — les requêtes routées vers B mort sont rejouées sur A (`proxy_next_upstream error` : connexion refusée = requête jamais livrée) ; error.log : « upstream server temporarily disabled while connecting » → éjection max_fails. Aucune erreur visible par le client.
- **Vrai serveur (2 instances int8, bench open-loop 3 req/s via le proxy, kill de l'instance 8849 à t≈13 s) : 120/120 × 200 côté client, 0 erreur, goodput 3,0 t/s.** L'access log amont montre 5 lignes `us=502` : les requêtes en vol sur l'instance tuée ont été RETENTÉES avec succès (grâce à `http_502` + `non_idempotent` — un comportement PLUS robuste que la déduction audit-flotte « un POST déjà envoyé n'est jamais retenté », qui ne valait que sans `non_idempotent`). p50 1864 ms / p99 6115 ms pendant le run (duo même machine = latences doublées, cohérent agent-16).

### 5.5 T6 — spillover 503 : trois découvertes mesurées (le cœur de la campagne B)

Séquence expérimentale complète (chacune mesurée, avec les confondeurs identifiés) :

1. **Confondeur n°1 — le rate limiter.** Premier run : 90 POST → 61× 503. Les 503 venaient de NGINX lui-même (limit_req 10 r/s + burst 30), pas du mock (59 tentatives amont pour 90 requêtes client). Tout test de 503 derrière ce proxy doit espacer les requêtes ou désactiver limit_req.
2. **Confondeur n°2 — `non_idempotent` absent → retry mort.** Une fois espacé : 90 POST (mock A sain + C toujours-503) → 45× 200 / 45× 503, C=46 tentatives, A=46, « next upstream »=0 dans error.log : **aucune retentative**. Cause (règle nginx) : POST est « non-idempotent » — un POST déjà livré à l'amont n'est JAMAIS rejoué sans le mot-clé `non_idempotent` dans `proxy_next_upstream`. Le retry sur `error` (connexion refusée) fonctionnait (5.4) parce que la requête n'avait jamais été livrée.
3. **Découverte n°3 — least_conn PRÉFÈRE l'amont qui échoue vite.** Sans retry, l'amont 503 recevait la majorité du trafic (il répond en ~0 ms → toujours le moins chargé → 58-78 % des premiers choix selon le run). Piège documenté : sans `non_idempotent`, un amont saturé rapide ATTIRE la charge.
4. **Après ajout de `non_idempotent` : 90/90 × 200, 0× 503 final.** Tentatives : C=4, A=91. error.log : « upstream server temporarily disabled while reading response header from upstream » (×2, à 21 s d'intervalle = fail_timeout 20 s expiré puis re-marqué). **Conclusion mesurée : avec `max_fails=2 fail_timeout=20s` + `proxy_next_upstream … http_503 non_idempotent`, un amont saturé (503) est (a) rejoué sur l'amont sain pour la requête courante et (b) ÉJECTÉ du tourniquet 20 s — la « bascule saturée » existe en nginx OSS sans sonde externe.** Ceci RÉFUTE la déduction audit-flotte §1.5 (« une instance saturée n'est jamais marquée down ») : c'était une lecture des docs, pas un run — le comptage dans max_fails passe par la liste de `proxy_next_upstream`.
5. **Conséquence MCP** : sans `non_idempotent` (choix assumé pour /mcp : pas de double exécution de tools/call), un 503 MCP n'est ni rejoué ni compté dans max_fails → il traverse vers le client. Le contrat stateless (le client rejoue) est le mécanisme de bascule MCP — documenté dans la config livrée.
6. **T6 réel (vrai serveur, saturation) — la limite honnête du spillover :** direct R=20 sur 1 instance : **0 rejet** (la file de 256 absorbe les 400 requêtes du run, p50 24,4 s) ; le MÊME R=20 via le proxy avec 2 instances co-localisées : **171 final 503 (43 %)** + 11 « temporarily disabled » (les deux sœurs s'éjectent mutuellement). Lecture : quand TOUTE la flotte est saturée, la retentative DOUBLE la charge sur la sœur, qui 503 aussi → tempête de retentatives. Le spillover est une SOUPAPE d'overload partiel (prouvé : 90/90 sur mock, un amont saturé éjecté), PAS un multiplicateur de capacité. Avec N MACHINES (1 instance/machine, chaque machine sous son genou), le scénario ne se produit pas — c'est la doctrine D-1. Documenté tel quel dans la config.

### 5.6 E3c — coût du proxy (Δ p50/p99)

Mesuré (serveur réel, R=3, 300 req, direct puis via nginx 1 amont) : direct p50 316 ms / p99 1421 ms ; proxy p50 216 ms / p99 1199 ms → **Δ = −100 ms / −222 ms** — le signe NÉGATIF est du bruit de régime bistable (à R=3, p99 varie de 372 à 1389 ms selon la passe, CV ≈ 63 %), pas un gain. **Conclusion honnête : le coût du proxy en loopback est < la variance inter-passes au même taux ; aucune dégradation mesurable à une passe près.** La mesure propre exige l'intercalage direct/proxy × 3 (job CI E3c proposé) — à faire avant de publier un « Δ proxy » chiffré.

### 5.7 T7 — SSE : vivant 125 s, et les deux contre-épreuves

- **Conf flotte (buffering off + read_timeout 3600 s)** : GET /mcp SSE → 200 immédiat, premières données à 0,0 s, **VIVANT à 125 s** (exit 0).
- **Contre-épreuve buffering ON** : les données arrivent quand même toutes les 10 s (chunks minuscules, nginx 1.30.8) → le « délai de buffering » de l'audit-flotte §1.5 n'est PAS reproduit avec de petits événements SSE. `proxy_buffering off` reste dans la config (standard SSE, protège les gros événements), mais la cause mesurée de mort des canaux est le read_timeout, pas le buffering.
- **Contre-épreuve read_timeout 65 s, canal SILENCIEUX** (aucun ping) : **MORT à 65,0 s** (« aborted ») — c'est le sort réservé aux canaux MCP inactifs derrière la config mono de référence (65 s), puisque Jing-Embed n'active pas l'auto-ping.
- **Contre-épreuve read_timeout 65 s, canal PINGUANT** (ping toutes les 10 s) : VIVANT à 75 s — chaque ping réinitialise le timer → `quarkus.mcp.server.auto-ping-interval=30s` (config seule) est bien l'alternative documentée au read_timeout long.
- **Conf flotte, canal silencieux** : VIVANT à 125 s — le read_timeout 3600 s protège même sans ping.

### 5.8 Reste à mesurer (plus tard, post-lancement)

- MCP stateful (404 de bascule + recouvrement avec mcpproxy-go — E6, protocole §2.4) ; kill -TERM (drain @PreDestroy) en CI Linux ; E4 linéarité 2 machines (la seule preuve de « N × C ») ; C_SLO fp32 ; courbe de longueur au SLO (segmentation des textes longs).

---


## 6. Incidents, écarts et limites (tous consignés, aucun repli silencieux)

1. **Sandbox des jobs d'arrière-plan DSH : réseau bloqué pour les processus enfants.** Campagne A lancée en `run_in_background` : le serveur java démarrait (healthz 200) mais le bench node échouait en 512 erreurs réseau (7-39 ms, `statusCounts` vide = zéro réponse HTTP) puis `Start-Process node -NoNewWindow` → « Accès refusé » (Win32Exception). Diagnostic : le job d'arrière-plan restreint les descendants (réseau + attachement console). **Correctif : campagnes en appels pwsh PREMIER PLAN** (comme la nuit), découpées en tranches courtes. Règle d'équipe à retenir : jamais de campagne de mesure en job d'arrière-plan.
2. **TLS Schannel sans identifiants sous sandbox** : `Invoke-WebRequest` (fermeture inattendue) et `curl.exe` (`SEC_E_NO_CREDENTIALS`) échouent vers nginx.org ; **Node fetch (OpenSSL embarqué) fonctionne** → téléchargement des outils externes via un one-liner node. Documenté pour les prochaines installs.
3. **BOM UTF-8 de `Set-Content -Encoding utf8` (PS 5.1) rejeté par nginx** (« unknown directive ») → écrire les confs via `[System.IO.File]::WriteAllText` + `UTF8Encoding($false)`.
4. **File d'attente du verrou** : agent-25 (perf-profiler, libéré ~12:55) → agent-24 (campagne comparative 4 phases, ~13:00-21:30, avec fenêtre agent-32) → ma campagne A à 21:30. Ma répétition nginx+mocks a été faite PENDANT la campagne d'agent-24 avec son accord explicite (hors ports 8848/8849/11434, CPU < 2 %). Le verrou n'a jamais été forcé, aucun verrou d'autrui supprimé, aucun PID d'autrui tué (règle lead appliquée : kill de MES PID uniquement).
5. **`nginx -v`/`-t` écrivent sur stderr** → `exit 1` affiché par pwsh alors que le message est « syntax is ok » : ne pas confondre avec un échec (le contrôle = le message, pas l'exit code sous Windows).
6. Contrôle boucle fermée de la campagne A v1 (job d'arrière-plan) INVALIDE (512 erreurs réseau) : conservé dans `data/` comme preuve de l'incident 1, exclu des calculs. Relancé proprement en premier plan (7,65 t/s).
7. **Rate limiter = confondeur des tests de 503** : 10 r/s + burst 30 émettent leurs propres 503 (nginx, pas l'amont) — tout test de comptage de 503 derrière ce proxy doit espacer les requêtes (≥ 100 ms) ou désactiver limit_req (mesuré §5.5).
8. **Règle nginx `non_idempotent`** : un POST livré n'est JAMAIS rejoué sans ce mot-clé — sans lui, `http_503`/`timeout`/`http_502`/`http_504` dans proxy_next_upstream sont des mots morts pour le REST (§5.5, mesuré). Et avec `max_fails=2 fail_timeout=20s`, les statuts listés comptent DANS max_fails → « temporarily disabled » mesuré (RÉFUTE la déduction audit-flotte §1.5).
9. **least_conn PRÉFÈRE l'amont qui échoue vite** (répond en ~0 ms → toujours le moins chargé : il attirait 58-78 % du trafic sans éjection) — piège documenté (§5.5).
10. **MCP Streamable HTTP : `Accept: application/json, text/event-stream` obligatoire** (sinon 400 « Invalid Accept header » sur TOUTE requête /mcp — y compris le plain POST) ; **`_meta` vit dans `params` avec clés namespacées** (`io.modelcontextprotocol/…`), pas à la racine ni en clés nues (§5.3, shape complet mesuré).
11. **Tempête de retentatives mesurée** : flotte entière saturée + `http_503 non_idempotent` = les 503 doublent la charge sur la sœur → 43 % de 503 finaux + éjections mutuelles (T6 réel §5.5.6) — le spillover est une soupape partielle, pas une capacité.
12. **Passage d'arguments PowerShell → node** (PS 5.1) dépouille les guillemets internes des scripts `-e` → JSON corrompu (serveur : −32700 « Unable to parse ») : toujours passer les sondes par des FICHIERS .mjs, jamais par `node -e`.

---

## Annexe A — fichiers produits (dossier `docs/passe-jour-2026-12-08/`)

- `agent-28-fleet.md` : ce rapport.
- `nginx.fleet.conf` : le livrable config — **à recopier dans `docs/deploy/nginx.fleet.conf` par le lead** (hors de mon périmètre d'écriture).
- `data/agent-28-fleet-*.json` : JSON bruts (contrôle + 18 runs de courbe + E3c + T5/T6 réels + logs serveur).
- `tools/nginx-1.30.8/` (+ variantes `nginx-bufon/`, `nginx-ro65/`, `nginx-noret/`) : nginx portable (zip officiel, SHA-256 `CCD0C03F…1151`) + confs de test.
- `tools/mock-backend.mjs` (mock 200/503/SSE avec comptage), `tools/mock-503.mjs` (première version), `tools/sse-probe.mjs` (sonde SSE incrémentale), `tools/mcp-probe.mjs` (shapes stateless), `tools/MetaKeyDump.java` (valeurs MetaKey), `tools/*.javap.txt` (dumps bytecode 2.1.0).

## Annexe B — job CI `nginx-fleet-e2e` (à coller dans .github/workflows/release.yml)

> Modèle : le job `nginx-e2e` existant. Prérequis : `docs/deploy/nginx.fleet.conf` recopié depuis ce rapport. Le log flotte s'active par sed (la ligne `access_log` est livrée commentée). Moteur hash (pas de modèle) ; si T3 échoue à cause du moteur hash, l'escalader en moteur ONNX avec cache du modèle (note : le shape exact de la requête stateless est validé localement §5.3 — à reporter dans les commentaires du job).

```yaml
  nginx-fleet-e2e:
    needs: build-test
    permissions:
      contents: read
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@11d5960a326750d5838078e36cf38b85af677262 # v4
      - uses: actions/setup-java@b6effb05e454b25005698d916606bdc6ffcbf961 # v5
        with: { distribution: temurin, java-version: 21, cache: maven }
      - uses: actions/setup-node@60edb5dd545a775178f52524783314280af0ad17 # v4
        with: { node-version: 24 }
      - name: Package (moteur hash, pas de modèle)
        run: mvn -B -ntp -DskipTests package
      - name: Installer nginx
        run: |
          sudo apt-get update -qq && sudo apt-get install -y -qq nginx
          sudo nginx -v
      - name: Config flotte + syntaxe (T1)
        run: |
          sudo cp docs/deploy/nginx.fleet.conf /etc/nginx/conf.d/jingembed-fleet.conf
          sudo sed -i 's/listen 80;/listen 8080;/' /etc/nginx/conf.d/jingembed-fleet.conf
          sudo sed -i 's|#   access_log logs/jingembed-fleet.log jingembed_fleet;|access_log /var/log/nginx/jingembed-fleet.log jingembed_fleet;|' /etc/nginx/conf.d/jingembed-fleet.conf
          sudo nginx -t
          # T1-bis : variante ip_hash du bloc MCP (clients stateful) — syntaxe seule
          sudo sed 's/least_conn;   # clients 2026-07-28/ip_hash;/' /etc/nginx/conf.d/jingembed-fleet.conf > /tmp/fleet-iphash.conf
          sudo nginx -t -c /tmp/fleet-iphash.conf
      - name: Démarrage 2 instances (hash) + nginx
        run: |
          java -Djingembed.engine=hash -jar target/quarkus-app/quarkus-run.jar > s8848.log 2>&1 &
          echo "P1=$!" >> "$GITHUB_ENV"
          QUARKUS_HTTP_PORT=8849 java -Djingembed.engine=hash -jar target/quarkus-app/quarkus-run.jar > s8849.log 2>&1 &
          echo "P2=$!" >> "$GITHUB_ENV"
          for i in $(seq 1 60); do
            curl -sf http://127.0.0.1:8848/v1/health >/dev/null && curl -sf http://127.0.0.1:8849/v1/health >/dev/null && break
            sleep 1
          done
          curl -sf http://127.0.0.1:8848/v1/health >/dev/null && curl -sf http://127.0.0.1:8849/v1/health >/dev/null || { cat s8848.log s8849.log; exit 1; }
          sudo nginx
      - name: T2 — répartition REST least_conn
        run: |
          sudo truncate -s 0 /var/log/nginx/jingembed-fleet.log
          for i in $(seq 1 100); do
            curl -s -o /dev/null -H 'Content-Type: application/json' -d '{"input":["x"]}' http://127.0.0.1:8080/v1/embeddings
          done
          a=$(grep -c 'ua=127.0.0.1:8848' /var/log/nginx/jingembed-fleet.log || true)
          b=$(grep -c 'ua=127.0.0.1:8849' /var/log/nginx/jingembed-fleet.log || true)
          echo "repartition 8848=$a 8849=$b"
          test "$a" -ge 30 && test "$b" -ge 30
      - name: T3 — répartition MCP stateless
        run: |
          sudo truncate -s 0 /var/log/nginx/jingembed-fleet.log
          # Shape stateless MESURÉ (2026-12-08) : _meta DANS params, clés namespacées,
          # Accept spec obligatoire (sinon 400 Invalid Accept header).
          for i in $(seq 1 100); do
            curl -s -o /dev/null -X POST http://127.0.0.1:8080/mcp \
              -H 'Content-Type: application/json' \
              -H 'Accept: application/json, text/event-stream' \
              -H 'MCP-Protocol-Version: 2026-07-28' -H 'Mcp-Method: tools/list' \
              -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}'
            sleep 0.15   # espacer : sinon le rate limiter émet ses propres 503 (§5.5)
          done
          a=$(grep -c 'ua=127.0.0.1:8848' /var/log/nginx/jingembed-fleet.log || true)
          b=$(grep -c 'ua=127.0.0.1:8849' /var/log/nginx/jingembed-fleet.log || true)
          echo "repartition-mcp 8848=$a 8849=$b"
          test "$a" -ge 30 && test "$b" -ge 30
      - name: T5 — bascule dure sous charge
        run: |
          sudo truncate -s 0 /var/log/nginx/jingembed-fleet.log
          # bench open-loop 3 req/s en arrière-plan, on tue 8849 au milieu
          node scripts/bench.js --url http://127.0.0.1:8080/v1/embeddings --open-loop --rate 3 --requests 120 --warmup 10 --json > fleet-failover.json &
          BENCH_PID=$!
          sleep 20
          kill -9 "$P2" 2>/dev/null || true
          wait "$BENCH_PID" || true
          fails=$(grep -c '"errors": [1-9]' fleet-failover.json || true)
          # MESURÉ localement (2026-12-08) : kill en plein vol → 0 erreur client —
          # les requêtes en vol sont retentées (http_502 + non_idempotent).
          echo "fails=$fails"
          test "$fails" = "0"
          cat fleet-failover.json | head -c 400; echo
      - name: T7 — SSE maintenu > 120 s
        run: |
          ( curl -sN -H 'Accept: text/event-stream' http://127.0.0.1:8080/mcp > sse.out & CURL_PID=$!
            sleep 125
            if kill -0 "$CURL_PID" 2>/dev/null; then echo "SSE ALIVE après 125 s"; kill "$CURL_PID"; else echo "SSE MORT avant 125 s"; exit 1; fi )
      - name: Arrêt
        if: always()
        run: |
          sudo nginx -s stop 2>/dev/null || true
          kill "$P1" "$P2" 2>/dev/null || true
```

Notes d'intégration : T4 (preuve de l'antipattern hash) et T6 (spillover 503) nécessitent des variantes de config supplémentaires (3e amont mock) — ajouter après que T1-T3/T5/T7 passent ; le mécanisme de spillover est déjà prouvé localement (§5.5), T6 en CI = filet anti-régression.

---




