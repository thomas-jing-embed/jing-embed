# Passe Excellence 2026-12-10 — Plan de session (acte 2 : tailler le Youkounkoun)

**Rédigé par :** lead. **Date :** 2026-12-10, 11h10 (Europe/Paris).
**Objet :** combler les écarts MESURABLES vers la 1ère place indiscutable du créneau.
**Règle de cette passe :** on ne promet rien ; on mesure, on comble, on publie. Jour J 2026-12-14 prime sur tout.

---

## 1. État réel constaté (Étape 0, tout daté — ne rien refaire, ne rien contredire)

### 1.1 Git
- `HEAD local = origin/main = 1b44614cb8f4…abca` (vérifié `git ls-remote origin main`, 2026-12-10 ~10h59) — **synchro parfaite**.
- Tags : `v0.1.0` (gelée, locale), `v0.2.0`, `v0.2.1`.
- Non suivis (à committer par chemins explicites pendant cette passe) :
  `docs/COMPRENDRE-LE-CODE.md`, `docs/passe-perfection-2026-12-08/` (fournée promise la nuit du 09/12).

### 1.2 Releases GitHub (API, 2026-12-10 ~11h00)
- **v0.2.1 : 12/12 assets** — les 4 macos-arm64 ont été uploadés le 2026-12-10 02h41 UTC (jambe relancée
  pendant la nuit). Le point en suspens de la mémoire (« 8/12 ») est **CLOS**. Notes cohérentes avec 12 fichiers.
- **v0.2.0 : 12/12 assets**, notes corrigées (AGPL-3.0-only since v0.2.1). v0.2.1 = badge « Latest » (confirmé).

### 1.3 Actions (API, 2026-12-10 ~11h00)
- Run 25 (push 1b44614) : **rouge sur la jambe `nginx-e2e` uniquement** — étape « Package » = 3 tentatives
  `mvn` épuisées (~20 s chacune : échec immédiat de résolution, classe Maven Central 429/transitoire connue).
  `build-test` et `build-gpu` **verts** sur le même commit ; `release` skippé (pas de tag).
- `gh` authentifié mais **sans droits admin** sur le repo → re-run impossible par API ; le prochain push
  re-déclenchera la CI (chemin retenu). Aucun blocage produit : c'est de la flakiness d'infra, pas notre code.

### 1.4 Baseline locale AVANT (règle d'or 2)
- `mvn clean package` lancé 4× (10h58–11h03) → échec immédiat : `java.nio.file.AccessDeniedException:
  C:\Users\thoma\.m2\repository\io\quarkus` — **frontière du sandbox workspace-write** (le .m2 est hors
  workspace). C'est le même type de blocage que le push git (déjà escaladé une fois dans l'historique du projet).
  → La baseline AVANT se fait par **UN appel pwsh escaladé** (`danger-full-access`, justification jointe) ;
  repli sans approbation : `-Dmaven.repo.local` dans le workspace (téléchargement complet, plus lent).
- Attendu : **85/85 tests verts** (état v0.2.1). Interdit de construire pendant qu'un serveur tourne
  (collision de jars, mesurée) — vérifié : aucun java actif, port 8848 libre à 10h59.

