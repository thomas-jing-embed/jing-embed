# 12 — Contre-revue V4 Pro (rapport final + branches de correction)

> **Contre-vérificateur :** contre-revue (V4 Pro, effort max), fil « Champion ».
> **Date :** 2026-12-21 ~05:55 Europe/Paris.
> **Méthode :** lecture seule intégrale — 09-rapport-final.md et 10-tableau-plus-value.md re-contrôlés
> affirmation par affirmation contre 01-08, les données JSON de `data/`, les sources primaires
> (RESULTAT-2026-12-12.md, agent-24-comparatif.md, code src/, release.yml), et `git diff` ligne à ligne
> des deux branches. **Aucune modification de code, aucun commit, aucun push, aucun build, aucun
> serveur** (mission lecture seule). Deux faits externes re-vérifiés via l'API GitHub publique ce matin
> (runs CI 49331328983 et 50645573491). Zéro hallucination : ce qui n'a pas pu être prouvé est marqué
> « non vérifié ».
>
> **État git constaté :** `fix/verif6-code` = d5c25f8 (depuis 3ee3168) ; `fix/verif6-docs` = 6dca282 +
> 685f867 (depuis 3ee3168) ; merge-base = **3ee3168** pour les deux ; `origin/main` = 3ee3168 (aucun
> push des branches ✓) ; binaires gelés intacts (aucun artefact binaire dans aucun des deux diffs).

---

## 1. Verdict exécutif

**NO-GO sur l'état commité actuel — redevient GO AVEC RÉSERVES dès qu'un correctif d'une ligne
(E-1) est appliqué à `fix/verif6-code` et que la suite est re-exécutée verte.**

- **E-1 (BLOQUANT, le seul)** : `fix/verif6-code` contient un **échec de test déterministe**
  (`MetricsQuarkusTest.metricsAvecJeton200`) → la revendication « 141/141 tests verts
  (2026-12-21 04:26) » du rapport final (§2 et §1 axe 3) est **fausse pour le commit cité**.
  Le correctif est trivial et localisé (voir §2). Aucune autre erreur bloquante ni majeure.
- **Tout le reste tient.** Aucun chiffre de 09 contredit par 01-08 ; les campagnes fraîches du
  20/12 sont retracées aux JSON de `data/` ; les 4 empreintes SHA-256 de l'exemple Chine sont
  **identiques caractère par caractère** à RESULTAT-2026-12-12.md ; les 404-sur-clone sont soldés
  (nginx-expose.conf + passe-lancement/ committés) ; le dossier `docs/verification-6-axes-2026-12-20/`
  est **committé** (685f867, 131 fichiers) ; les deux runs CI cités sont **re-vérifiés verts ce matin
  via l'API GitHub** (nginx-e2e + étape « Sondes exemptées » success) ; les deux branches ne se
  chevauchent pas (fusion sans conflit) ; le binaire publié v0.2.3 reste intact.
- Les 7 écarts restants sont MINEURS (E-2 à E-8), tous corrigeables en documentation.

---

## 2. Erreurs et écarts trouvés

### E-1 — BLOQUANT — `MetricsQuarkusTest` : jeton configuré ≠ jeton envoyé → 1 test échoue de façon déterministe ; la revendication « 141/141 verts » est fausse

- **Preuve :** `src/test/java/io/jingembed/MetricsQuarkusTest.java` sur `fix/verif6-code` :
  - L106 : `MetricsToken.Profile` configure `"jingembed.api-token", "secret-test"` (11 caractères) ;
  - L117 : `metricsAvecJeton200` envoie `Authorization: Bearer shared-secret-test-1234` et attend `200`.
  - `MetricsTokenFilter` (src/main/java/io/jingembed/metrics/MetricsTokenFilter.java L31-43) :
    `allowRemote=true` + token configuré non-blanc → `TokenCheck.authorized(...)` compare le jeton
    d'en-tête au jeton **configuré**. `TokenCheck` (src/main/java/io/jingembed/api/TokenCheck.java) =
    `MessageDigest.isEqual` strict → « shared-secret-test-1234 » ≠ « secret-test » → **401**.
  - Le test attend `statusCode(200)` → **FAIL garanti, indépendant de la machine**.
  - Le diff `3ee3168..d5c25f8` montre la mise à jour du jeton **envoyé** dans `MetricsToken` (hunk
    @@ -114) et du jeton **configuré** dans `MetricsPathCustom` (hunk @@ -134) — mais la config de
    `MetricsToken` (L106) a été oubliée. Sur main, config et envoi étaient tous deux « secret-test »
    (vert) ; c'est donc une **régression introduite par la branche**.
