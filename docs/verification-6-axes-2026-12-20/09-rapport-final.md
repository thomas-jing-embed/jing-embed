# 09 — Rapport final « vérification 6 axes » (2026-12-20/21)

> **Auteur :** lead (fil « Champion »), à partir des 8 rapports d'équipe
> (`docs/verification-6-axes-2026-12-20/01..08`) contre-vérifiés un à un par le lead.
> **Rédigé le 2026-12-21 ~04:45 Europe/Paris.**
> **Porte de sortie :** la communication externe ne démarre qu'après le **GO explicite de
> Thomas** sur ce rapport (décision du 2026-12-20 : « pas de communication tant que
> l'excellence n'est pas vérifiée point par point — un retard est accepté et assumé »).
> **Règles tenues partout :** rien ne s'affirme sans mesure ou source datée ; les résultats
> négatifs sont publiés tels quels ; « signal, pas preuve » sur les petits bancs ;
> « expérimental » pour le rerank ; « plus rapide du monde » jamais revendiqué (interdit
> sans bench public daté TEI/GPU) ; binaire v0.2.3 publié resté **INTACT** (SHA-256
> `f82be2a4…`/`05f4fd3e…` re-vérifiés avant/après chaque campagne et chaque build de test).

---

## 1. Verdict par axe (daté)

### Axe 1 — Performance : **PROUVÉ sur cette machine, non prouvé « du monde » — correctement non revendiqué**
- Chaque cellule du README retracée aux JSON bruts : Jing 2026-12-09 S1 173,8-178,9 ms / S2
  7,41-7,88 t/s / S3 pire 1 170 ms ; TEI 2026-12-11 186,5-202,4 ms ; paire même-jour 13/12
  (Jing v0.2.2 133,7-153,9 ms / 8,80-8,83 t/s vs TEI 197,9-225,3 ms / 4,08-4,42 t/s) —
  **aucun chiffre contredit**. Machine : Ryzen 5 7520U, 16 Go, Windows, CPU only.
- **Campagne fraîche du 2026-12-20 soir sur le binaire gelé** : S1 p50 185-204 ms, S2
  2165-2276 ms, S3 569-930 ms ; A/B même jour gelé (148-167 ms) vs main (166-170 ms) =
  **recouvrement** (pas de régression du chemin dense). Tables 06/12 re-reproduites
  (64c p50 6,99-7,80 s, 0 rejet ; 16c p50 1,95-2,10 s).
- Écarts assumés : S3 12-09 vs 13-12 toujours **inexpliqué** (attribution interdite) ;
  2 tables anciennes sans JSON bruts (note ajoutée au README + re-mesure faite) ; TEI mesuré
  sous Docker/WSL2, fp32, batch cap 8 ; GPU **jamais mesuré** (DirectML = impasse vérifiée).
- Verdict : « n°1 des 5 serveurs mesurés sur cette machine » = PROUVÉ ; « parmi les plus
  rapides du monde » = NON PROUVÉ (une machine, zéro reproduction externe, zéro GPU).
  Sources : [01-axe-performance.md](01-axe-performance.md), [08-rapport-mesures.md](08-rapport-mesures.md).

