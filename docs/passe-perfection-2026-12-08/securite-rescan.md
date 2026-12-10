# Re-scan sécurité Jing-Embed — passe perfection 2026-12-09 (agent « securite-rescan »)

**Rôle** : re-vérifier au HEAD courant que les correctifs P1/P2 du re-scan 2026-12-08 sont
effectifs dans le binaire déployé, et auditer les nouvelles surfaces (métriques, /v1/ready,
Retry-After causal). **Aucun correctif appliqué, aucun fichier hors
`docs/passe-perfection-2026-12-08/` écrit, aucun build Maven lancé, serveur étranger 8848
(PID 13140) jamais touché.**
**Date** : 2026-12-09 (~07:38–08:50). **HEAD audité** : `19f21dc` (branche `main`).
**Binaire audité** : `target/jing-embed-0.2.0-SNAPSHOT-runner.jar` (101 649 434 o,
construit 2026-12-09 00:38:02). **Machine** : THOMAS, JDK 25.0.3 ; note outillage : le
backend « pwsh » de cette machine est en réalité **Windows PowerShell 5.1** (.NET Framework) —
toutes les mesures HTTP ont été faites avec `curl.exe -m` (borné) et des corps JSON passés
par fichier (`--data-binary @fichier`), sondes brutes en jsonl progressif.

---

## 0. Synthèse — verdicts par faille (table finale ordonnée par sévérité)

| # | Sév. | Faille / surface | Verdict | Preuve clé (mesure datée 2026-12-09) |
|---|------|------------------|---------|--------------------------------------|
| 1 | P1 | Netty 4.1.139 embarqué (fix 769bebb inopérant avant) | **CORRIGÉE + VÉRIFIÉE** | jar : 14 modules netty **4.1.142.Final**, zéro 4.1.139 ; netty-bom en 1ʳᵉ position du pom (§M1) |
| 2 | P1 | allow-remote=true sans TLS (jeton en clair) | **VÉRIFIÉE — avertissement seulement** (pas de refus TLS) | WARN « CLEARTEXT » mesuré au démarrage 0.0.0.0+jeton (campagne D-C) ; refus non implémenté (§M2a) |
| 3 | P2 | root-path MCP personnalisé → perte silencieuse du jeton | **CORRIGÉE + VÉRIFIÉE** (et neutralisée : propriété **build-time** dans ce jar) | /mcp 401 sans jeton, /mcp2 404, WARN de rejet de l'override runtime (§M2b) |
| 4 | P2 | `jingembed.model.revision` non validé | **CORRIGÉE + VÉRIFIÉE** (refus réel) | `revision=../../evil` → exit 1 + message de refus propre (§M2c) |
| 5 | P2 | nginx.conf / signature des releases | hors périmètre binaire (fichiers CI/deploy) — non re-vérifiés ici | — |
| 6 | P2 | ORT zlib (CVE-2026-85091) | veille inchangée (pas de 1.33 stable) | — |
| 7 | P3 | `.bench-lock` non ignoré par git | **CORRIGÉE** | `git check-ignore` → `.gitignore:24` (§M2d) |
| 8 | P3 | Longueur minimale du jeton (§6.7) | **OUVERTE — non implémenté** | StartupChecks ne vérifie que `isBlank` (§M2e) |
| 9 | nv | /q/metrics exposé : jeton dès allow-remote ; chemin Prometheus configurable (R9) | **VÉRIFIÉE** | 401 sans / 200 avec jeton ; override runtime rejeté (build-time) → /metrics 404, /q/metrics reste 401 (§M3a) |
| 10 | nv | 503 + `Retry-After` causal + `cause` (R: queue_full 7 s…) | **VÉRIFIÉE** | char-limit=10 → 503 + `Retry-After: 7` + `cause: queue_full` + compteur `reason="char-limit"` (§M3b) |
| 11 | nv | /v1/ready exempté du jeton ; /q/health/live|ready ouverts | **VÉRIFIÉE** | 200 sans jeton en allow-remote (§M3a) |
| 12 | nv | h2c sur Netty 4.1.142 (sanity) | **VÉRIFIÉE — pas de régression** | préface → SETTINGS 21 octets (type 0x04, MAX_CONCURRENT_STREAMS=100, MAX_HEADER_LIST_SIZE=8192) (§M3d) |
| 13 | nv | Timing du jeton (fuite de longueur) | **VÉRIFIÉE — pas de fuite exploitable** | protocole alterné 31/30 ×3000 : médianes 1,865/1,880 ms (écart 0,8 %) (§M3e) |
| 14 | nv | /q/metrics en local par défaut (M4) | **VÉRIFIÉE — acceptable** | 200 en loopback sans jeton ; exposition réseau sans jeton REFUSÉE (exit 1) (§M4) |

