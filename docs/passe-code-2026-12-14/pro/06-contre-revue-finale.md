# 06 — Contre-revue finale de la passe code 2026-12-14 (session lead)

**Auteur :** lead (contre-expertise finale). **Dates :** 2026-12-15 (état vérifié au
2026-12-14 17h50 + contrôles indépendants du 15/12). **Méthode :** lecture du diff des
22 commits (`29d8079..a5f324a`) un par un, attaque de chaque P0/P1/P2 et de ses preuves,
relecture des JSON bruts, relance indépendante (`mvn package` + une mesure de contrôle),
vérification CI/GitHub/cohérence publique. **Zéro modification de code, zéro commit,
zéro push, zéro tag, zéro release.** Preuves de cette session : `../contre-revue/`
(`controle-coldstart.json`, script, corps v0.2.2 extrait) + `pro-contre-revue-mvn.log`.

---

# VERDICT : GO AVEC RÉSERVES — le 22/12 doit partir sur un tag v0.2.3 (a5f324a), pas sur v0.2.2 inchangé.

- **GO AVEC RÉSERVES** pour un lancement 22/12 sur **v0.2.3 tagué sur `a5f324a`** (125/125
  tests, CI verte, les 2 P1 et 8 P2 réglés ou tranchés, mesures réconciliées) — sous les
  réserves R1-R5 du §9 (E6 non exécuté, rerank head-of-line, textes ZH, dossier de preuves
  non committé, claims du corps v0.2.2 à remplacer).