- **Conséquence :** la suite de la branche ne peut pas être verte (141 run, ≥ 1 failure) ; la fusion
  casserait `build-test` en CI. Les mentions « 141/141 tests verts (2026-12-21 04:26) » de
  [09-rapport-final.md](09-rapport-final.md) L62-63 et L117 et « 141/141 » de L117 sont **réfutées
  pour le commit d5c25f8**. Aucun log `mvn` de la branche n'existe dans le workspace (seul le log
  131/131 de main est committé sous `data/`), donc aucune trace de cette exécution.
- **Correctif exact :** remplacer `"secret-test"` par `"shared-secret-test-1234"` à la L106, committer
  sur la branche, re-exécuter la suite complète (141 run, 0 failure attendu — comptage ci-dessous) et
  re-vérifier les SHA des jars gelés après le run.
- **Cohérence du comptage 141 (pour info) :** main = 131 tests (log `data/01-mvn-test-main-20261220-222409.log`,
  rapport 08 §B) + 10 nouveaux @Test dans la branche (CorsAndOriginQuarkusTest ×5, SecurityHeadersQuarkusTest ×3,
  ExecutionProviderTests +1, EmbeddingsResourceTest +1) = **141** ✓. Le compte est juste ; c'est le
  « 141/141 **verts** » qui est faux tant qu'E-1 n'est pas corrigé.

### E-2 — MINEUR — « écart solo ≈ 7-19 % » n'est pas fidèle à la source (borne haute 29 % tombée)

- [09-rapport-final.md](09-rapport-final.md) L139 : « TEI mesuré avec bras attaché (Docker/WSL2, fp32,
  batch cap 8) et écart solo ≈ 7-19 %. »