**Ce qui reste OUVERT / à trancher (lead)** : (a) le refus TLS n'est qu'un avertissement ;
(b) jeton minimum non implémenté ; (c) 4 trous de couverture de tests (§M5) ;
(d) le runner jar a été construit depuis un arbre partiellement non commité — reconstruction
propre recommandée avant publication.

---

## M1. Netty 4.1.142 effectif dans le binaire — CORRIGÉE + VÉRIFIÉE

- **pom.xml** : `netty-bom` 4.1.142.Final importé **en première position** du
  `<dependencyManagement>` (l. 49–55), avant `quarkus-bom` (l. 56–62) — c'est le vrai fix
  (commit `769bebb`, 2026-12-09 00:03:29, « actually pin Netty 4.1.142 via netty-bom import »).
  Le piège documenté en mémoire (propriété `<netty.version>` inopérante face à un BOM à versions
  littérales) est contourné correctement.
- **Jar déployé** (extraction `META-INF/maven/io.netty/*/pom.properties` via API zip) :
  **14 modules à `4.1.142.Final`** (buffer, codec, codec-http, codec-http2, handler, transport,
  common…) ; **aucune occurrence de 4.1.139** dans tout l'histogramme des versions du jar
  (53 versions relevées) ; `netty-tcnative-classes` 2.0.86 (artefact indépendant, normal).
- **Traçabilité jar ↔ HEAD** : le jar (00:38:02) est antérieur au dernier commit `src/main`
  (`502b98b` 00:47:23, Retry-After) mais contient ses classes (strings `Retry-After` + `cause`
  présentes dans `ErrorMappers.class` du jar) → le build a inclus l'arbre non commité ; les
  4 commits postérieurs ne touchent que test/CI/docs. **Conclusion : le jar = HEAD pour
  src/main + pom.xml.** Recommandation : rebuild propre après `19f21dc` pour une
  correspondance commit↔binaire exacte (traçabilité supply-chain).
- **Preuve atteignabilité** : h2c re-mesuré sur ce build 4.1.142 → SETTINGS reçu (§M3d).

*Données* : `data/securite-rescan/statique-verifications.json` (§nettyDansLeJar, §traceJarVsHead).

## M2. Correctifs P2 du re-scan 2026-12-08

### M2a. TLS requis en allow-remote → **avertissement présent, refus absent**
- Statique : `StartupChecks.onStart()` l. 48–50 — `LOG.warnf("…CAUTION: without TLS in front of
  the service (https proxy), the token travels in CLEARTEXT…")`.
- **Mesuré** (campagne D-C, hôte `0.0.0.0` + allow-remote + jeton) : le WARN CLEARTEXT est
  effectivement émis au démarrage ; le serveur démarre (200) ; /q/metrics sans jeton → 401.
- Verdict : correctif §6.2 appliqué **dans sa variante « documenter/avertir »**, pas en refus
  dur. Le risque résiduel : un opérateur qui ignore le WARN expose le jeton en clair.
  À trancher avec le lead (durcissement possible : refus si aucun proxy TLS déclaré).

### M2b. root-path MCP dynamique — CORRIGÉE + VÉRIFIÉE (+ découverte : propriété build-time)
- Statique : `McpTokenFilter` injecte `quarkus.mcp.server.http.root-path` et construit le
  préfixe dynamiquement (l. 30–36), plus de `/mcp` codé en dur.
- **Mesuré** (campagne A, allow-remote + jeton + override runtime `mcp2`) :
  - le runtime **rejette** l'override : WARN « Build time property cannot be changed at
    runtime: quarkus.mcp.server.http.root-path is set to 'mcp2' but it is build time fixed to
    '/mcp' » → les routes restent `/mcp`, `/mcp/sse` ;
  - le filtre a suivi la valeur **build-time** : `GET/POST /mcp`, `GET /mcp/sse` sans jeton →
    **401** ; `/mcp2` (toutes méthodes, avec et sans jeton) → 404 ;
  - handshake réel : `POST /mcp` initialize avec jeton → **200 + mcp-session-id** (campagne E1).