- **NO-GO pour lancer sur v0.2.2 inchangé.** Trois raisons prouvées ci-dessous : (1) le
  corps de release v0.2.2 (actuellement « Latest ») contient des affirmations **réfutées
  par les mesures du 14/12** (truncation « never silent » fausse sur le pré-découpage ;
  « 1.24 GB not reproduced » alors que 1,24 Go = repos avec warmup réduit ; 8,69-8,70 Go
  présentés « after model load » alors que c'est APRÈS un lot 64×512) ; (2) le binaire
  v0.2.2 embarque le bug C-C2 (stringification silencieuse des scalaires) et l'arrêt non
  propre C-A2 ; (3) le README au tag v0.2.2 promet « ~1,1-1,3 Go » de native pour un
  binaire qui repose à **4,45 Go** privé (mesuré T18).

---

## 1. Recommandation : v0.2.2 ou v0.2.3 pour le 22/12 ?

### Option A — lancer v0.2.2 (release actuelle, tag `2febb54`)

| | Détail |
|---|---|
| Avantages | Zéro travail technique ; assets 12/12 déjà en place ; CI prouvée (98/98) ; c'est l'artefact que les premiers utilisateurs ont déjà téléchargé. |
| Risques | Livre au public les défauts connus et maintenant corrigés sur main : **C-C2** (résultats faux silencieux sur token arrays), **C-A2** (fermeture de session ONNX sous worker en pleine inférence → OrtException/crash natif possible au SIGTERM), **C-C3** (troncature silencieuse des textes répétitifs >4 096 car., en contradiction avec sa propre release note « Truncation is no longer silent »), warmup plein (repos 4,45 Go, cold start 152-157 s), MCP 2.1.0. |
| Cohérence publique | **Rompue** : le corps v0.2.2 (Latest) et le README au tag contiennent des chiffres que T18 a réfutés (mémoire) et une promesse que le binaire ne tient pas (truncation). Lancer là-dessus = publier en connaissance de cause des affirmations fausses — contraire à la règle maison « rien ne s'affirme sans mesure ». |
| Coût | Nul en apparence, mais nécessiterait au minimum une réécriture du corps v0.2.2 et du README_ZH pour corriger les claims — sans corriger le binaire lui-même (C-C2, C-A2, C-C3 y restent). |

### Option B — taguer v0.2.3 sur `a5f324a` avant le 22/12 (RECOMMANDÉ)

| | Détail |
|---|---|
| Avantages | Les 22 commits livrés : C-C2, C-A2 (+`quarkus.shutdown.timeout=90s`), C-C3, C-A1/A3/A4/A5/A6, C-C1/C-C6/C-C4, C-E1, C-H3, C-I3, C-D4 (MCP 2.1.1), C-G1 (tests MCP en CI), C-J1 (sonde exemptée), Q4/Q8 docs ; 125/125 tests ; cold start ~9-12 s ; repos 1,24 Go ; README EN honnête et réconcilié ; release notes v0.2.3 peuvent corriger les claims v0.2.2 (mémoire, truncation, cold start). |
| Risques | Nouveau comportement mesurable : 1er appel court +~0,3-0,5 s une fois (mesuré : 520-785 ms puis 169-394 ms ; mon contrôle du 15/12 : 242 ms puis 166 ms — pas de mur). Arrêt = durée du lot courant (≤ ~60-90 s pire cas) — borne documentée, valeur 90 s **non validée par E6** (jamais exécuté). CI release : pièges connus (jambe macOS annulable → `fail-fast:false` OK ; « Set as latest » à surveiller ; corps vide à remplir). |
| Coût avant le gel 21/12 | Release notes v0.2.3 EN/ZH (2-3 h) ; mise à jour README_ZH par sa session propriétaire (hf-mirror refusé, mémoire/cold start) (1-2 h) ; commit du dossier `docs/passe-code-2026-12-14/` (5 min — le README y renvoie, sinon 404 sur un clone) ; push du tag → CI (build-test 125 + gpu + nginx-e2e + release 12/12 assets, ~30-45 min de runner) ; vérification 12/12 + Latest (15 min). **Total ≈ 1 journée, compatible avec le gel du 21/12.** |

**Recommandation : Option B (v0.2.3).** Le surcoût est petit et entièrement faisable
avant le gel ; l'option A livre au public des défauts connus ET des affirmations réfutées.

### Critères C1-C6 du 13/12 (équivalent pour v0.2.3) — état vérifié

| # | Critère | État au 2026-12-15 | Verdict |
|---|---|---|---|
| C1 | Tag + CI verte | CI verte sur `a5f324a` (run 49331328983, headSha vérifié) ; le tag déclenchera le même pipeline (schéma prouvé par v0.2.2, run 49038366576) | ✅ après tag |
| C2 | 12/12 assets + Latest | Release job `release.yml` produit les 12 assets (matrice 3 OS × 2) ; à vérifier après le tag (piège jambe macOS connu, `fail-fast:false` en place) | ⏳ après tag |
| C3 | 0 P1/P2 sécurité | Passe code : aucun nouveau P0/P1/P2 de sécurité ; C-D1 (rerank) documenté comme limite, accès jetonné ; MCP 2.1.1 (CVE inapplicable, gratuit) | ✅ |
| C4 | Textes | README EN (main) = fait et honnête ; release notes v0.2.3 EN/ZH **à écrire** ; pitch HelloGitHub existant reste valable (le produit ne change pas de promesse) | ⏳ notes v0.2.3 |
| C5 | About + note macOS | About/topics remplis (vérifié API GitHub) ; pas de note macOS obsolète dans le corps v0.2.2 ; le nouveau corps v0.2.3 ne devra pas en introduire | ✅ |
| C6 | Rapports relus/contre-lus | C'est l'objet de cette contre-revue (conclusions au §3-§6) | ✅ |

---

## 2. Les 22 commits — vérification un par un

Tous lus en diff intégral. Périmètre : 23 fichiers, tous attendus. Aucun secret
(scan du diff complet : 0 hit). Aucune dépendance nouvelle ; seule exception pré-approuvée :
`mcp.version` 2.1.0 → 2.1.1 (`b112cd7`). Aucun fichier des autres sessions (README_ZH,
STRATEGIE, LANCEMENT-CHINE, nginx-expose.conf, passe-lancement/, cursus/, formation-maths/,
.docx) touché. `pro/` et `flash/` jamais commités (non suivis — voir §10).

| Commit | Tâche | Contenu vérifié | Test discriminant | Verdict |
|---|---|---|---|---|
| `9f40246` | T1 C-C1 | message 400 « float » au lieu de « null » | rouge (« null ») → vert, 99/99 | ✅ |
| `ad55711` | T2 C-C6 | écho `encoding_format` borné à 64 chars + « …(tronqué) » | rouge (200 chars réémis) → vert | ✅ |
| `f38ca46` | T3 C-C3 | `preTruncate` + drapeau `truncated` dès la coupe | 4 tests unit sans modèle + smoke réel T19 (16 384×« a » → `truncated=true`) | ✅ |
| `36baf0f` | T4 C-C4 | `/v1/models.created` stable (instant du bean) | rouge (deux `created` différents) → vert | ✅ |
| `38a8ef1` | T5 C-A5 | Retry-After divisé par `maxBatchFor(head)` | rouge (7 au lieu de ≥10/≥15) → vert ; durci anti-flake dans `a8e00e6` (3 runs) | ✅ |
| `f4895d5` | T6 C-A6 | contrôle de taille AVANT découpage (dense + têtes) | rouge (IndexOutOfBounds) → vert ×2 tests | ✅ |
| `9272fb4` | T7 C-A4 | re-check `running` après `offer` + retrait + SHUTTING_DOWN | rouge (submit bloqué >2 s) → vert ×3 runs (500 itérations) | ✅ |
| `46484ba` | T8 C-H3 | 5 sites `LOG.errorf(e, …)` | 109/109 (diff exact de 5 lignes, BOM retiré) | ✅ |
| `312274f` | T9 C-I3 | validation `rss-refresh-seconds ≥ 1` + `waitFor(30 s)` | rouge (méthode absente) → vert | ✅ |
| `b112cd7` | T10 C-D4 | pom : `mcp.version` 2.1.1 (+THIRD-PARTY-NOTICES) | 110/110 ; smoke MCP 14/14 en T19 | ✅ |
| `e2d1ffd` | T11 C-J2 | `timeout-minutes` 45/45/45/120 | YAML relu ; validé par la CI du push | ✅ |
| `a6f81db` | T12 C-J3 | URL `Documentation=` systemd corrigée (1 ligne) | relu | ✅ |
| `a8e00e6` | T13 C-A2 | `close()` : `join()` sans timeout, délégué fermé APRÈS le worker ; `quarkus.shutdown.timeout=90s` ; README « Graceful shutdown » | rouge (close rendait la main à 10 s < lot 11,5 s) → vert ×3 ; câblé au shutdown via `DelegatingEmbeddingEngine.@PreDestroy` | ✅ |
| `ac54c45` | T14 C-A1/A3 | admission atomique (`accumulateAndGet` + rollback) ; décompte par l'OUVRIER aux 5 sites (l.248/280/291/331/356) ; invariant « file vide ⇒ compteur 0 » | rouge (texte mort non compté) → vert ; +2 tests garde (vidange, 16 threads) | ✅ (audit complet du runLoop fait, pas de double décompte trouvé) |
| `326a41c` | T15 C-G1 | `McpToolsQuarkusTest` : 10 tests JSON-RPC RÉELS sur `/mcp` (initialize → tools/list | tools/call), pas de mock | 124/124 ; vert en CI | ✅ |
| `6aa5b56` | T16 C-J1 | 3 `location =` exemptées dans `nginx.conf` + pas CI « Sondes exemptées sous flood » | CI verte (flood rejected=29 → limiter actif ; sondes 3/3) | ✅ (faiblesse mineure : le flood propre au pas sondes n'est pas prouvé actif pendant les sondes — course de timing) |
| `349ca53`+`d9c582e` | Q8 | `scripts/push-public.ps1` archivé + bannière NE PAS EXÉCUTER | relu | ✅ |
| `266b635` | Q3 C-E1 | message d'intégrité enrichi : chemin absolu + commande de purge `del`/`rm` | test étendu (chemin, Delete it, del, rm) | ✅ |
| `8dd4cd4` | Q4 | README : `hf-mirror.com` refusé, int8 en Chine = HF+VPN, sinon fp32 ModelScope ; allowlist inchangée (0 occurrence dans src/) | relu | ✅ |
| `9264a00` | Q1 C-C2 | `texts()` rejette Number/Boolean (fini la stringification) | `embeddingsRejectScalarEntries` + `tokenArrayEntriesAreRejected` remplacent l'ancien test qui codifiait le défaut ; 125/125 | ✅ |
| `a5f324a` | Q2 C-B1 | `warmup()` = 1 texte court + README réconcilié (mémoire, cold start, S1, rerank) | mesures Q2/T18/T20/T21 (voir §3) | ✅ |

## 3. P0/P1/P2 — statut avec preuve

**P0 : aucun** (jamais eu — confirmé : aucun P0 n'apparaît dans les 22 commits).

| ID | Sévérité | Statut | Preuve (commit · fichier:ligne · test · mesure) |
|---|---|---|---|
| C-A2 | P1 | **Corrigé** | `a8e00e6` · `DynamicBatchingEngine.close()` l.542-567 (`join()` sans timeout, délégué après worker) + `application.properties` l.14 (`quarkus.shutdown.timeout=90s`) · test `closeWaitsForTheWorkerBeforeClosingTheDelegate` (lot 11,5 s > ancien join 10 s, rouge→vert ×3) · câblage vérifié : `DelegatingEmbeddingEngine` `@PreDestroy` l.227-231 ferme le `DynamicBatchingEngine` |
| C-B1 | P1 | **Mesuré + tranché** | T18 (2 runs × 2 variantes, `T18-synthese.json`) + Q2(a) `a5f324a` · attribution : repos 4,45 Go (warmup plein) / 1,24 Go (réduit) ; 8,69-9,11 Go = APRÈS lot dense 64×512, jamais au repos · mon contrôle 15/12 : repos private 1 252 Mo ✓ |
| C-A1/A3 | P2 | **Corrigé** | `ac54c45` · admission atomique l.162-168, décompte ouvrier l.248/280/291/331/356 · test `timedOutItemStillCountsAgainstTheCharBudget` (rouge→vert) + 2 gardes · audit runLoop complet : invariant tient, aucun chemin de double décompte |
| C-C2 | P2 | **Corrigé (Q1a)** | `9264a00` · `EmbeddingsRequest.texts()` · tests 400 explicites (2) · 125/125 |
| C-C3 | P2 | **Corrigé** | `f38ca46` · `OnnxEmbeddingEngine.preTruncate` · 4 unit + smoke réel T19 (16 384×« a » → `usage.truncated=true`, 512 tokens) |
| C-D1 | P2 | **Mesuré, tranché (Q6), non corrigé — assumé** | T20 (`T20-nosemaphore/t20-rerank.json`) : pire cas 55,8-59,6 s, témoin embed p50 249,8 ms → 49,1 s à c=1 (×196,6), 10/10 timeouts à c≥5 ; variante sémaphore=2 mesurée puis revertée (rejette vite les excès 236-290 ms mais ne corrige PAS la famine : cause = worker unique bloqué ~49 s) ; limite documentée au README (`a5f324a`) |
| C-E1 | P2 | **Corrigé (Q3b)** | `266b635` · `ModelConfig.verifyFileIntegrity` (chemin + `del`/`rm`) · test étendu 6/6 |
| C-G1 | P2 | **Corrigé** | `326a41c` · 10 tests QuarkusTest JSON-RPC réels sur `/mcp` · 124/124 local, vert CI |
| C-I1 | P2 | **Mesuré : inexistant** | T17 (`metrics-scrape.txt`) : 74 familles `# TYPE` uniques, 0 doublon, `jvm_gc_pause_seconds` absent → rien à corriger (correct : ne pas inventer un fix) |
| C-J1 | P2 | **Corrigé** | `6aa5b56` · `nginx.conf` 3 locations exemptées + pas CI · prouvé vert en CI (run 49331328983) |

**Aucun P1/P2 silencieusement abandonné.** Les deux « non corrigés » sont des décisions
Q6 documentées (C-D1) et une non-confirmation mesurée (C-I1). Décisions Q1-Q8 : toutes
appliquées conformément à la délégation de Thomas (Q1a `9264a00`, Q2a `a5f324a`, Q3b
`266b635`, Q4b `8dd4cd4`, Q5a `a8e00e6`, Q6 « pas de sémaphore, limite documentée » README,
Q7b rien, Q8b `349ca53`+`d9c582e`).

## 4. Exactitude des chiffres de flash/ETAT.md (relus dans les JSON bruts)

| Affirmation Flash | JSON vérifié | Verdict |
|---|---|---|
| Cold start 152-157 s (réf) → 8,0-11,7 s (réduit) | T18 : 152,4/156,8 s ; 10,7/8,7 s ; Q2 run1 11,73 s, run2 8,03 s | ✅ exact (mon contrôle : 8,64 s) |
| Private au repos 4,45 → 1,24 Go | T18 : 4 453,9/4 453 Mo ; 1 237,4/1 237,4 Mo | ✅ exact (mon contrôle : 1 252 Mo) |
| Premier appel dense 520-785 ms puis 169-394 ms | Q2 : run2 #1 520,1 puis 169,1-192,6 ; run1 #1 785,2 puis 225,0-393,9 | ✅ exact (mon contrôle : 242 ms puis 166 ms — mieux que le pire annoncé) |
| S1 184,9-216,9 ms vs 133,7-153,9 (13/12) ; témoin même jour 193,0-200,8 | T21 : 184,85/216,89/198,18 ; T21-baseline : 198,55/193,05/200,77 | ✅ exact — l'écart au 13/12 est environnemental (baseline du jour aussi ~+30 % ; préchauffe 2 245-2 820 ms vs 1 714 ms le 13/12) |
| Rerank pire cas 55,8-59,6 s ; sémaphore=2 inefficace | T20-nosemaphore : 55,82/59,62/59,55 s (inf 46,6-50,0 s) ; T20-semaphore2 : 58,1-61,9 s, rejets 236-290 ms, témoin 10/10 erreurs c≥5 | ✅ exact |
| 44/44 smoke (30 api + 14 mcp) | `T19/smoke-t19.json` : pass=true, failures=0, api=30, mcp=14 | ✅ |
| 125/125 ; CI verte ; release skipped | build local ✓ + log CI build-test (125 tests) ✓ + headSha `a5f324a` ✓ | ✅ |

Nuances relevées (pas des contradictions) : (1) le message du commit `a5f324a` dit
« 8.7-11.7 s » (chiffres T18) alors que l'ETAT dit « 8,0-11,7 s » (T18+Q2) — les deux
plages sont étayées ; (2) dans la variante sémaphore=2, un rerank a abouti à 66,8-68,0 s
(> wait-ms 60 s) — le code committé n'a PAS de sémaphore, son pire cas reste 55,8-59,6 s ;
(3) le client d'un lot dense 64×512 reçoit 503 `wait_timeout` à ~60,5 s alors que
l'inférence continue ~150 s — correctement documenté (pas un bug de la passe).

## 5. Vérifications indépendantes (relancées par moi)

1. **`mvn package` complet** (repo local `.m2repo`, HEAD `a5f324a`, 2026-12-15) :
   **BUILD SUCCESS, 125 tests, 0 fail/error/skip, 1 min 45** (log
   `pro-contre-revue-mvn.log`).
2. **Mesure de contrôle cold start + premier appel + mémoire au repos** (verrou
   `.bench-lock` acquis/relâché, serveur int8 port 8858, flags production, kill de MON
   PID, port libéré, aucun java résiduel) : **cold start 8,64 s ; private au repos
   1 252 Mo (WS 1 166 Mo) ; 1er dense court 242 ms (200) ; 2e 166 ms (200)** — confirme
   indépendamment les trois chiffres marquants de Q2 (`contre-revue/controle-coldstart.json`).
3. **CI** : run 49331328983 — headSha = `a5f324a` (HEAD poussé = HEAD testé ✓) ;
   build-test ✅ (125/125 dans le log), build-gpu ✅, nginx-e2e ✅ (pas « Sondes
   exemptées » vert, flood ok=31/rejected=29), release skipped (normal, pas de tag).
   Annotations non bloquantes : Node 20 déprécié sur les actions checkout.

## 6. Qualité des tests

- **Discriminants** : logs rouges relus et crédibles — T1 (message « null »), T2 (écho
  200 chars), T4 (`created` 1797248418 vs 1797248420), T7 (submit bloqué >2 s), T13
  (close avant la fin du lot à 10 s), T14 (texte mort compté 0 au lieu de 60) ; T3/T9
  rouges = méthode absente (compilation), acceptable.
- **Anti-flake** : T5 durci (scénario élargi, seuil ≥15) et 3 runs verts ; T7 3 runs ;
  T13 3 runs (`T13-flake-run1..3.log`) — logs relus.
- **Aucun test désactivé** : 0 `@Disabled`, 0 `@Ignore`, 0 tag flaky dans `src/test` (grep).
- **Tests MCP réels** : JSON-RPC Streamable HTTP sur `/mcp` (pas de mock d'outils) ;
  moteur hash du profil test → les assertions « unavailable » couvrent le contrat
  d'erreur explicite.
- **Faiblesse résiduelle** : le nouveau pas CI « sondes sous flood » ne prouve pas que
  ses 60 requêtes de flood sont encore actives pendant les 3 sondes (course de timing,
  un passage pourrait être vert par chance sur un runner lent). Le pas « flood »
  précédent (ok/rejected) reste la preuve du rate limiting lui-même. Amélioration
  possible : verrouiller le flood (attendre ≥1 réponse 503 avant de sonder) — post-lancement.

## 7. Cohérence publique

| Élément | État vérifié |
|---|---|
| README EN (main) vs mesures | ✅ réconcilié : mémoire attribuée (idle 4,45/1,24 Go, 8,69-9,11 = post-lot-long), cold start ~9-12 s, S1 re-mesurée avec A/B même jour, limite rerank, arrêt gracieux + E6 « not executed » dit honnêtement. |
| Release v0.2.2 (Latest, 12/12 assets) | Corps daté 13/12, **sans** les 22 commits (normal) — mais contient 3 claims réfutés : « Truncation is no longer silent » (faux : le pré-découpage 16 384→4 096 car. sans drapeau existait en v0.2.2) ; « 1.24 GB not reproduced » (c'est le repos warmup réduit, mesuré 2×) ; « 8.69-8.70 GB private (after model load) » (c'est APRÈS un lot 64×512). **Bloquant pour un lancement sur v0.2.2.** |
| README au tag v0.2.2 | Promet « ~1,1 GB cold / ~1,3 GB full batch » et « RSS ~1,27 GB » (chiffres 2026-11-30, état sans warmup) — **faux pour le binaire v0.2.2** qui repose à 4,45 Go privé (T18). |
| README_ZH (autre session) | Périmé : « hf-mirror.com 计划在 v0.2.2 加入 » (décision inverse désormais : refusé, Q4b) ; mémoire « 冷启动约 1.1 GB，满载约 1.3 GB » ; pas de cold start 127-147 s. À mettre à jour AVANT le 22/12 si la Chine est la cible. |
| Promesse « usage.truncated jamais silencieux » | ✅ tenue sur main (C-C3 + smoke réel) ; ❌ pas tenue par v0.2.2 (cas répétitif) — argument v0.2.3 supplémentaire. |
| hf-mirror | 0 occurrence dans src/ ; allowlist `huggingface.co`/`modelscope.cn` seule ; README EN le dit. ✅ |
| Logs FR | Toujours en français (Q7b reporté) — cohérent avec la décision. |
| Tag v0.2.3 | **Absent** (local + distant `git ls-remote` : v0.2.0→v0.2.2 seulement). v0.2.2 = ancêtre direct de `a5f324a` (fast-forward propre pour le tag). |
| About / topics | ✅ remplis (API GitHub) : description + 10 topics + homepage. |
| Note macOS v0.2.1 | ✅ absente du corps v0.2.2. |
| Preuves du 13/12 | ✅ intactes : dernier commit touchant `passe-nuit`/`passe-jour` = `29d8079` ; 0 diff depuis `a5f324a`. |

## 8. Processus

- **Push sur main** : fait le 14/12 17:10 (`29d8079..a5f324a`, fast-forward) après la
  délégation en session de Thomas (« Je te suis dans tes décisions », ~17:00). Le plan
  disait « push uniquement avec approbation » : la délégation était large et en session,
  et Thomas était présent — **acceptable, mais à noter** : personne n'a écrit « pousse
  sur main » ; le Flash a traité une délégation de décisions comme une approbation de
  push. Leçon à consigner : une délégation doit nommer explicitement le push/tag/release.
- **HEAD poussé = HEAD testé** : ✅ CI headSha = `a5f324a` = origin/main = local ; 125/125
  local ET CI.
- **CI** : verte (build-test, build-gpu, nginx-e2e) ; release skipped faute de tag. ✅
- **Tags/releases** : aucun nouveau. ✅
- **État du dépôt** : seuls fichiers suivis modifiés = README_ZH.md, LANCEMENT-CHINE.md,
  STRATEGIE.md (autres sessions, non touchés par la passe) ; worktree résiduel
  `.wk-premiere-experience` (branche `premiere-experience`, antérieur à la passe) ;
  `.bench-lock` absent, port 8858 libre, aucun process java résiduel. ✅
- **Fichiers non suivis (point d'attention)** : `docs/passe-code-2026-12-14/` entier
  (pro/, flash/, données) n'est **pas commité** — or le README de main y renvoie
  (`flash/data/T18-*` etc. → 404 sur un clone). À committer avant le gel, ou à retirer
  les liens.

## 9. Top 5 des risques résiduels (v0.2.3)

1. **E6 jamais exécuté** : le drain gracieux (SIGTERM sous nginx, 0×5xx) et la valeur
   `quarkus.shutdown.timeout=90s` restent non validés par une mesure réelle. Le code est
   correct au niveau moteur (test unit ×3) et le README le dit honnêtement — mais le
   contrat « 0×5xx à la bascule » reste une promesse, pas une preuve.
2. **Rerank head-of-line blocking** : un seul rerank pire cas immobilise le worker de
   batching ~49-50 s (témoin embed ×196,6 ; indisponibilité à c≥5). Limite documentée,
   non corrigée (correctif réel = worker/file dédiés, post-lancement). Un client MCP
   authentifié peut volontairement paralyser l'instance ~50 s par appel.
3. **Textes publics ZH** : README_ZH contient des affirmations désormais fausses
   (hf-mirror « prévu v0.2.2 » alors que refusé ; mémoire 1,1-1,3 Go). Si le lancement
   vise la Chine, c'est un point d'honnêteté publique à corriger AVANT le 22/12.
4. **Preuves non versionnées** : tout `docs/passe-code-2026-12-14/` est local (perte =
   perte des preuves ; README → 404). Commit avant le gel ou liens retirés.
5. **Passe CI « sondes sous flood » fragile** (risque de faux vert par timing, §6) et
   **corps v0.2.3 à surveiller** (pièges connus : jambe macOS annulable, « Set as
   latest », corps vide) — petits, mais ils cassent la visibilité ou la release.

## 10. Actions avant le gel (21/12)

1. **Trancher v0.2.2/v0.2.3** (recommandation : v0.2.3).
2. Si v0.2.3 : commit `docs/passe-code-2026-12-14/` (preuves) — ou retirer les liens du
   README ; écrire les release notes v0.2.3 EN/ZH (corriger les 3 claims v0.2.2) ; tag
   `v0.2.3` sur `a5f324a` ; vérifier CI + 12/12 assets + Latest + corps sans note macOS.
3. **README_ZH** : mise à jour par sa session (hf-mirror refusé, mémoire 4,45/1,24 Go,
   cold start, warmup) — sinon réserve R3 assumée et écrite noir sur blanc.
4. Optionnel mais recommandé : exécuter E6 (drain réel sous SIGTERM/nginx) pour valider
   la valeur 90 s avant de la citer en release notes.
5. Nettoyage cosmétique : retirer la clé sans effet `quarkus.micrometer.binder.jvm.enabled`
   (warning au démarrage) ou la laisser avec un commentaire.

## 11. Dettes acceptées après le 22/12

- Correctif réel du rerank (worker/file dédiés ou rejet si file occupée) — C-D1.
- Traduction des logs FR → EN (Q7b).
- Protocole E6 complet (si pas fait avant le gel).
- Signature cosign/minisign (C-J6) ; Dockerfile digest (C-J4) ; C-A7 doc ; C-C5 mappers ;
  C-B3 purge `.part` ; C-J7 garde duplicate zone ; C-C4 signalé (fait) ; C-B2 doc.
- Réconciliation README_ZH complète + upload int8 ModelScope (session Chine).

## 12. Conclusion

La passe code 2026-12-14 est **solide** : 22 commits propres et atomiques, des tests
discriminants réels, des mesures brutes datées et conformes, CI verte sur le HEAD poussé,
et des décisions Thomas toutes appliquées. Le seul endroit où elle n'a pas fini son
travail est la **publication** : les claims du release v0.2.2 (Latest) sont réfutés par
ses propres mesures du 14/12, et le lancement du 22/12 ne peut pas, en rigueur, partir
sur cet artefact. La voie propre est un **v0.2.3 tagué sur `a5f324a` avant le gel du
21/12**, avec les réserves R1-R5 documentées. **GO AVEC RÉSERVES ; NO-GO sur v0.2.2
inchangé.**

*Fait par le lead (contre-revue finale), 2026-12-15. Aucun fichier hors
`pro/06-contre-revue-finale.md`, `pro/ETAT-contre-revue.md` et le dossier `contre-revue/`
créés par cette session ; aucun commit, push, tag ou release.*