### Axe 2 — Scalabilité : **mesuré/calculé/théorique séparés — tout ce qui est publié est honnête**
- MESURÉ : C_SLO(p99 ≤ 1 s) = 2 req/s/instance (courbe open-loop 08/12, 18 JSON : 656 ms à
  2 req/s vs 1 389 ms à 3 req/s) ; linéarité même-machine réfutée (duo 0,71-1,05×) ; nginx
  10 r/s + burst 30 **vert en CI** (runs 49331328983 et 50645573491 vérifiés via API GitHub
  le 20/12 — l'API contredit la note « pas vert » de la contre-revue du 15/12) ; bascule
  saturée 90/90 ; Retry-After dynamique 04d9105 (32 % → 70 %, 100 % dès EMA convergée).
- CALCULÉ : ~130 instances pour 1 M d'utilisateurs — refait à la main sous 7 hypothèses
  explicites (1 M inscrits × 5 req/j × pic 3× = 173,6 req/s ÷ 2 req/s × marge 1,5 ≈ 130) ;
  ~0,33-0,38 req/s/cœur ; ~156-169 Go de RAM flotte. Exact sous hypothèses, hypothèses datées.
- THÉORIQUE : « N machines × C » jamais prouvé (E4) ; k8s sans image conteneur ; **E6 drain
  réel toujours non exécuté** (README re-daté 2026-12-20) — tout est déclaré, rien d'implicite.
- Corrections : README (queue_full dynamique, date E6), `TimeoutStopSec=120` dans
  jing-embed.service ; `nginx-fleet-e2e` = P1-C6 avec repli documenté appliqué (config
  flotte validée localement 08/12, CI à câbler — voir 11). Source : [02-axe-scalabilite.md](02-axe-scalabilite.md).

### Axe 3 — Sécurité : **0 P0, 0 claim contredit — 7 claims testés, 12 points sans test (backlog dressé)**
- Pins SHA-256 obligatoires (refus de démarrage testé), exposition nue refusée
  (StartupChecksTest), token REST+MCP+/q/metrics (ApiTokenTest, McpRootPathTokenTest,
  MetricsQuarkusTest), path traversal, caps 64/16K/16/20, 503 causaux testés, CI actions
  épinglées SHA + permissions par job, release v0.2.3 **12/12 assets** (API GitHub, 20/12).
- DNS-rebinding MCP : prouvé par décompilation de quarkus-mcp-server-http 2.1.1 (403
  « Invalid origin », actif par défaut) et **mesuré en sonde** (Origin hostile → 403) ;
  désormais **testé** (CorsAndOriginQuarkusTest, branche code).
- zlib CVE-2026-85091 : OSV ne rattache **aucune** vulnérabilité à onnxruntime 1.32.0 au
  2026-12-20 (3 requêtes `{}`) → « non corroboré, veille maintenue (ORT 1.33) ».
- Netty **4.1.142** effectif (netty-bom avant quarkus-bom) ; Jackson 2.21.8 ; conflit
  Prometheus jvm_gc_pause_seconds non reproduit au scrape 14/12 → rétrogradé veille.
- Corrections (branche code, **149/149 tests verts**) : jeton ≥ 16 caractères, 2 nouvelles
  classes de test (SecurityHeadersQuarkusTest, CorsAndOriginQuarkusTest) + branche
  allow-unpinned testée, `permissions: read-all` racine, assertion « 503 proxy sans
  Retry-After » en CI. **Découverte de la contre-revue V4 Pro : MetricsQuarkusTest ne
  s'exécutait JAMAIS** (classes imbriquées statiques jamais découvertes par surefire — y
  compris dans les 131/131 de main) : ses 8 tests d'intégration (preuve 401/200 de
  /q/metrics protégée, 503 char-limit, healthz capacity=0, smallryeHealth) étaient morts ;
  éclatés en 4 classes top-level et 2 assertions mortes corrigées.
  Backlog : cosign/minisign (P2), mappers 405/415/404 (P2), Dockerfile digest (P2).
  Source : [03-axe-securite.md](03-axe-securite.md).

### Axe 4 — Design : **README EN honnête, 4 accrocs corrigés ; README_ZH bloquant (16 écarts, 4 faux) → session ZH**
- Corrigés ce jour (branche docs) : URL de téléchargement absente, roadmap sans v0.2.3,
  FAQ VPN trompeuse (int8 = HF-only), SHA court Chine → 40 hex + 4 empreintes officielles,
  jpackage 0.2.0 → 0.2.3, cold start harmonisé, table config complétée (2 clés), 404-sur-clone
  soldés (nginx-expose.conf + passe-lancement committés), POSITIONNEMENT « v0.2.0 dense-only »
  corrigé, recette-hybride titrée v0.2.2 + liée depuis le README.
- **README_ZH reste bloquant pour un lecteur chinois** : 16 écarts documentés dont 4
  affirmations fausses (statut « v0.2.1 dense-only », hf-mirror « prévu v0.2.2 », roadmap
  v0.3/v0.4 « à venir » alors que livrés, TEI « 未实测 »). **Propriété de la session ZH**
  (fichier déjà modifié dans son working tree) : les textes de remplacement exacts (Z1-Z16)
  sont livrés dans [04-axe-design.md](04-axe-design.md) §2.2 — à appliquer AVANT le gel 21/12.
- LANCEMENT-CHINE.md : LC1-LC6 à la session stratégie (hf-mirror « prévu », dates dépassées,
  85/85 → 131/131). Source : [04-axe-design.md](04-axe-design.md).

