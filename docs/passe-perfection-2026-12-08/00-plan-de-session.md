# Passe perfection 2026-12-08 — Plan de session (lead)

> **Date :** 2026-12-08, ~23:55+01:00 (Paris). **Machine :** AMD Ryzen 5 7520U (4 cœurs physiques /
> 8 logiques), 16 Go RAM, Windows, JDK 25. **Repo public :** github.com/thomas-jing-embed/jing-embed.
> **Règle permanente :** rien ne s'affirme sans mesure ; chaque chiffre = date + machine + commande +
> JSON brut ; les agents n'écrivent QUE dans `docs/passe-perfection-2026-12-08/` (rapports + `data/`) —
> le lead est le seul à intégrer (build + tests AVANT/APRÈS + commit).
> **Jour J (lancement Chine) : lundi 2026-12-14 — priorité 0, jamais bloqué par la perfection.**

## 0. ÉTAPE 0 — état des lieux vérifié (fait, preuves)

1. **CI du tag v0.2.0 : ÉTAIT ROUGE** → diagnostiquée, corrigée, re-poussée :
   - Cause racine (log CI 2026-12-08T22:26:20Z, job `release (windows-2025, windows-x64)` step smoke) :
     `target/dist/jing-embed/bin/jing-embed.exe: No such file or directory` — jpackage Windows place le
     launcher **à la racine** de l'app-image, le smoke le cherchait dans `bin/` (layout Linux).
   - Conséquence en cascade : échec de la jambe windows → **fail-fast de la matrix annulait la jambe
     macos** → release v0.2.0 publiée avec 2 assets sur 6 (linux seulement).
   - Correctif commité sur `main` = `da17fa5` (résolution du launcher par layout OS + `fail-fast: false`) :
     la jambe windows trouve `target/dist/jing-embed/jing-embed.exe`, plus aucune jambe n'annule l'autre.
   - Run main `#5` (48179311667) en cours de validation (build-test + build-gpu + nginx-e2e).
   - **Chirurgie du tag prévue dès la CI main verte** : suppression release v0.2.0 incomplète + ref tag
     distant → re-push du tag `v0.2.0` sur `da17fa5` → CI tag complète (6 jobs) → release fraîche avec
     3 binaires + 3 jars + 6 `.sha256` = les 12 fichiers attendus.
2. **Docs lus** (interdiction de refaire/contredire) : PLAN-PRODUCTION, STRATEGIE, audit-nuit-2026-12-07
   (agent-14, scalabilite-linearite, perf-recherche-comparative, strategie-veille, design-nuit,
   meta-controle-conformite, + conclusions d'audit-flotte/axe-memoire via citations croisées),
   passe-jour-2026-12-08 (agent-24 comparatif, agent-25 profilage, agent-26 plan perf, agent-27 spec
   métriques, agent-28 flotte, agent-29 marché, agent-30 acquisition, agent-31 roadmap, agent-32
   sécurité, agent-33 polish). Tous les chiffres de ce plan proviennent de ces rapports.
3. **Points de référence mesurés** (machine consignée, à ne jamais contredire) : solo p50 134 ms
   (27 t, plancher nuit) ; capacité open-loop mono-flux ≈ 5,3 t/s int8 (4,4 fp32) ; genou 9,5-10 req/s ;
   ≥ 12 req/s → 281-315 rejets 503 ; C_SLO(p99 ≤ 1 s) = **2 req/s/instance** ; lot mixte 1×512 t dans
   8 → **×13,6** ; p99 −38 % avec warmup 50 ; CV inter-passes 70 % sous le genou → **3 reps obligatoires** ;
   pire cas mémoire 4,43 Go commit ; linéarité même machine RÉFUTÉE (duo ≈ 1,0×) ; 48/48 tests.

## 1. Décisions d'architecture de la passe (tranchées par le lead)

- **D-A. Le tag v0.2.0 reste FIDÈLE aux release notes d'agent-33** (« dense only », « no metrics
  endpoint yet », 48/48) : le re-tag ne change QUE `release.yml` (correctif CI). Les nouvelles
  fonctionnalités (métriques, /v1/ready, Retry-After dynamique, 503 à causes) s'intègrent sur `main`
  **après** le re-tag, comme début de v0.3 — release notes v0.3 les annonceront.
- **D-B. Machine partagée 4 cœurs = campagnes de mesure SÉRIALISÉES** sous `.bench-lock` (leçon des
  contaminations du jour : agent-26 §8, agent-24 §8). Les agents « statiques » (lecture de code,
  rédaction, web) tournent en parallèle ; tout agent qui lance un serveur passe par le verrou,
  campagne auto-contenue en UN appel pwsh (sandwich de processus documenté), tue SON PID, jamais de
  kill-all java.