- **Conséquence (bonne nouvelle)** : le scénario P2 « root-path custom au runtime → perte
  silencieuse » est **impossible avec ce jar** — changer le chemin exige un rebuild, et alors
  routes ET filtre lisent la même valeur. La correction est donc à la fois effective et
  structurellement sûre. Trou de test : aucun test unitaire avec root-path personnalisé (§M5).

### M2c. Validation du revision — CORRIGÉE + VÉRIFIÉE (mais pas de test unitaire)
- Statique : `ModelConfig.requireSafeRevision()` (regex `[0-9a-fA-F]{40}` ou vide,
  l. 49–58), appelé dans `DelegatingEmbeddingEngine.init()` **l. 159, avant la branche hash**
  (donc actif même avec `engine=hash`).
- **Mesuré** (campagne D-A) : `jingembed.model.revision=../../evil` → **refus propre au
  démarrage**, `$LASTEXITCODE=1`, message : « jingembed.model.revision non valide : '../../evil'
  (attendu : 40 caractères hexadécimaux, ou vide pour main/master en dev) ».
- Trou : `ModelConfigTest` ne couvre pas `requireSafeRevision` (§M5).

### M2d. `.bench-lock` dans .gitignore — CORRIGÉE
`git check-ignore -v .bench-lock` → `.gitignore:24:.bench-lock` ; `git ls-files` ne le suit pas.

### M2e. Longueur minimale du jeton (P3 §6.7) — **non implémenté**
`StartupChecks` ne vérifie que `apiToken.filter(t -> !t.isBlank())` — aucun contrôle de
longueur (≥ 16) ni de trivialité. Verdict : **OUVERTE** (optionnelle au 12-08, confirmée absente).

## M3. Nouvelles surfaces — mesures réelles (moteur hash, port 8859)

### M3a. Métriques sous jeton + chemins
- `GET /q/metrics` sans jeton (allow-remote+jeton) → **401** JSON OpenAI ; avec jeton → **200**
  (311 lignes, séries `jingembed_*` présentes) ; `/q/metrics/` (sous-chemin) → 401.
- **R9** : override runtime `quarkus.micrometer.export.prometheus.path=/metrics` → lui aussi
  **build-time fixé** (WARN identique) : `/metrics` → 404 (avec et sans jeton), `/q/metrics`
  reste protégé → **401**. Le scénario build-time (chemin changé dans application.properties +
  rebuild) est couvert par le test `MetricsQuarkusTest.MetricsPathCustom` (401/200 sur le chemin
  custom) — c'est le seul mode où le chemin change réellement.
- `GET /q/health/live` et `/q/health/ready` sans jeton → **200** (UP, checks worker-liveness /
  worker-readiness). `GET /v1/ready` sans jeton → **200** (exempté, corps enrichi).

### M3b. Retry-After causal — VÉRIFIÉE
`queue-char-limit=10` + texte de 100 caractères → **503** avec
`Retry-After: 7`, corps `{"error":{"cause":"queue_full","message":"server busy, retry shortly",
"code":"overloaded","type":"server_error"}}` ; `/q/metrics` porte
`jingembed_overloaded_total{engine="hash",reason="char-limit"} 1.0`. Test unitaire homologue :
`MetricsQuarkusTest.CharLimit`.

### M3c. « 503 sans Retry-After = nginx » — statique confirmé, avec une nuance
Tous les 503 « busy » (`InferenceBusyException`) passent par `ErrorMappers.busy` → le serveur
met **toujours** `Retry-After` + `cause` sur ses 503 de saturation (JAX-RS). **Nuance précise** :
les 503 de **sonde** (`/v1/healthz`/`/v1/ready` en état « degraded », `/q/health/ready` DOWN)
n'ont pas de `Retry-After` — ce sont des réponses de sonde, pas des signaux de saturation ; le
discriminateur « serveur saturé (Retry-After présent) vs nginx (absent) » reste donc valide pour
les clients qui scrutent `/v1/embeddings`. (Côté MCP : `EmbeddingMcpTools` propage aussi
`retryAfterSeconds`, statique l. 53/78.)

### M3d. h2c sur Netty 4.1.142 — VÉRIFIÉE, pas de régression
Préface `PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n` sur socket brute → **SETTINGS reçu, 21 octets** :
`00 00 0C 04 00 00 00 00 00 | 00 03 00 00 00 64 | 00 06 00 00 20 00` = frame type 0x04,
MAX_CONCURRENT_STREAMS=100, MAX_HEADER_LIST_SIZE=8192. h2c reste ACTIF (la pile HTTP/2
4.1.142 corrigée est atteignable — attendu et sain). Note : valeurs de SETTINGS différentes de
celles du scan 4.1.139 (MAX_CONCURRENT_STREAMS=3, INITIAL_WINDOW_SIZE=65536) — défauts Netty
qui ont changé avec le bump, sans incidence sécurité.