### Axe 5 — Fonctionnel : **GO fonctionnel — aucune promesse ne s'effondre, 1 inexactitude corrigée**
- Les 11 axes vérifiés (engines, config 25/25 propriétés, 12 endpoints, 5 outils MCP,
  validation 400 jamais split, encoding_format + caps, 400 tête absente, 503 causaux,
  recette RRF selftest vert, rerank EXPÉRIMENTAL conforme aux rapports, cap 20 docs + coût
  T20 55,8-59,6 s, zéro télémétrie (revue des 33 LOG.*), en-têtes durcis, AGPL, chemin Chine
  2026-12-12) : tous **PROUVÉS** (code + tests + données datées) ou sondés ce soir
  ([08-rapport-mesures.md](08-rapport-mesures.md) : truncated=true via API, tokens réels,
  gzip, CORS, 413, slots_full 1 s, cap sparse 2048 exactement, DNS-rebinding, mapping env).
- **Inexactitude corrigée** : le binaire PUBLIÉ v0.2.3 sert 511 vecteurs colbert pour 512
  tokens (vecteur EOS nul sur textes courts) avec `truncated=false` à cette frontière —
  désormais écrit noir sur blanc au README (et déjà dans recette-hybride §7).
- Alignement code : REST rejette désormais les entrées blanc-espace comme MCP (branche code).
  Source : [05-axe-fonctionnel.md](05-axe-fonctionnel.md).

### Axe 6 — Plus-value : **quantifiée et bornée — voir le tableau 10 (la base de toute communication)**
- 6 plus-values adossées à des preuves datées et à des limites assumées ; le « 1,27× vs
  FlagEmbedding-CPU » est correctement attribué comme revendication TIERCE non datée et non
  reproduite. « Ce qu'on peut dire / ce qu'on ne doit pas dire » rédigé.
  Source : [06-axe-plus-value.md](06-axe-plus-value.md) et [10-tableau-plus-value.md](10-tableau-plus-value.md).