- Source : [01-axe-performance.md](01-axe-performance.md) L69 : « l'écart S1 n'est que de **+7 %
  (12-09) à +19-29 % (13/12)** ». La compression « 7-19 % » perd la borne 29 % et transforme une
  fourchette en point bas. (NB honnêteté : la fourchette de l'axe lui-même est difficile à dériver des
  JSON — par (TEI−Jing)/TEI rep à rep je trouve ≈ 22-41 % sur la paire du 13/12 — mais la cohérence
  final↔axe est rompue, c'est cela qui est relevé.) À réaligner sur la formulation de l'axe.

### E-3 — MINEUR — « Les 3 têtes de file » liste 8 items ; étiquetage backlog relâché

- [09-rapport-final.md](09-rapport-final.md) L125-129 : « Les 3 têtes de file : » suivies de 8 items.
  [11-backlog-priorise.md](11-backlog-priorise.md) met en P2 n°1-3 : cosign/SLSA, mappers 405/415/404,
  **Dockerfile digest** (absent de la liste du final), E6 en P2 n°4.
- L47-48 de 09 décrit `nginx-fleet-e2e` comme « backlog P2 » alors que 11-backlog le porte en **P1-C6**
  (avec repli « validée localement, CI à câbler » — appliqué). Substance juste, étiquettes à harmoniser.

### E-4 — MINEUR — « 3 nouveaux tests de sécurité » : comptage ambigu

- [09-rapport-final.md](09-rapport-final.md) L62-63 et L117 : la branche ajoute en réalité **2 classes
  de test** (8 @Test) + **1 méthode** (branche allow-unpinned) = 9 tests nouveaux. « 3 » désigne des
  regroupements (2 classes + 1 branche), pas des tests. Reformuler (« 2 nouvelles classes de test +
  branche allow-unpinned testée ») pour éviter tout malentendu sur la couverture.

### E-5 — MINEUR — La branche docs comporte DEUX commits ; le second (685f867) n'est cité nulle part ; « aucun binaire » à nuancer

- [09-rapport-final.md](09-rapport-final.md) L118 ne mentionne que 6dca282. La branche porte aussi
  **685f867** (dossier `docs/verification-6-axes-2026-12-20/`, 131 fichiers), vers lequel le README
  corrigé renvoie (note C3 → `08-rapport-mesures.md`). Le dossier **est committé** (vérifié
  `git ls-tree 685f867`) → **aucun 404**, mais un lecteur qui ne fusionnerait que « 6dca282 » (ou un
  cherry-pick) casserait le lien. À citer dans la table §2.
- « aucun code, aucun binaire » (L118) est vrai pour le produit, mais 685f867 committe
  `data/campagne/TokenCounts.class` (2 764 o) — artefact d'outillage de campagne, avec son `.java`
  source à côté. Inoffensif (pas du produit, pas le binaire publié), à préciser pour la rigueur.

### E-6 — MINEUR — README (branche docs) : « ≥ 16 chars » = dépendance croisée vers la branche code ; phrase loopback imprécise

- Ligne de la table de config `jingembed.allow-remote` : « requires `jingembed.api-token` (≥ 16 chars),
  otherwise startup refuses. On loopback this setting has no effect (no token required) ».
- (a) Le « ≥ 16 chars » n'existe que dans `fix/verif6-code` (StartupChecks) — **non fusionnée**. Si la
  branche docs était mergée seule, le README sur-vendrait une règle non appliquée. → Les deux branches
  doivent fusionner ensemble (elles sont conçues pour cela, cf. §3).
- (b) « no token required » sur loopback n'est vrai que si **aucun** token n'est configuré : avec
  `allow-remote=true` + token (même en loopback), `ApiTokenFilter`/`McpTokenFilter`/`MetricsTokenFilter`
  exigent le jeton (mesuré : 08-rapport-mesures §5.7). Formulation à préciser.

### E-7 — MINEUR — 10-tableau-plus-value : URLs promises absentes ; garde-fou Xinference/XMCP perdu

- [10-tableau-plus-value.md](10-tableau-plus-value.md) L5-6 promet « les faits web portent leur date de
  vérification (2026-12-20) **et leur URL** » — le tableau ne porte **aucune URL** (elles vivent dans
  06-axe-plus-value §5 et 07-veille). Soit ajouter les URLs, soit corriger l'en-tête.
- La liste « ne DOIT PAS dire » (8 items) a perdu l'item n°7 de
  [06-axe-plus-value.md](06-axe-plus-value.md) §4 (« Xinference n'a pas de MCP » sans la précision
  XMCP/intégrations tierces) — garde-fou affaibli, à rétablir (ou lister explicitement 06 comme
  référence complète).
- Tout le reste du tableau est **conforme** : PV2 vs agent-24-comparatif (3,4-7,1 vs 1,1-1,7 t/s ;
  p99 9,1 s vs ~70 s ; ~15 requêtes perdues à 64 conc) ✓ ; PV3 vs perf-comparatif ✓ ; PV6 attribution
  tierce ✓ ; limites transversales couvrent les 9 limites de 06 ✓.

### E-8 — MINEUR — Vigilance flaky CI (tests nouveaux, non bloquants)

- `CorsAndOriginQuarkusTest.mcpOriginLocalPasse` / `mcpSansOriginPasse` assertent `not(403)` : robuste
  mais faible (un 500 passerait). Acceptable ; à durcir un jour (attendre 200/400 connus).
- `SecurityHeadersQuarkusTest.corpsAuDelaDe4MoRefuse413` : lecture de la ligne de statut en socket
  brute sans timeout JUnit — si Vert.x changeait de comportement (attente du corps complet avant 413),
  le test **bloquerait** au lieu d'échouer. Comportement actuel mesuré par l'équipe (piège QuarkusTest
  413 documenté au journal du 21/12) ; risque faible, mais ajouter un `socket.setSoTimeout(...)` serait
  prudent.

---

## 3. Vérification des branches, par fichier modifié

### 3.1 `fix/verif6-code` (d5c25f8, 11 fichiers, aucun binaire)

| Fichier | Contrôle | Verdict |
|---|---|---|
| `config/StartupChecks.java` | Filtre `!isBlank() && length() >= 16` correct ; la vérification reste gated sur hôte non-loopback (`isLoopback` → return avant) → comportement mesuré du 20/12 conservé ; message cohérent | ✅ correct |
| `api/EmbeddingsRequest.java` | `isEmpty()` → `isBlank()` sur les deux branches (chaîne unique + liste) ; messages « blank string » / « blank entry » cohérents entre eux et avec les tests ; alignement MCP (déjà isBlank) réalisé | ✅ correct |
| `ApiTokenTest.java`, `McpRootPathTokenTest.java` | Jeton `secret-test` → `shared-secret-test-1234` partout (config ET envoi) | ✅ correct |
| `MetricsQuarkusTest.java` | `MetricsToken.Profile` L106 resté « secret-test » alors que L117 envoie « shared-secret-test-1234 » → 401 ≠ 200 | ❌ **E-1 (BLOQUANT)** |
| `StartupChecksTest.java` | « court1234567 » (12) refusé, « 0123456789abcdef » (16) accepté — bornes correctes | ✅ correct |
| `EmbeddingsResourceTest.java` | Message aligné (« blank entry ») + nouveau test whitespace ; aucun test résiduel de l'ancien message (« empty string ») trouvé (grep exhaustif) | ✅ correct |
| `ExecutionProviderTests.java` | Branche allow-unpinned : signature `OnnxEmbeddingEngine.load(...)` vérifiée (15 paramètres, ordre conforme) ; fichiers bidons locaux → aucun réseau ; assertion = l'échec ne doit PAS être le refus d'empreinte | ✅ correct |
| `SecurityHeadersQuarkusTest.java` | Port via `@TestHTTPResource` (URL du serveur de test Quarkus) ✓ ; 413 en socket brute conforme au comportement mesuré (Content-Length > limite → 413 dès les en-têtes) ; nosniff/no-store/gzip conformes aux sondes du 20/12 | ✅ correct (vigilance E-8) |
| `CorsAndOriginQuarkusTest.java` | Statuts attendus **justes** : CORS Quarkus renvoie 403 pour origine non listée (sondé : OPTIONS hostile → 403, sans ACAO) ; DNS-rebinding MCP → 403 « Invalid origin » (sondé : initialize Origin evil → 403) ; localhost/sans Origin → pas de 403 (sondé : 200 + session). Risque flaky faible : tout est mesuré, `not(403)` tolérant | ✅ correct |
| `.github/workflows/release.yml` | **Parsing awk correct** : `uniq -c` produit 3 colonnes (« count code ra »), `awk '$2==200 {s+=$1}'` somme correctement ; `ra503==0` asserté. Pas de course de pipeline (le `sort` attend l'EOF des 60 sous-shells qui tiennent le pipe). `permissions: read-all` racine **n'écrase pas** les blocs par job (build-test/build-gpu/nginx-e2e `contents: read`, release `contents: write` — la précédence job l'emporte). Risque de flake : un 503 **serveur** (avec Retry-After) traversant nginx ferait échouer `ra503==0` — improbable avec le moteur hash + requêtes triviales (aucun 503 serveur dans les 2 runs vérifiés) | ✅ correct |

- **Binaire publié v0.2.3 : INTACT ✓** — le diff ne touche que du code source, des tests et le
  workflow ; aucun chemin d'inférence modifié (validation d'entrée + démarrage uniquement) ; la
  couverture perf par l'A/B S1 du 20/12 (148-167 vs 166-170 ms, recouvrement) est légitime.

### 3.2 `fix/verif6-docs` (6dca282 + 685f867, 14 fichiers de doc + dossier de vérification)

| Fichier | Contrôle | Verdict |
|---|---|---|
| `README.md` (130 lignes) | **D1-D16 toutes appliquées et fidèles** (roadmap v0.2.3 ✓, FAQ VPN ✓, section Download ✓, jpackage 0.2.3 ✓, cold start 8,0-11,7 s ✓, table config +2 clés ✓, 228 MB/217 MiB ✓, backtick ✓, « D2 » ✓, lien STRATEGIE ✓, lien recette ✓, 570/592 ✓, parenthèse 8858 ✓, MCP 2.1.1 ✓, cos 0,98 ✓). **C1-C5** appliqués (notes 11-30/12-06, attribution 9,3 t/s, matrices 13/12, double 16c). **E1/E2** appliqués (queue_full dynamique 7-60 s conforme à `DynamicBatchingEngine.dynamicRetryAfter` [7,60] ; date E6 → 2026-12-20). **Note 511/EOS** conforme au texte exact de 05-axe-fonctionnel §3.1 | ✅ correct |
| Exemple Chine (README L~118) | Révision `e44369c5623cc146f016da906583db4ee0e3488d` (40 hex) + **4 empreintes SHA-256 identiques caractère par caractère à RESULTAT-2026-12-12.md L16-24** ✓ ; ALLOW_UNPINNED supprimé au profit d'EXPECTED_SHA256 ✓ | ✅ correct |
| `docs/POSITIONNEMENT.md` | P1 (dense-only corrigé, ré-édité 2026-12-21) ✓, P2 (État livré v0.2.3) ✓, P3 (HF par défaut) ✓, P4 (Lancement Chine) ✓ | ✅ correct |
| `docs/recette-hybride.md` | R1 titre (v0.2.2) ✓, R2 pied de date ✓, R4 coûts T20 ✓, R3 (liée depuis le README) ✓ | ✅ correct |
| `docs/deploy/jing-embed.service` | `TimeoutStopSec=120` ajouté (scal E3) — le défaut systemd 90 s ne coupe plus le drain à la limite de `quarkus.shutdown.timeout=90s` | ✅ correct |
| `docs/deploy/nginx-expose.conf` + `docs/passe-lancement/` (9 fichiers) | **Committés** → les liens LC1/LC2 de LANCEMENT-CHINE.md résolvent (404 soldés). Contenus = fichiers pré-existants gelés, pas de réécriture (LC3-LC6 restent à la session stratégie, cohérent avec 09 L78-79) | ✅ correct |
| `docs/verification-6-axes-2026-12-20/` (131 fichiers) | **Committé en 685f867** ✓ → le lien README → `08-rapport-mesures.md` résout. `README_ZH.md` **non** touché par la branche (cohérent avec « propriété session ZH », working tree `M`) | ✅ correct |
| Liens | Tous les liens nouveaux vérifiés via `git ls-tree` : LANCEMENT-CHINE.md, RESULTAT-2026-12-12.md, recette-hybride.md, hybrid.mjs, STRATEGIE.md, release.yml, 08-rapport-mesures.md — **aucun lien mort introduit** | ✅ correct |

### 3.3 Cohérence croisée des deux branches

- Même base (merge-base = **3ee3168**) ✓ ; **aucun fichier en commun** (11 fichiers code/workflow vs
  14 fichiers doc + dossier) → fusion **sans conflit** ✓.
- Dépendance unidirectionnelle : le README (docs) documente le « ≥ 16 chars » (code) → fusionner les
  deux branches dans le même cycle (E-6).

---

## 4. Points non vérifiables (et pourquoi)

1. **Exécution réelle de la suite sur `fix/verif6-code`** : ma mission interdit tout build. L'échec
   E-1 est établi par analyse statique (code du filtre + TokenCheck + test), pas par exécution — mais
   il est déterministe. Aucun log `mvn` de la branche n'existe dans le workspace (globs exhaustifs) :
   l'exécution « 04:26 » du lead n'est pas traçable et, pour le commit cité, contredite.
2. **Faits web de 07-veille** (issues GitHub, releases concurrentes, Xinference v5.1.0, OSV/zlib) :
   non re-vérifiés par moi, **sauf** les deux runs CI (49331328983 et 50645573491) re-vérifiés ce
   matin via l'API GitHub → conformes (nginx-e2e success + étape « Sondes exemptées » success, head_sha
   a5f324a et 3ee3168). Datés par l'agent veille, à re-dater avant chaque communication (règle déjà écrite).
3. **Sondes et campagnes du 20/12** : JSON présents, horodatés et cohérents entre eux ; non re-exécutés
   par moi.
4. **SHA des jars gelés** : je vérifie l'**absence de toute modification** des artefacts dans les deux
   diffs (aucun fichier binaire) ; le re-hash local du jour est attesté par
   `data/00-integrite-2026-12-20.json` (f82be2a4… ✓, 05f4fd3e… ✓, avant/après chaque campagne).

---

## 5. Ce qu'il manque pour le GO

1. **[BLOQUANT]** Corriger `MetricsQuarkusTest.java` L106 (« secret-test » → « shared-secret-test-1234 »)
   sur `fix/verif6-code`, committer, re-exécuter la suite complète (141 run / 0 failure attendu),
   re-vérifier les SHA des jars gelés après le run.
2. **Corriger le rapport final** : remplacer « 141/141 tests verts (2026-12-21 04:26) » (L62-63, L117)
   par la preuve réelle post-correction, et appliquer E-2 à E-6 (une phrase ou deux chacun).
3. **Recommandé avant communication** : E-7 (URLs du tableau 10 + garde-fou Xinference) ; E-8
   (setSoTimeout sur la sonde 413) ; préciser dans la table §2 de 09 que la branche docs = 6dca282 + 685f867.
4. **Respect de la porte :** rien ne communique sans GO explicite de Thomas — état constaté conforme
   (branches non fusionnées, non poussées ; `origin/main` = 3ee3168). Rappel des réserves à dire dans
   toute communication : une seule machine / « signal, pas preuve » (31 groupes) / rerank EXPÉRIMENTAL /
   int8 HF-only / E6 non exécuté / jamais « plus rapide du monde ».

*Contre-revue V4 Pro — agent contre-revue, équipe Champion, 2026-12-21 ~05:55 Paris. Lecture seule ;
aucun fichier modifié hors ce rapport.*

---

## 6. Résolution par le lead (2026-12-21, ~06:10 puis 09:40)

| Écart | Résolution datée | Preuve |
|---|---|---|
| **E-1 (BLOQUANT)** | Corrigé au-delà du correctif d'une ligne : le jeton L106 a été aligné, ET la cause racine a été traitée — **MetricsQuarkusTest n'était JAMAIS exécuté** (classes imbriquées statiques non découvertes par surefire : absent des logs « Running » de main ET de la branche, aucune entrée surefire-reports, somme des rapports = 141 sans lui). Les 8 tests morts (dont la preuve 401/200 de /q/metrics protégée) ont été éclatés en 4 classes top-level ; 2 assertions mortes révélées ont été corrigées (`jvm_memory_committed_bytes` — nom réel du binder JVM ; SmallRye Health par chemin JSON — pretty-print avec espaces). La revendication « 141/141 » était donc fausse DEUX FOIS : le jeton aurait fait échouer le test, et le test ne tournait pas du tout. Commits `bd6e295` + `2f3c43e` sur la branche. | `mvn test` sur la branche : **149/149 verts** (3 runs 2026-12-21 : 06:00 → 06:05 → 06:07), jars gelés `f82be2a4…`/`05f4fd3e…` intacts après chaque run |
| E-2 | 09 §4.5 réécrit : « écart solo **+7 % (11/12) à +19-29 % (13/12)** » | diff 09 |
| E-3 | « Les 3 têtes de file » → « Têtes de file (ordre complet dans 11) » + Dockerfile digest ajouté ; Axe 2 : `nginx-fleet-e2e` = « P1-C6 avec repli documenté appliqué » | diff 09 |
| E-4 | « 3 nouveaux tests de sécurité » → « 2 nouvelles classes de test + branche allow-unpinned testée » | diff 09 |
| E-5 | Table §2 : branche docs = « 6dca282 + 685f867 » (fusion ENSEMBLE précisée) ; note `TokenCounts.class` (outil de campagne avec source `.java`, inoffensif) | diff 09 |
| E-6 | (a) note « les deux commits/les deux branches doivent fusionner ensemble » ajoutée à 09 ; (b) README : phrase loopback précisée (« with no token configured… ; with a token configured (even on loopback), REST/MCP/metrics require it ») | diff README |
| E-7 | 10 : en-tête corrigé (URLs → 06 §5 + 07) ; garde-fou Xinference/XMCP rétabli (item 7 de « ne pas dire ») | diff 10 |
| E-8 | `socket.setSoTimeout(5000)` ajouté à la sonde 413 (échouer plutôt que pendre) + mention ; `not(403)` conservé (accepté, durcissement futur en backlog) | commit `2f3c43e`, suite verte |

**Verdict après résolution : GO AVEC RÉSERVES — les réserves étant les limites assumées du
produit (§5 du rapport final), pas des blocages de correction.** Soumis à Thomas pour GO
explicite (fusion des branches + communication).