### M3e. Timing du jeton — VÉRIFIÉE, pas de fuite exploitable
- T3 (protocole le plus propre, **alterné** 31 vs 30 chars, 3000 requêtes chacun, connexion
  persistante, GET /v1/models 401) : médianes **1,8649 / 1,8800 ms** (écart **0,8 %**),
  p99 30,80 / 30,60 ms, moyennes 5,70 / 5,81 ms, 0 anomalie.
- T2 (entrelacé 31/32/30, 2000 chacun) : médianes 2,04/2,05/1,93 ms, **moyennes identiques**
  (5,71–5,77) — l'écart médian max de 6 % ne se reproduit pas dans le sens attendu et s'effondre
  en alterné pur ; CPU du serveur étranger échantillonné **inactif** pendant T2/T3 (832,38→832,41).
- T (séquentiel 1000 chacun, brut) : médianes 15,5/13,5/1,4 ms — artefact de charge machine
  (les médianes du rescan 12-08 étaient 1,53–1,54 ms sur machine chargée) ; conservé en données
  brutes avec cette réserve.
- Conclusion : écart < 1 % en mesure propre → **aucune fuite de longueur exploitable au niveau
  HTTP** (le retour anticipé `isEqual` sur différence de longueur, ~ns, reste inaudible ;
  recommandation d'hygiène « comparer des SHA-256 » toujours valable en P3).

## M4. Surface métriques par défaut — VÉRIFIÉE, acceptable

- **Défaut** (loopback 127.0.0.1, sans jeton) : `GET /q/metrics` → **200** en local (mesuré,
  campagne B). Verdict : **acceptable** — loopback = surface de confiance, cohérent avec le
  modèle existant (/v1/* ouverts en local, /mcp ouvert en local) ; la doc application.properties
  l'annonce explicitement.
- **allow-remote=true sans jeton** : sur hôte **non-loopback → REFUS** (mesuré campagne E3 :
  `$LASTEXITCODE=1`, message « …requires jingembed.api-token… Bare exposure is refused by
  design » ; campagne D-B : pendant toute la fenêtre de démarrage les sondes /q/metrics
  répondent connexion refusée — **aucune fenêtre d'exposition**). Sur **loopback** avec
  allow-remote=true sans jeton → démarre (early-return de StartupChecks) et /q/metrics → 200
  **localement seulement** (bind loopback → exposition réseau impossible) : comportement
  cohérent, les filtres sont inactifs faute de jeton mais personne d'extérieur ne peut joindre
  le port.
- **allow-remote=true + jeton sur 0.0.0.0** : /q/metrics sans jeton → **401**, /q/health/live →
  200 (mesuré, campagne D-C) — la protection métriques tient sur un hôte réellement exposé.

## M5. Vérification croisée des tests — trous de couverture

**Couvert** (90 tests au total ; inventaire sécurité) :
- `ApiTokenTest` (6) : 401/200 REST, healthz + **ready** exemptés, MCP 401/passe-le-filtre.
- `MetricsQuarkusTest` (5 profils) : shape Prometheus, SmallRye live/ready, batching off,
  **char-limit → 503 + Retry-After: 7 + cause queue_full**, jeton sur /q/metrics (401/200 +
  live ouverte), **R9 chemin custom** (401/200 + ready ouverte).
- `TokenCheckTest` (6), `ModelConfigTest` (5 : repo/file/baseUrl/sha256/intégrité).

**Trous (non corrigés, signalés)** :
1. **Pas de test McpTokenFilter avec root-path MCP personnalisé** — le fix P2 du 12-08 n'a pas
   de test dédié (ApiTokenTest ne teste que `/mcp`). Atténuation : la propriété étant
   build-time, le test nécessiterait un profil QuarkusTest avec la config au build (faisable,
   comme MetricsPathCustom).
2. **Pas de test `requireSafeRevision`** dans ModelConfigTest.
3. **Pas de test des refus StartupChecks** (host non-loopback sans allow-remote ; allow-remote
   sans jeton) — aucun profil QuarkusTest ne sort de 127.0.0.1.
4. **h2c/HTTP2** : aucune sonde automatisée (manuel uniquement, 12-08 et aujourd'hui).
5. **Timing du jeton** : protocole manuel, pas de test de non-régression.
6. « Jeton trop court » : fonctionnalité absente, donc aucun test.
7. Mineur : `/v1/health` (non enrichie) non couverte par ApiTokenTest.

---

## 6. Découvertes collatérales (hors failles)

1. **Propriétés build-time** : `quarkus.mcp.server.http.root-path` **et**
   `quarkus.micrometer.export.prometheus.path` sont fixées au build dans ce jar — les overrides
   runtime sont rejetés avec un WARN explicite et les filtres suivent la valeur build-time
   (cohérence mesurée sur les deux). C'est une découverte qui *renforce* la sécurité (pas de
   contournement runtime possible), mais qui change la façon de tester ces chemins (il faut
   un rebuild — d'où l'intérêt des profils QuarkusTest).
2. **Exit code des refus = 1** (mesuré en direct) — compatible supervision/systemd. (Le `0`
   lu via `Start-Process.ExitCode` en PS 5.1 est un artefact de lecture ; `$LASTEXITCODE` fait foi.)
3. POST sans `Content-Type` → 415 (normal RESTEasy) ; erreurs de désérialisation JSON → 400 —
   comportements standards, sans incidence sécurité.
4. **Pièges outillage (pour les prochains agents)** : le backend « pwsh » est Windows
   PowerShell 5.1 — `HttpClient.Send` absent et `SendAsync().GetAwaiter().GetResult()` bloque ;
   les guillemets imbriqués des arguments natifs sont mangés (corps JSON → toujours
   `--data-binary @fichier`) ; dans un littéral de tableau, `'@' + $var` se scinde en deux
   éléments (précédence — précalculer la chaîne) ; `$pid` est en lecture seule ; `Get-Content
   -Raw` sur fichier vide retourne `$null`. → mémorisé au niveau projet.

---

## 7. Données brutes (docs/passe-perfection-2026-12-08/data/securite-rescan/)

- `statique-verifications.json` — preuves statiques (netty dans le jar, pom, strings de
  classes, trace jar↔HEAD, tests, gitignore).
- `campagne-A.jsonl` + `campagne-A-bodies/` — allow-remote + jeton + override root-path mcp2 :
  19 sondes (401/200/404 par chemin et méthode, health ouverte, CORS OPTIONS) + logs.
- `campagne-A-bis.jsonl`, `campagne-A-ter.jsonl` (+bodies) — /q/metrics avec jeton (311 lignes),
  embeddings POST, **h2c SETTINGS 21 octets**, logs.
- `campagne-A-quater-verbose1.txt` — trace wire curl (preuve du mangling PS 5.1 → 400 à corps
  vide expliqué, serveur sain).
- `campagne-B.jsonl` (+bodies) — 503 + Retry-After 7 + cause queue_full + compteur
  `reason="char-limit"` ; /q/metrics 200 en local sans jeton (M4).
- `campagne-T.jsonl`, `campagne-T2.jsonl`, `campagne-T3.jsonl` — timing jeton (séquentiel /
  entrelacé + CPU / alterné 3000×2).
- `campagne-D.jsonl`, `campagne-D-A2.log`, `campagne-E3.log` — refus de démarrage réels
  (revision evil ; allow-remote sans jeton, exit 1) + WARN CLEARTEXT réel.
- `campagne-E.jsonl` (+bodies) — R9 : override runtime /metrics rejeté (build-time), /metrics
  404, /q/metrics 401 ; MCP initialize avec jeton → 200 + session ; nuances M4 ; exit code.

---

## 8. Blocages / questions pour le lead

1. **TLS (P1 §6.2)** : le code actuel = avertissement seulement. Faut-il durcir (refus de
   démarrer en allow-remote sans TLS/proxy déclaré) ? En l'état, l'exposition claire du jeton
   reste possible par erreur d'exploitation.
2. **Jeton minimum (P3 §6.7)** : non implémenté — à planifier ou à clore explicitement.
3. **Traçabilité du binaire** : le runner jar (00:38) contient du code non commité à sa date —
   reconstruire proprement après `19f21dc` avant toute publication (supply-chain).
4. **Trous de tests §M5** : 4 à combler si l'objectif est une couverture complète des garde-fous
   (McpTokenFilter root-path custom, requireSafeRevision, refus StartupChecks, sonde h2c).