### Veille concurrentielle (2026-12-20, sources primaires datées)
- **Le delta tient** : personne ne livre « un binaire zéro Python + 3 têtes + MCP natif +
  REST authentifié ». TEI v1.10.1 dense-only (issue #141 ouverte) ; Ollama v0.40.25 sans
  sparse ni MCP (#6230, #7865 ouvertes) ; Xinference v5.1.0 du 20/12 sans MCP serveur ;
  CrispEmbed 3 têtes mais 0 MCP/0 auth ; Vespa colbert-embedder natif = pivot n°4 à
  surveiller. Pivot n°3 renforcé : OpenRouter a retiré son modèle gratuit d'embeddings le
  2026-11-13. **mcpproxy-go : porte vectorielle refermée** (#31 Not planned, mode
  embedding_model disparu de la doc) → canal n°1 de STRATEGIE à re-démontrer.
  Source : [07-veille-2026-12-20.md](07-veille-2026-12-20.md).

---

## 2. Corrections faites (branches dédiées, prêtes à fusionner sur GO)

| Branche | Contenu | Preuve |
|---|---|---|
| `fix/verif6-code` (d5c25f8 → bd6e295 → 2f3c43e, depuis main 3ee3168) | jeton ≥ 16 caractères ; REST isBlank aligné sur MCP ; SecurityHeadersQuarkusTest (nosniff/no-store/gzip/413 socket brute + setSoTimeout), CorsAndOriginQuarkusTest (CORS + DNS-rebinding 403) ; branche allow-unpinned testée ; release.yml `permissions: read-all` + assertion « 503 proxy sans Retry-After » ; **MetricsQuarkusTest éclaté en 4 classes top-level** (E-1 contre-revue : jamais exécuté avant — 8 tests morts ressuscités, 2 assertions mortes corrigées) | **149/149 tests verts** (2026-12-21 ~06:05, `mvn test`, 3 runs) ; jar gelé intact ; aucun changement du chemin d'inférence (le A/B S1 du 20/12 gelé vs main, recouvrement 148-167 vs 166-170 ms, couvre la perf) |
| `fix/verif6-docs` (6dca282 + 685f867, depuis main 3ee3168) | 14 fichiers de documentation publique : README (D1-D16, C1-C5, E1/E2, note 511/EOS, table config, FAQ VPN, téléchargement, Chine 40-hex), POSITIONNEMENT, recette-hybride, jing-embed.service (TimeoutStopSec=120), commit de nginx-expose.conf + passe-lancement (404 soldés) + dossier docs/verification-6-axes-2026-12-20/ (131 fichiers, vers lequel le README corrigé renvoie — les deux commits doivent fusionner ENSEMBLE) | diffs relus ligne à ligne par la contre-revue V4 Pro ; aucun code, aucun artefact du produit (seul `data/campagne/TokenCounts.class`, outil de campagne avec sa source `.java` à côté — inoffensif) |

**Restent volontairement NON fusionnés** (décision de méthode : fusion sur GO explicite de
Thomas uniquement). Aucun push n'a eu lieu.

## 3. Corrections planifiées / backlog

Backlog priorisé daté : [11-backlog-priorise.md](11-backlog-priorise.md). Têtes de file
(ordre complet dans 11) : cosign/minisign + provenance SLSA (avant la prochaine release),
mappers 405/415/404 OpenAI-shaped, Dockerfile digest, E6 drain réel (Linux+nginx+SIGTERM —
valide la valeur 90 s), E4 N machines, campagne GPU datée, worker rerank dédié, README_ZH
(session ZH), banc-zh (décision 23 groupes ou réécriture — toujours ouverte).

## 4. Porte d'honnêteté — récapitulatif des réserves à dire dans TOUTE communication

1. Une seule machine, zéro reproduction externe, zéro GPU mesuré → jamais « plus rapide du monde ».
2. 31 groupes = petit banc → « signal, pas preuve » ; 3 paires non soldées (14/16 non
   tranchées, 24 contestée) ; les 3 gains RRF = égalités départagées par id (marge nulle).
3. Rerank MaxSim = **EXPÉRIMENTAL**, il dégrade (22/26 int8, 23/26 fp32 vs 26/26 RRF).
4. int8 HF-only (Chine = fp32 ModelScope, ×1,5-1,65 plus lent) ; ≥ 8 Go RAM/instance ;
   zéro revenu ; pas de service hébergé.
5. TEI mesuré avec bras attaché (Docker/WSL2, fp32, batch cap 8) ; écart solo **+7 % (11/12)**
   et **22-41 % (13/12, rep à rep (TEI−Jing)/TEI, dérivé des JSON bruts le 2026-12-21)**.
6. E6 drain réel non exécuté ; N machines non prouvé ; chemin Chine jamais testé depuis un
   réseau chinois.

## 5. GO demandé

**Le rapport est soumis à Thomas. Deux décisions lui reviennent :** (a) GO pour fusionner
les branches de correction dans main (puis push avec son accord) ; (b) GO pour démarrer la
communication externe (checklist LANCEMENT-CHINE, HelloGitHub one-shot) — **aucune
communication ne démarre sans ce GO explicite.**

*Rapport final « vérification 6 axes » — lead, équipe Champion, 2026-12-21. Tous les faits
citent leur rapport source (01-08) ; les JSON bruts vivent sous
`docs/verification-6-axes-2026-12-20/data/`.*

---

## Addendum daté (2026-12-21 ~10:45, après décision de Thomas)

**GO fusion + push accordé par Thomas (2026-12-21 ~10:40) ; GO communication REFUSÉ pour
l'instant — aucune communication externe ne démarre.**

- `fix/verif6-code` (d5c25f8 → bd6e295 → 2f3c43e) fusionnée en fast-forward dans main.
- `fix/verif6-docs` (6dca282 → 685f867 → a83773a) fusionnée par merge commit `8ea7c26`
  (aucun conflit — fichiers disjoints).
- **Push exécuté : `3ee3168..8ea7c26 main -> main`** (github.com/thomas-jing-embed/jing-embed).
- main = `8ea7c26` (puis commits d'addendum éventuels) ; la CI se déclenche sur ce push
  (build-test 149 tests, build-gpu, nginx-e2e avec la nouvelle assertion « 503 proxy sans
  Retry-After »).
- Le binaire v0.2.3 publié reste **INTACT** : ces correctifs vivent dans la PROCHAINE
  release (aucun tag, aucune republication).
- Porte de communication : fermée jusqu'au GO explicite futur de Thomas (décision du
  2026-12-21 « pas encore de communication ») ; le rapport 09 + le tableau 10 restent la
  base de toute communication à venir.

**Correction datée 2026-12-21 ~12:10 — GO explicite de Thomas (« (a) GO ») :** le « écart
solo +19-29 % (13/12) » du §4.5 n'était pas reproductible depuis les JSON bruts (détecté
par la contre-revue V4 Pro du 21/12, m-8 — déjà signalé par celle du 20/12, E-2) : la
dérivation rep à rep (TEI−Jing)/TEI donne 22,3 / 40,7 / 37,3 % (poolé 36,3 %). Le §4.5 est
corrigé en « +7 % (11/12) et 22-41 % (13/12, rep à rep, dérivé des JSON bruts) » ; la même
correction est appliquée à `01-axe-performance.md` (réserve 2 du §3). Rien d'autre n'est
modifié dans ce rapport.
