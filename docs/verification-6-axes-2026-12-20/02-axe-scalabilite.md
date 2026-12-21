# Axe 2 — Scalabilité : MESURÉ / CALCULÉ / THÉORIQUE, séparés noir sur blanc

> **Agent :** scal (axe 2, mission Champion). **Date du rapport :** 2026-12-20.
> **Méthode :** relecture des JSON bruts, du code, des configs deploy/, du workflow CI et de la
> doctrine (EXIGENCES-PERFORMANCE, STRATEGIE §6, PLAN-PRODUCTION, README) ; deux preuves CI
> vérifiées en direct via l'API GitHub publique (lecture seule, 2026-12-20).
> **Machine consignée partout :** AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques, Zen 2), 16 Go
> RAM, Windows 11, JDK 25, bge-m3 int8, textes courts (~29 tokens, le texte de bench.js).

---

## 1. Verdict exécutif

Les trois piliers **mesurés** de la scalabilité sont intacts et re-vérifiés ce jour dans les JSON
bruts : C_SLO(p99 ≤ 1 s) = **2 req/s par instance** (courbe open-loop 1-6 req/s, 3 passes, pire
passe — 656 ms à 2 req/s, 1 389 ms à 3 req/s → refus), **linéarité même-machine réfutée**
(duo ≈ 0,80-0,95× le solo, 2026-12-07) et **mécanique nginx mesurée** (least_conn 50/50,
bascule saturée http_503+`non_idempotent`+max_fails, Retry-After dynamique 04d9105, `/v1/ready`).
Le chiffre **calculé** « ~130 instances pour 1 M d'utilisateurs » est **exact sous ses hypothèses**
(recalculé à la main ci-dessous : 173,6 ÷ 2 × 1,5 ≈ 130 ; le ×4,3 = ratio des chiffres arrondis,
4,6 en ratio exact). Rien de théorique n'est revendiqué : **« N machines × C » jamais prouvé**
(E4 en attente), **palier 3 k8s sans image conteneur publiée**, **E6 (drain réel SIGTERM, 0×5xx)
toujours non exécuté** — le README date « 2026-12-14 » et doit être re-daté 2026-12-20.
La doctrine flotte est **cohérente de bout en bout** (least_conn partout, jamais
`hash $http_mcp_session_id`, 503 sans Retry-After = nginx). Restent 5 écarts doc/code mineurs
listés en §5. **Verdict : tout ce qui est publié sur la scalabilité est honnête et traçable ;
ce qui manque — preuve multi-machines et drain réel — est déclaré non prouvé, jamais implicite.**

---

## 2. MESURÉ (chiffre | date | machine | preuve)