- **D-C. Vague 1 (parallèle, sans machine)** : 6 agents statiques. **Vague 2 (sérialisée, sous
  verrou)** : comparatif complet, puis re-scan sécurité. Les builds Maven du lead (CPU) ne se font
  PAS pendant une campagne de mesure.
- **D-D. Les paires de jugement ZH (axe métier)** sont préparées par agent, **le jugement appartient
  à Thomas** (question posée en liste numérotée au point d'étape suivant, jamais à sa place).
- **D-E. Points d'étape** : au moins un par demi-journée, écrits en continu dans
  `docs/passe-perfection-2026-12-08/points-etape.md` (ce fichier de plan ne bouge plus après
  approbation de la séquence).

## 2. Axes, agents, critères de sortie

### Axe 1 — PERFORMANCE (n°1)

| Agent | Mission | Livrables | Critère de sortie |
|---|---|---|---|
| `perf-protocoles` (vague 1, statique) | Consolider le plan ordonné d'agent-26 en protocoles exécutables : (1) harnais mixte avec `usage.prompt_tokens` (anomalie n°3 d'agent-26), (2) protocole A/B drain N=800 pour Retry-After dynamique, (3) protocole segmentation (max-batch-tokens + buckets + aging) avec critère p50 ≤ 1,5×, (4) vérifier l'état local des outils (zip Ollama, fastembed, checkpoint torch, WSL2/TEI) + liste exacte des téléchargements restants | rapport + harnais sous `data/` + checklists de préparation | protocoles prêts à exécuter, chaque commande écrite, chaque outil vérifié avec SHA/taille |
| `perf-comparatif` (vague 2, sous verrou, la plus longue) | Comparative complète TEI (WSL2, risque SIGILL AVX-512 documenté — parade MKL_ENABLE_INSTRUCTIONS=AVX2) / Ollama (zip v0.40.21 déjà téléchargé) / fastembed (modèle à télécharger) / fp32 torch (checkpoint à relancer) vs Jing — 3 scénarios × 3 répétitions, même machine, versions + SHA épinglés | tableau publiable + JSON bruts + rapport | chaque cellule du tableau remplie par une mesure OU un échec daté et sourcé (jamais de blanc silencieux) ; précision déclarée (cos vs fp32 quand disponible) |
| Lead (intégration) | ITEM 1 d'agent-26 : Retry-After dynamique + causes distinguées (spec agent-33 §5.2) ; ITEM 2 : warmup étendu — **après le re-tag**, avec build + tests avant/après + commit immédiat par correctif | code intégré | drain A/B N=800 : 100 % des retentées dociles réussissent après le délai annoncé ; tests verts |

### Axe 2 — SCALABILITÉ (n°1)