### 1.5 Environnement (mesuré ce matin)
- JDK 25.0.3 Temurin, Maven 3.9.14, Node v24.14.0, `gh` 2.88.1 (compte propriétaire).
- Docker Desktop 29.0.1 installé mais **non lancé** ; `docker info` → pipe refusé sous sandbox ;
  `wsl -l -v` → `Wsl/E_ACCESSDENIED` sous sandbox (re-confirmé). → **la campagne TEI = UN SEUL appel pwsh
  escaladé**, auto-contenu (règle d'or 3).

### 1.6 Docs acquis (lues, à ne pas refaire)
PLAN-PRODUCTION.md, STRATEGIE.md, CONCURRENTS-ET-PLAN.md, COMPRENDRE-JING-EMBED.md, LANCEMENT-CHINE.md,
audit-nuit-2026-12-07/perf-recherche-comparative.md, passe-jour-2026-12-08/agent-24-comparatif.md,
passe-perfection-2026-12-08/perf-comparatif.md, journaux 2026-12-09/10. Conclusions acquises :
deltas vérifiés (1 binaire zéro Python/Docker + MCP natif + 3 têtes dans le moteur + Chine-first + n°1 mesuré
des 4 serveurs testés + fail-closed/SHA-256) ; trous (TEI non mesuré, v0.3 hybride à livrer, 0 communauté,
GPU non benchmarké) ; Vespa = plateforme lourde complémentaire, pas un rival direct de la forme « 1 binaire ».

---

## 2. Les 7 marches — exécution, livrables, propriétaires

| # | Marche | Livrables | Qui | Quand |
|---|---|---|---|---|
| 1 | **Mesurer TEI** (l'écart de preuve) | rapport recherche agent + campagne lead (1 appel escaladé) + rapport d'analyse + tableau comparatif complet publié (README/notes) + JSON bruts | agent `tei-recherche` → lead (mesure) → agent `tei-analyse` | 10/12 |
| 2 | **v0.3 hybride** sparse/ColBERT + RRF + rerank | spec agent → **implémentation par le lead** (agents n'écrivent jamais le code) → mesure qualité sur paires jugées (banc-zh 26 + benchmark-v9) → build/tests AVANT/APRÈS | agent `v03-spec` → lead | 10-12/12 |
| 3 | **Lancement 2026-12-14** | audit checklist LANCEMENT-CHINE + brouillons (HelloGitHub, V2EX, OSCHINA, procédures miroirs Gitee/GitCode) + liste d'actions Thomas (comptes) | agent `lancement-prep` + lead | **en parallèle, dès aujourd'hui — le 14/12 prime** |
| 4 | Crochets | issue/PR mcpproxy-go (texte prêt dans passe-jour-2026-12-08 — à retrouver), guides Dify/FastGPT/LangChain, démo RAG 5 min | agent + lead | 11-13/12 |
| 5 | GPU | protocole + banc qualité prêts (RunPod/Vast.ai 10-40 €) — exécution seulement après accord de dépense de Thomas | lead (+ agent de préparation) | après le 14/12 |
| 6 | Communauté | posture de réponse en mandarin prête ; zéro star-farming ; 0 issue attendue avant le 14/12 | lead | dès la 1ère issue |
| 7 | Monétisation | rien sans signaux réels | — | à re-décider sur signaux |

**Ordre d'exécution réel (contrainte jour J) :** M1 et M3 en parallèle ce matin (agents) ; campagne TEI cet
après-midi (lead) ; M2 spec en parallèle ; M2 implémentation après la campagne ; M3 exécution le 14/12.

**Décision campagne TEI (honnêteté) :** le tableau 5 moteurs du 2026-12-09 existe déjà (cellules datées).
La campagne d'aujourd'hui mesure **TEI** avec la matrice identique et ré-insère toutes les cellules datées.
Un re-run intégral des 6 moteurs le même jour n'est fait que si le temps le permet (optionnel, coût ~2 h).

---

## 3. Règles de session (non négociables, rappel daté)

1. **Rien sans mesure** : date + machine + commande + JSON brut ; p99 = 3 reps + warmup 50 ; « à vérifier » sinon.
2. **Les agents produisent des RAPPORTS** (`docs/passe-excellence-2026-12-10/<axe>-<agent>.md` + `data/*.json`) ;
   **le lead intègre** (code, build + tests AVANT/APRÈS, commit daté signé `-s`).
3. **Zéro effet de bord** : campagne AUTO-CONTENUE dans UN SEUL appel (verrou `.bench-lock` try/finally +
   serveur + mesures + kill de SON PID + libération) ; jamais `Get-Process java | Stop-Process` ; jamais de
   build pendant qu'un serveur tourne. Écritures agents limitées à leurs dossiers de passe.
4. **Zéro hallucination** : tout fait externe sourcé + daté ; franc, jamais d'optimisme.
5. **Confidentialité** : aucun texte utilisateur loggé, aucun secret en clair (jetons = placeholders).

---

## 4. Protocole TEI (matrice figée, réutilisée telle quelle du 2026-12-09)

- **Texte** : phrase FR de `scripts/bench.js` v2 (~29 tokens), batch 1.
- **Scénarios** : S1 open-loop 3 req/s × 120 (warmup 50) ; S2 fermé 16c × 512 (warmup 50) ;
  S3 open-loop 6 req/s × 180 (warmup 50) — 3 répétitions par scénario.
- **Instrument** : `node scripts/bench.js` v2 NON modifié, `--url http://127.0.0.1:8090/v1/embeddings`.
- **TEI** : image CPU épinglée (`ghcr.io/huggingface/text-embeddings-inference:cpu-1.10`, à re-vérifier par
  l'agent recherche), modèle `BAAI/bge-m3` (fp32, ~2,3 Go), port **8090**, volume cache local,
  **`-e MKL_ENABLE_INSTRUCTIONS=AVX2` obligatoire** (CPU sans AVX-512 — risque SIGILL documenté).
- **Précision** : corpus 60 textes (20 FR/20 EN/20 ZH) — TEI dense fp32 = ancre de référence pour la matrice
  cos (elle remplace/complète torch fp32 CLS = 1,000000).
- **Verrou** : `.bench-lock` acquis au début de l'appel, libéré en `finally`, purge des orphelins par le lead.
- **Chemin d'exécution** : Docker Desktop lancé si absent (attente moteur ≤ 4 min) → pull → run → attente
  modèle chargé → warmup → matrice → `docker stats` (RSS) → corpus précision → `docker stop`/`rm` (le
  conteneur = NOTRE pid) → libération. Le tout dans UN appel pwsh escaladé.

---

## 5. Checkpoints datés (obligation : point d'étape écrit chaque demi-journée)

- **CP1 — 10/12 ~13h** : Étape 0 close, baseline AVANT verte, agents lancés, campagne TEI planifiée.
- **CP2 — 10/12 ~19h** : campagne TEI exécutée (ou blocage daté), rapports agents reçus.
- **CP3 — 11/12 ~13h** : tableau comparatif publié, avancée M2/M3.
- … puis un CP par demi-journée jusqu'au 14/12 ; le 14/12 : exécution du lancement AVANT tout le reste.
- **Questions à Thomas : uniquement en liste numérotée, une fois par CP.** CP1 : aucune question bloquante
  (tout est spécifié) — les actions qui le concernent (comptes Gitee/GitCode/HelloGitHub/V2EX, accord de
  dépense GPU) sont listées en section dédiée du CP, pas posées en questions.

---

## 6. Discipline de commits

- Chemins explicites, jamais `git add .` ; `git commit -s` (DCO), auteur « Thomas Jing » (config locale).
- Build + tests AVANT et APRÈS chaque intégration ; push uniquement quand vert.
- Committer tôt dans la passe : `docs/COMPRENDRE-LE-CODE.md` + `docs/passe-perfection-2026-12-08/`
  (fournée promise) puis chaque livrable de passe (docs + data, jamais le code produit sauf marche 2).

---

## 7. Suivi

*Ce fichier est le plan. Les points d'étape vivent dans
`docs/passe-excellence-2026-12-10/points-etape-2026-12-10.md` (créé au CP1).*