| # | Chiffre | Date | Machine | Preuve (relue ce jour) |
|---|---|---|---|---|---|
| M1 | **C_SLO(p99 ≤ 1 s) = 2 req/s par instance**, 0 rejet ; genou SLO entre 2 et 3 req/s | 2026-12-08 (20:48-22:30 UTC) | Ryzen 5 7520U, 16 Go (régime soir, contrôle 7,65 t/s) | 18 JSON bruts `docs/passe-jour-2026-12-08/data/agent-28-fleet-curve-r{1..6}p{1..3}.json` : R=2 → p99 299/487/**656 ms** (pire passe, `r2p3.json` : 250 req, 0 erreur, goodput 2,005) ; R=3 → p99 1233/372/**1389 ms** (`r3p3.json` : 300 req, 0 erreur, goodput 3,000) ; R=4 pire 2 275 ms ; R=5 pire 1 452 ms ; R=6 pire 3 569 ms. Rapport agent-28 §3.2/§4 |
| M2 | C_SLO(p50 ≤ 1 s) = **5 req/s** (pire p50 à 5 = 233 ms ; à 6 = 1 239 ms → refus) | 2026-12-08 | idem | Mêmes JSON (r5p1/r6p3) ; le choix du percentile change le dimensionnement d'un facteur 2,5 |
| M3 | **Linéarité même machine RÉFUTÉE** : duo 2 instances = **0,71-1,05×** le solo (moyenne **0,80** vs baseline officielle 8,48 t/s ; **0,95** vs solo iso-conditions 7,11 t/s) ; latences p50 ~doublées ; CPU solo ≈ 5,25 cœurs/8, duo 6,30 au total | 2026-12-07 (17:08-17:21) | Ryzen 5 7520U, 16 Go | `docs/audit-nuit-2026-12-07/scalabilite-linearite.md` (agent-16) + 12 JSON `data/scalabilite-*.json` (sommes duo : 7,47 et 6,06 t/s) ; le duo ne vaut que pour isolation/HA |
| M4 | **Plafond boucle fermée 9,3-9,4 t/s** (64 conc. → 9,3 t/s ; lot de 16 → 9,4 t/s) ; nuit : 7,2-7,7 t/s ; **p99 au plafond 7-12 s** | 2026-11-30 (tableau README) ; 2026-12-07 (nuit) | Ryzen 5 7520U, 16 Go | README L304-318 ; agent-16 B2/B3 (p99 11,46 / 7,41 s) ; agent-14 (2026-12-07) |
| M5 | **nginx 10 r/s + burst 30 nodelay validé en CI** (job `nginx-e2e` : vrai nginx, vrai serveur, vrai flood ; bornes 20-50×200 / ≥ 10×503 ; étape « Sondes exemptées » : /v1/ready + /q/health/live 200 **sous flood**, 3/3) | jobs exécutés 2026-12-14 et 2026-12-20 | ubuntu-24.04 (CI GitHub) | `.github/workflows/release.yml` L70-144 + **API GitHub (relue 2026-12-20)** : run 49331328983 (a5f324a) nginx-e2e success, étape « Sondes exemptées » **success** ; run 50645573491 (3ee3168, main du 2026-12-20T15:43Z) nginx-e2e success. (L'API contredit la note « pas Sondes exemptées vert » de pro/ETAT-contre-revue L30.) |
| M6 | **Bascule « saturée » mesurée** : `http_503` + `non_idempotent` + `max_fails=2 fail_timeout=20s` → requête courante rejouée sur l'amont sain ET amont éjecté 20 s (« temporarily disabled ») : **90/90 × 200** sur mocks ; sans `non_idempotent` : 0 retry et least_conn PRÉFÈRE l'amont qui échoue vite (58-78 % du trafic) | 2026-12-08 | Ryzen 5 7520U (mocks node + serveur réel) | agent-28 §5.5 + `docs/passe-jour-2026-12-08/nginx.fleet.conf` (repris dans `docs/deploy/`) |
| M7 | **Bascule dure mesurée** : kill sous charge 3 req/s → **120/120 × 200, 0 erreur client** (requêtes en vol retentées via `http_502` + `non_idempotent`) | 2026-12-08 | idem | agent-28 §5.4 |
| M8 | **Limite du spillover mesurée** : flotte ENTIÈRE saturée (R=20, 2 instances co-localisées) → 43 % de 503 finaux + éjections mutuelles (tempête de retentatives) | 2026-12-08 | idem | agent-28 §5.5.6 — le spillover est une soupape partielle, pas une capacité |
| M9 | **Retry-After dynamique** (commit `04d9105`, 2026-12-09) : `max(7, min(60, round(ceil((file+en vol)/maxBatch) × max(1, EMA α=0,2 du temps de lot))))` ; E503 mesuré : fixe 7 s → 90/277 retentées OK (32 %) ; dynamique → 152/217 (70 %), **100 % dès EMA convergée (≥ 21 s)** | 2026-12-09 (~22:14 et ~23:20) | Ryzen 5 7520U | code `DynamicBatchingEngine.java` L511-516 + L422-424 (EMA 0,8/0,2) ; `docs/passe-perfection-2026-12-08/retryafter-e503.md` ; causes fixes vérifiées dans le code : wait_timeout 15 s, shutting_down 120 s, slots_full 1 s |
| M10 | **MCP stateless 2026-07-28 actif par défaut** dans quarkus-mcp-server-http 2.1.0 (aucune config) ; répartition réelle derrière least_conn : 60 POST stateless → **60/60 × 200, 30/30 par amont** ; jamais `hash $http_mcp_session_id` | vérifié 2026-12-07 (bytecode) ; mesuré 2026-12-08 (serveur réel) | Ryzen 5 7520U | audit-flotte §2 (`FIRST_STATELESS = 2026-07-28`, `isStatelessRequest`) ; agent-28 §5.3 ; statut confirmé dans la doc : STRATEGIE §6 L168-175, nginx.conf L26-38, nginx.fleet.conf en-tête |
| M11 | `/v1/ready` implémenté et exempté du rate limiting partout : 200 « ok » / 503 « degraded » (workerAlive && file < 0,9×cap && chars < 0,9×limit && stall < 30 s, gardes capacity==0) ; reste 200 **sous flood** (CI) | implémenté 2026-12-09 (c5c767a) ; CI vert 2026-12-14/20 | CI ubuntu-24.04 | `EmbeddingsResource.java` L184-207, `HealthEvaluator.java` ; nginx.conf L81-87, nginx-expose.conf L101-103, nginx.fleet.conf L171-173 ; release.yml étape « Sondes exemptées » (API : success) |
| M12 | Vidange réelle (base de calibrage du Retry-After) : **31-34 s à 12 req/s** (3 passes stables), 13 s à 9,5 req/s | nuit 2026-12-07 | Ryzen 5 7520U | agent-14 + agent-26 F14 |
| M13 | Coût du proxy : **< variance inter-passes** (direct p50 316/p99 1 421 ms vs proxy 216/1 199 ms — Δ négatif = bruit bistable CV ≈ 63 %, pas un gain) ; SSE maintenu **125 s** (buffering off + read_timeout 3 600 s), meurt à **65,0 s** avec read_timeout 65 sans ping | 2026-12-08 | idem | agent-28 §5.6-5.7 |

---

## 3. CALCULÉ (résultat | hypothèses explicites | formule | re-vérifié ?)

| # | Résultat | Hypothèses explicites (toutes datées) | Formule | Re-vérifié ce jour ? |
|---|---|---|---|---|
| C1 | **~130 instances** pour 1 M d'utilisateurs au SLO (×4,3 vs les 30 au plafond) | H1 : 1 000 000 d'utilisateurs **inscrits** ; H2 : **5 requêtes/jour/utilisateur** ; H3 : **pic = 3× la moyenne** ; H4 : 1 requête = 1 texte court (~29 tokens) ; H5 : C_SLO = 2 req/s (M1) ; H6 : **marge 50 %** (pannes, mises à jour) ; H7 : coût de coordination ε écrit comme hypothèse 10 %, **jamais mesuré** | (1 M × 5 ÷ 86 400 × 3) ÷ 2 × 1,5 | **OUI — refait à la main, étape par étape : §4.** 173,6 ÷ 2 = 86,8 → 87 ; ×1,5 = 130,5 → ~130. Ancien calcul au plafond : 173,6 ÷ 9,3 = 18,7 → 19 ; ×1,5 = 28,5 → 30 (p99 7-12 s). ×4,3 = 130/30 (ratio des chiffres **arrondis**) ; ratio exact non arrondi : 86,8/18,7 = **4,6** |
| C2 | RAM flotte au SLO ≈ **156-169 Go** | 130 instances × 1,2-1,3 Go RSS sous charge (mesuré : plateau solo 1 312 Mo, pic duo 1 251+1 238 Mo, 2026-12-07) | 130 × [1,2 ; 1,3] Go | **OUI** : 156-169 Go (agent-28 §3.3) |
| C3 | **~0,33-0,38 req/s par cœur utilisé** (~5,25-6 cœurs/8 saturés par instance) | C_SLO = 2 req/s (M1) ; cœurs mobilisés en charge : **5,25 mesuré** (agent-16, solo B2 : 220,5 s CPU / 42 s) ; borne haute **6** = convention publiée (le duo mobilise 6,3 au **total** pour 2 instances — la borne 6 par instance n'est pas directement tracée dans le rapport agent-16) | 2 ÷ 5,25 = **0,381** ; 2 ÷ 6 = **0,333** | **OUI — arithmétique exacte.** La fourchette 0,33-0,38 découle de 2 ÷ cœurs ∈ [5,25 ; 6]. Réserve : seule la borne basse (5,25) est une mesure directe |
| C4 | Au p50 ≤ 1 s : ~52 instances au pic (marge 50 %) | mêmes H1-H4, C_SLO(p50) = 5 req/s (M2) | 173,6 ÷ 5 = 34,7 → 35 ; ×1,5 = 52,5 → ~52 | **OUI** (non publié en dur ; le facteur 2,5 entre p99 et p50 est documenté) |

---

## 4. Le calcul « ~130 instances pour 1 M » refait à la main

Source d'origine : `docs/guide/partie-10-performance-scalabilite.md` §8 (L328-341) et
`docs/passe-jour-2026-12-08/agent-28-fleet.md` §3.3 — les deux donnent les mêmes hypothèses.

**Étape 1 — le volume journalier.** 1 000 000 d'utilisateurs × 5 requêtes d'embedding par jour
= **5 000 000 requêtes/jour**.

**Étape 2 — la moyenne.** 5 000 000 ÷ 86 400 secondes = **57,87 req/s en moyenne**.

**Étape 3 — le pic.** Hypothèse H3 : le pic vaut 3× la moyenne. 3 × 57,87 = **173,6 req/s au pic**.
(C'est le seul chiffre de charge ; il n'y a AUCUNE autre hypothèse d'activité — pas de taux de
connexion simultanée, pas de distribution horaire : le « 3× » absorbe tout.)

**Étape 4 — lecture « au plafond » (l'ancien calcul, à ne plus utiliser seul).**
173,6 ÷ 9,3 t/s (plafond boucle fermée, M4) = 18,7 → **19 instances** ; marge 50 % : ×1,5 = 28,5
→ **30 instances**. Ce calcul garantit seulement que « tout passe » — au prix d'un p99 de
**7-12 s** (mesuré, M4). Ce n'est PAS un SLO interactif.

**Étape 5 — lecture « au SLO » (la seule publiée comme capacité).**
173,6 ÷ 2 req/s (C_SLO p99 ≤ 1 s, M1) = 86,8 → **87 instances** ; marge 50 % : 87 × 1,5 = 130,5
→ **~130 instances**.

**Étape 6 — le « ×4,3 ».** 130 ÷ 30 = 4,33 → « ×4,3 ». Attention : c'est le ratio des valeurs
**arrondies**. En ratio exact non arrondi : 86,8 ÷ 18,7 = 4,65 (ou 130,5 ÷ 28,5 = 4,58). Le ×4,3
publié est donc légèrement **conservateur** ; les deux ratios coexistent dans les docs selon
qu'on arrondit avant ou après la division.

**Étape 7 — les deux lectures restées honnêtes (décision produit, agent-28 §3.4).**
(a) SLO tenu **pic compris** → ~130 instances ; (b) SLO tenu à la moyenne seulement
(58 ÷ 2 ≈ 29 → **~44** avec marge), pic absorbé par la file à latence dégradée → alors le « 30 »
reste l'ordre de grandeur, à condition de l'ÉCRIRE « SLO dégradé au pic ».

**Étape 8 — la RAM.** 130 × 1,2-1,3 Go ≈ **156-169 Go** (contre ~39 Go au plafond).

**Étape 9 — ce qui manque et qui est écrit comme tel.** Le coût de coordination (1+ε) : ε écrit
comme hypothèse 10 %, jamais mesuré (le coût du proxy en loopback est noyé dans la variance,
M13) ; la portabilité machine : C_SLO = 2 req/s ne vaut QUE pour le Ryzen 5 7520U — le chiffre
portable est ~0,33-0,38 req/s/cœur (C3), et sa validation sur machine de production est la
mesure E4 (à faire).

---

## 5. THÉORIQUE (affirmation | statut | ce qu'il faudrait pour la prouver)

| # | Affirmation | Statut au 2026-12-20 | Ce qu'il faudrait pour la prouver |
|---|---|---|---|
| T1 | « N machines = N × 9,3 t/s » (ou N × C) | **NON PROUVÉ.** Jamais mesuré sur N ≥ 2 machines distinctes (E4, échéance initiale semaine du 14/12/2026, toujours ouverte). Sur UNE machine, c'est même **réfuté** (M3). La formulation correcte est déjà « N machines × C_machine » (D-1, agent-28 §2.1 ; STRATEGIE §6 L137-138 : « ne peut valoir que pour N MACHINES distinctes, à prouver (D2) ») | **E4** : 2 machines distinctes, même protocole (bench réparti, somme des débits vs solo de chaque machine, 3 reps) + mesure du coût de coordination ε ; ensuite seulement publier « N machines = N × C » |
| T2 | Palier 3 : multi-région + k8s | **PRÉREQUIS NON REMPLI** : « construire et publier une image conteneur — artefact inexistant aujourd'hui » (STRATEGIE §6 L157-161). Un `docs/deploy/Dockerfile` existe (non-root, HEALTHCHECK) mais **aucune image n'est construite, poussée ni testée en CI** (aucun job d'image dans release.yml) | Construire l'image en CI, épingler son digest au premier build vérifié (F13), la publier, puis seulement parler d'opérer une flotte k8s |
| T3 | **E6 — drain réel** : Linux + nginx + SIGTERM → 0×5xx, 90 s | **NON EXÉCUTÉ au 2026-12-20 → NON PROUVÉ.** Ce qui existe : le code (SHUTTING_DOWN + Retry-After 120 s ; `close()` joint le worker sans timeout ; `quarkus.shutdown.timeout=90s`), le pire cas de lot mesuré **60,09 s** (64×512 sparse, 2026-12-13), et la bascule DURE (kill, pas SIGTERM — M7). README L261-262 : « had not been executed as of 2026-12-14 » — **à re-dater 2026-12-20** (les release notes v0.2.3 disent 2026-12-15 ; l'inventaire du 20/12 le liste toujours comme non exécuté) | CI Linux : kill -TERM sous charge derrière nginx → 0×5xx côté client + temps de recouvrement mesuré (protocole prêt : agent-28 §2.4, passe-nuit-excellence 10-protocoles-scalabilite §2) |
| T4 | La coordination « N machines ≈ N × C » en général (réseau, LB, mises à jour) | **NON PROUVÉ** (même statut que T1, ε jamais mesuré) | E3c intercalé ×3 en CI + E4 |

---

## 6. Cohérence flotte (vérifiée fichier par fichier)

- **`docs/deploy/nginx.fleet.conf`** (committé 0d4393a le 2026-12-08, retouché 6d63076 le
  2026-12-09) : `least_conn` sur les DEUX upstreams (rest + mcp) ✓ ; `/v1/ready` présent **et**
  exempté du rate limiting (L171-173) ✓ ; timeouts `proxy_read_timeout/send_timeout 65s` alignés
  sur `wait-ms` 60 s ✓ ; santé exemptée (`/v1/health`, `/v1/healthz`, `/v1/ready` sans
  `limit_req`) ✓ ; `max_fails=2 fail_timeout=20s` ✓ ; REST : `proxy_next_upstream error timeout
  http_502 http_503 http_504 non_idempotent` ✓ ; MCP : retry minimal (`error` seul) + `proxy_buffering
  off` + `proxy_read_timeout 3600s` ✓ ; `stub_status` sur 127.0.0.1:8081 ✓ ; en-tête « NE JAMAIS
  utiliser `hash $http_mcp_session_id` » ✓ ; variante `ip_hash` documentée pour clients stateful ✓.
- **Doctrine README/STRATEGIE** : 503 **avec** Retry-After = serveur saturé (cause dans le corps) ;
  503 **sans** Retry-After = rate-limiter nginx → « le discriminateur pour les décisions de
  scale-out » — README L473-477, STRATEGIE §6 L147-149 (« jamais les 503 du rate limiting
  nginx »). **Concorde partout** ✓.
- **`nginx.conf`** (mono) et **`nginx-expose.conf`** : mêmes exemptions santé + `/v1/ready`,
  mêmes timeouts 65 s, burst 30 nodelay ✓ (C-J1 appliqué aux trois fichiers).

---

## 7. Écarts doc/code constatés + corrections proposées (diff exact)

### E1 — README : « queue_full (7 s) » périmé (valeur devenue dynamique)

README.md L474-475 :

```diff
-- **Overload is explicit**: HTTP 503 carries a causal `Retry-After` and an additive
-  `error.cause` field — `queue_full` (7 s), `wait_timeout` (15 s), `shutting_down` (120 s),
-  `slots_full` (1 s).
+- **Overload is explicit**: HTTP 503 carries a causal `Retry-After` and an additive
+  `error.cause` field — `queue_full` (dynamic, 7-60 s since 2026-12-09: drain-based EMA
+  formula), `wait_timeout` (15 s), `shutting_down` (120 s), `slots_full` (1 s).
```

Idem dans le javadoc `InferenceBusyException.java` L6-7 : « queue_full 7 s » → « queue_full
dynamique 7-60 s (E503, 2026-12-09) ». (Le code, lui, est correct : `dynamicRetryAfter()` borné
[7, 60] sur les deux chemins QUEUE_FULL.)

### E2 — README : date E6 à re-dater

README.md L261-262 :

```diff
-The E6 failover protocol (graceful restart, 0×5xx) is the measurement that will validate
-this value; it had not been executed as of 2026-12-14.
+The E6 failover protocol (graceful restart, 0×5xx) is the measurement that will validate
+this value; it had not been executed as of 2026-12-20.
```

### E3 — jing-embed.service : `TimeoutStopSec` absent alors que le README l'exige

README L259-260 exige « keep `TimeoutStopSec` ≥ 100 s and `KillMode=control-group` », mais
l'unité livrée ne pose que `KillMode=control-group` — le défaut systemd (90 s) coupe un drain
exactement à la limite de `quarkus.shutdown.timeout=90s` :

```diff
 [Service]
 DynamicUser=yes
 StateDirectory=jing-embed
@@
 Restart=on-failure
 RestartSec=5
 StartLimitIntervalSec=0
 KillMode=control-group
+# README « Graceful shutdown (drain) » : le drain peut durer jusqu'à
+# quarkus.shutdown.timeout=90 s — TimeoutStopSec doit le couvrir + marge.
+TimeoutStopSec=120
```

### E4 — CI : `nginx-fleet-e2e` jamais câblé (la flotte n'a AUCUNE validation CI)

Le job `nginx-e2e` (release.yml L70-144) ne teste que la config **mono** `docs/deploy/nginx.conf`.
Le job flotte spécifié par agent-28 (échéancier E2, « à écrire », échéance 2026-12-10 ; spec
complète Annexe B : T1 syntaxe, T2 répartition REST ≥ 30 %/amont, T3 répartition MCP stateless,
T4 preuve de l'antipattern hash, T5 bascule dure 0 échec, T6 spillover, T7 SSE > 120 s) **n'existe
pas** dans release.yml. La flotte est validée localement (nginx -t + exercice réel 2026-12-08)
mais rien ne la fige.

```yaml
# .github/workflows/release.yml — à ajouter après le job nginx-e2e :
  nginx-fleet-e2e:            # spec : agent-28-fleet.md, Annexe B (T1-T7)
    needs: build-test
    permissions: { contents: read }
    runs-on: ubuntu-24.04
    # T1 : nginx -t sur docs/deploy/nginx.fleet.conf (listen 80 -> 8080 via sed) ;
    # T2/T3 : répartition least_conn ≥ 30 %/amont (REST sans en-tête ; MCP stateless,
    #         shape mesuré 2026-12-08 : Accept spec + _meta DANS params, clés namespacées) ;
    # T5 : bench open-loop 3 req/s via proxy + kill -9 d'un amont -> 0 échec ;
    # T7 : SSE > 120 s. NB : espacer les requêtes ≥ 100 ms (confondeur rate-limiter, §5.5).
```

### E5 — agent-28 §4 : table protocole vs JSON (300 vs 250 requêtes à R=2)

La table de protocole annonce 300 requêtes par répétition à R=2 ; les JSON `r2p1/p2/p3`
contiennent **250** requêtes. Sans impact sur le verdict (0 rejet, p99 sur ≥ 200 échantillons),
mais à corriger dans le rapport source pour la traçabilité.

---

## 8. Réserves (honnêteté de l'axe)

1. **Régime machine de la courbe SLO** : mesurée en « soirée » (contrôle boucle fermée
   7,65 t/s vs 9,3-9,4 du matin du 12-06) ; le point 6 req/s diffère de la nuit (p99 0,93-3,57 s
   le soir vs 4,6-33,9 s la nuit). Le genou SLO **2-3 req/s est robuste** : les deux campagnes
   s'accordent.
2. **p99 sur petit échantillon de queue** : 200-450 requêtes/run → 2-3 échantillons de queue par
   p99 (`tailSamples: 2` dans les JSON). Parade adoptée : 3 passes + pire passe décide. À ne pas
   citer un p99 unique d'une seule passe.
3. **Machine portable** : C_SLO = 2 req/s vaut pour un poste d'entrée de gamme (4 cœurs
   physiques) ; le chiffre qui voyage est 0,33-0,38 req/s/cœur (borne haute « 6 cœurs » = valeur
   publiée non directement tracée dans agent-16 : 5,25 est la mesure directe).
4. **Duo = 2 répétitions seulement** (le 3e duo n'a pas pu tourner — incident bench.js v2 en
   cours d'écriture, agent-16 §8) : les coefficients 0,71-1,05 sont des fourchettes.
5. **Chiffres diurnes du 2026-12-08** (agent-26) contaminés par la machine partagée (solo
   231-869 ms) — les ratios A/B sont robustes, les valeurs absolues non ; la courbe SLO a été
   mesurée le soir, moins chargé.
6. **Le 503 du rate-limiter nginx n'a pas de Retry-After** — c'est voulu (discriminateur), mais
   le corps de ce 503 est vide : un client ne peut distinguer le rate-limiter que par l'absence
   d'en-tête. Documenté et assumé (README L475-477).
7. **Spillover ≠ capacité** : flotte entière saturée → tempête de retentatives mesurée
   (43 % de 503 finaux). La doctrine D-1 (1 instance/machine sous son genou) écarte le scénario,
   mais il reste sans filet CI.
8. **Premier smoke Linux réel de l'unité systemd jamais exécuté** (PLAN-PRODUCTION §9) : le
   mapping env→config et HOME (DynamicUser) restent à exercer — la chaîne E6 en dépend.
9. **Preuves CI externes** : vérifiées via l'API GitHub publique en lecture seule le 2026-12-20
   (runs 49331328983 et 50645573491) — citer ces identifiants plutôt que « CI verte » sans
   référence.

---

## 9. Sources relues ce jour

- `docs/EXIGENCES-PERFORMANCE.md` (v0.2, 2026-12-06) ; `docs/STRATEGIE.md` §6 ; `docs/PLAN-PRODUCTION.md`.
- `docs/passe-jour-2026-12-08/agent-28-fleet.md` (+ `nginx.fleet.conf`), `agent-27-spec-metriques.md`,
  `agent-26-perf-plan.md` ; 18 JSON `data/agent-28-fleet-curve-*.json` + contrôle.
- `docs/audit-nuit-2026-12-07/scalabilite-linearite.md` + `data/scalabilite-*.json` ; `audit-flotte.md` §2.
- `docs/deploy/nginx.conf`, `nginx.fleet.conf`, `nginx-expose.conf`, `jing-embed.service` ; `.github/workflows/release.yml`.
- Code : `DynamicBatchingEngine.java`, `InferenceBusyException.java`, `OnnxEmbeddingEngine.java`,
  `EmbeddingsResource.java`, `HealthEvaluator.java`, `ApiTokenFilter.java` ; commit `04d9105` (git).
- `docs/passe-perfection-2026-12-08/retryafter-e503.md` ; `docs/guide/partie-10-performance-scalabilite.md` §8 ;
  `README.md` (Performance, Graceful shutdown, Behind a reverse proxy, Security).
- API GitHub (lecture seule, 2026-12-20) : runs 49331328983 et 50645573491 (jobs nginx-e2e verts,
  étape « Sondes exemptées » verte — contredit pro/ETAT-contre-revue L30, l'API tranche).