| Agent | Mission | Livrables | Critère de sortie |
|---|---|---|---|
| `metriques-revue` (vague 1, statique) | Re-vérifier la spec agent-27 contre le HEAD réel (numéros de ligne après les commits de publication) ; produire les diffs exacts prêts à appliquer (12 mètres, 3 portes de santé, /v1/ready pour nginx, piège queueCapacity==0) | rapport de revue + notes code-à-l'unité-près | chaque ligne de la spec validée ou corrigée contre le code réel ; aucune ambiguïté restante pour le lead |
| `doc-slo` (vague 1, statique) | Préparer les corrections exactes du re-dimensionnement SLO (agent-28 §3.5 : partie-10 §8, STRATEGIE §6 palier 1, README EN/ZH, audit-flotte §6.2 à clore) | texte exact des remplacements (fichier + avant/après) | corrections prêtes à coller, chiffres C_SLO=2 req/s et courbe cités avec leurs dates |
| Lead (intégration) | Implémenter la spec agent-27 (métriques + santé couplée au worker + /v1/ready) + porte D2-E5 (< 3 % d'écart, 3 runs avant/après) + doc | code intégré, tests verts | `/q/metrics` vivant (scrape réel), `/v1/healthz` JSON, readiness DOWN quand worker coincé (T14), écart < 3 % |

### Axe 3 — MÉTIER (n°1 en qualité)

| Agent | Mission | Livrables | Critère de sortie |
|---|---|---|---|
| `banc-zh` (vague 1, statique) | Banc de retrieval ZH : paires (requête, doc pertinent, distracteurs) prêtes à être jugées par Thomas ; s'appuyer sur les bancs existants (scripts/eval v1-v9) sans les contredire ; chaque paire = texte ZH + verdict binaire attendu | rapport listant toutes les paires + fichier JSON de banc | ≥ 20 paires ZH prêtes, liste numérotée dans le rapport, protocole de jugement 2 pages max pour Thomas |
| `finetune-v03` (vague 1, statique) | (1) étendre les paires jugées sur les registres faibles mesurés (sel/dissociation 0.44, O(n²) 0.52, hexose 0.61 — banc v1/v2) ; (2) protocole fine-tune v0.3 complet : banc documenté + mesure avant/après + critères d'arrêt | rapport + paires supplémentaires + protocole | paires faibles couvertes (≥ 10 paires/registre), protocole avec critères chiffrés avant/après |
| Thomas + lead | Jugement des paires ZH (question en liste numérotée au point d'étape) | verdicts consignés datés | jugement fait par Thomas, pas par un agent |

### Axes suivants (après les trois prioritaires)

| Agent | Mission | Critère de sortie |
|---|---|---|
| `securite-rescan` (vague 2, sous verrou) | Re-scan du HEAD post-tag : vérifier que les correctifs P1/P2 d'agent-32 (Netty 4.1.142 ✓ présent, TLS obligatoire en allow-remote, root-path MCP, validation revision, .gitignore .bench-lock) sont appliqués ou à appliquer ; mesures réelles (h2c, 401/200, timing) sur le nouveau build | rapport daté : chaque faille = corrigée / à corriger avec preuve ; rien d'affirmé sans test |
| `design-release` (vague 1, statique, avec doc-slo) | Finaliser les release notes EN/ZH d'agent-33 pour la release v0.2.0 re-taguée (adapter si nécessaire : la CI corrigée publie bien 6 artefacts) + préparer le diff doc 503-à-causes pour le lead | notes finales prêtes à coller dans `gh release edit`, cohérentes avec la release réelle |
| `strategie-jourj` (vague 1, statique, web) | Veille datée 2026-12-09 (TEI/Ollama/Xinference/CrispEmbed/mcpproxy-go : releases du jour) + plan jour J 2026-12-14 actualisé (risque V2EX 30 jours/实名认证 d'agent-30 : compte à créer au plus tôt + ordre du jour J inversé si besoin) + checklist LANCEMENT-CHINE à jour | rapport daté + checklist vérifiée point par point |

## 3. Séquence d'exécution du lead

1. ✅ CI main verte → chirurgie du tag (D-A) → release v0.2.0 complète vérifiée (12 fichiers).
2. Vague 1 lancée (6 agents parallèles, aucun ne lance de serveur).
3. Pendant la vague 1 : intégration scalabilité (spec agent-27 + /v1/ready) — build + tests AVANT/APRÈS
   (ligne de base : 48/48) + commit par étape (jauges, puis santé, puis /v1/ready) ; lecture de la
   revue `metriques-revue` dès son retour pour ajuster.
4. Vague 2 : `perf-comparatif` (verrou, campagne en tranches auto-contenues), puis `securite-rescan`.
   Porte D2-E5 du lead intercalée entre les deux campagnes (jamais en même temps).
5. Intégration Retry-After dynamique + causes (spec agent-33 §5.2) + warmup étendu + doc README —
   build + tests + commits immédiats.
6. Jugement banc ZH avec Thomas (point d'étape), protocole fine-tune v0.3 validé, release notes
   collées, veille + plan jour J figés.
7. **Checklist LANCEMENT-CHINE : prête et indépendante — le 2026-12-14 prime sur toute perfection
   restante.**

## 4. Règles de discipline (rappel exécutoire)

- Campagne de mesure = UN appel pwsh auto-contenu : verrou `.bench-lock` try/finally + serveur +
  mesures + kill de SON PID + libération. Interdit : `Get-Process java | Stop-Process`, jobs
  d'arrière-plan DSH pour des campagnes (réseau enfants bloqué — mesuré agent-28).
- p99 publié = 3 répétitions + warmup 50. Chiffre = date + machine + commande + JSON brut.
- Confidentialité : aucun texte utilisateur dans les logs, aucun secret en clair (les tokens
  transitent par variables d'environnement, jamais imprimés).
- Chaque correction P0 : build + tests + commit IMMÉDIAT. Jamais de gros commit final.
- Points d'étape datés écrits en continu (D-E). Questions à Thomas : liste numérotée, une seule fois
  par point d'étape ; sinon, j'avance.
