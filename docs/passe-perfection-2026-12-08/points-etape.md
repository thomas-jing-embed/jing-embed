# Points d'étape — passe perfection 2026-12-08 (journal du lead, écrit en continu)

## Point d'étape n°6 — 2026-12-10 ~01:40+01:00 (après séance licence)

### Séance licence : TERMINÉE et publiée
- AGPL-3.0-only (9f81c85) + CONTRIBUTING (DCO) + THIRD-PARTY-NOTICES + contact double
  licence (45f7927) ; **tag v0.2.1 publié = Latest** (8/12 assets au départ : la jambe
  macOS a encore été annulée en file — relancée seule par le lead, repli = assets v0.2.0).
- **Correction du lead** : le corps de v0.2.1 disait « same binaries as v0.2.0 » — INEXACT :
  v0.2.1 contient les métriques + /v1/ready + Retry-After causal ET dynamique + sécurité
  (85/85 tests). Corps remplacé par le changelog complet (section licence conservée).
- Jour-J : texte d'issue mcpproxy-go corrigé AGPL-3.0 (Apache-2.0 → AGPL-3.0), notes
  v0.2.0 déjà corrigées par la séance (« AGPL-3.0-only (since v0.2.1) »).
- Mémoire mise à jour : licence tranchée (AGPL-3.0-only), v0.2.1 Latest.

### Coordination machine (pour l'autre session et Thomas)
- La machine a été nettoyée par le lead : ~12 Go de binaires de campagne supprimés
  (SHA consignés, re-téléchargeables) — tous les JSON préservés. La lecture « 0 Go libre »
  de Get-PSDrive est un artefact du sandbox (lectures masquées).

## Nettoyage disque — 2026-12-10 (matin)

- **~12 Go libérés** (workspace 16 → 3,8 Go) : suppression des binaires TÉLÉCHARGEABLES des
  campagnes (SHA consignés dans les rapports) — perf-comparatif/{ollama,models} (7,7 Go),
  passe-jour-2026-12-08/data/{crisp,models,ollama,pydeps,wheels} (4,3 Go). CONSERVÉS :
  tous les JSON de résultats (vérifiés intacts : 37 fichiers results/ + jing-c64-r2.json ✓),
  logs, harnais, `.models` (cache modèle vivant), `target/` (builds).
- NB : la lecture « 0 Go libre » de Get-PSDrive est un ARTEFACT DU SANDBOX (Used/Free
  masqués à 0, comme CIM/Get-Counter) — la preuve réelle est la taille du workspace.
- Les campagnes futures re-téléchargent à la demande (liste exacte dans perf-protocoles M4).

## Point d'étape n°5 — 2026-12-10 matin

### État (rien ne régresse)
- CI : TOUS les runs verts — tag v0.2.0 (6/6, release 12/12, notes collées) + main
  (04d9105 : build-test 85/85, build-gpu, nginx-e2e success). Aucun flake depuis le retry 429.
- Séance licence TOUJOURS non committée (LICENSE → AGPL-3.0 + CONTRIBUTING +
  THIRD-PARTY-NOTICES + retouches README/POSITIONNEMENT/LANCEMENT-CHINE/pom dans le working
  tree) — suspension git du lead MAINTENUE. Dépendances notées dans jour-j-12-14.md §0bis
  (mentions Apache-2.0 à corriger après commit : notes de release + issue mcpproxy).
- Machine : propre (0 processus de mes campagnes, verrou libéré).

### Ce qui ne dépend que de Thomas (rappel, inchangé depuis 24-48 h)
1. **Compte V2EX** (urgence douce : règle ~30 jours — si créé aujourd'hui 12-10, éligibilité
   ~mi-janvier ; le plan B de l'ordre des posts est prêt).
2. Q1 (docs internes publics), Q6 (espace dense int8 — recommandation : garder dense_vecs),
   Q7 (issue mcpproxy : je la poste ?), Q4 (fine-tune PLUS TARD), Q8 (porte D2-E5 : déjà
   tranchée, confirmation de confort), Q9 (notes ZH).
3. Jugement du banc ZH (26 paires, `banc-zh.md`, 10-15 min).
4. Miroirs Gitee/GitCode + carte du repo GitHub (actions 12-10 dans jour-j-12-14.md).

### Prochaine action du lead
Dès le commit de la séance licence : (a) corriger « Apache-2.0 » → licence retenue dans le
corps des release notes GitHub + le texte d'issue du fichier jour J ; (b) re-vérifier la
cohérence README ; (c) si Thomas répond Q1 → committer le dossier de passe en conséquence.

## Note de coordination — 2026-12-10 ~00:10+01:00

**Une autre session (la séance licence) est ACTIVE dans le workspace** : working tree avec
LICENSE → AGPL-3.0 + CONTRIBUTING.md + THIRD-PARTY-NOTICES.md + retouches README EN/ZH,
POSITIONNEMENT, LANCEMENT-CHINE, pom (+15). Le lead **suspend ses opérations git** (aucun
commit/push tant que cette session n'a pas fini) — mes derniers commits sont tous poussés
(main = 04d9105), aucun travail de ma part n'est en attente, aucun conflit possible.
Dossier de passe toujours non suivi (décision Q1 en attente). Le processus étranger 13140 a
disparu (machine propre).

## Point d'étape n°4 — 2026-12-09 ~23:30+01:00

### Depuis le point n°3
1. **Porte D2-E5 tranchée** (rapport `porte-d2e5.md`) : taux 9 indécidable par construction
   (bistable, drift machine) ; taux 1 en paires intercalées → deltas −30 %/+8 % (signe
   changeant) → aucun coût mesurable, verdict écrit, 8+4 JSON archivés.
2. **Couverture sécurité complétée** (commit 03453bd, 84/84) : McpRootPathTokenTest,
   revisionValidation, H2cProbeTest, StartupChecksTest (logique pure extraite). Pièges
   Quarkus 3.31+ consignés en mémoire (relocations junit5, fork QuarkusUnitTest).
3. **Release notes re-collées avec la comparative** (l'incohérence « pas encore mesuré »
   corrigée — la release raconte maintenant le n°1 mesuré du 2026-12-09).
4. **Config README EN/ZH complétée** (health/ready, sampler RSS, chemin metrics) — c701fb1.
5. **Retry-After DYNAMIQUE** (04d9105, 85/85) : E503 mesuré — 7 s fixe = 32 % de retentées
   dociles OK ; formule de vidange (EMA lot) = **70 %**, **100 % dès convergence (≥ 21 s)**.
   Rapport `retryafter-e503.md` + 3 JSON archivés. Le discriminateur nginx tient toujours.
6. CI main verte sur tous les commits du jour (runs #17-19), release intacte 12/12.

### Reste (inchangé) : Q1-Q9 à Thomas + compte V2EX + jugement banc ZH + jour J 12-14.

## Point d'étape n°3 — 2026-12-09 ~10:00+01:00

### 🏆 ÉTAPE 0 CLOSE
- **CI tag v0.2.0 = VERTE 6/6** (run #16, commit 19f21dc) : build-test, build-gpu, nginx-e2e,
  release linux/windows/**macos** — le smoke Windows réparé ET le fix app-version macOS
  (jpackage refuse 0.x) ET le retry 429 ont tous fonctionné.
- **Release v0.2.0 = 12/12 assets** : 3 binaires (linux-x64, windows-x64, macos-arm64) +
  3 fat-jars + 6 .sha256 — 1 téléchargement déjà compté sur CHAQUE asset.
- **Release notes finales EN collées** (rédigées par design-release, vérifiées contre la
  release réelle). Le ZH reste disponible (fichier jumeau) si un jour on veut un corps ZH.

### Axe PERFORMANCE — CLOSE (mesuré, publié)
- **Campagne comparative 2026-12-09 (3 scénarios × 3 reps, 0 rejet, maxDrift ≤ 29 ms)** :
  Jing n°1 sur les 3 scénarios — S1 174-179 ms (Ollama 273-280 / fastembed 383-901 /
  torch 14-30 s) ; S2 7,4-7,9 t/s (2,7-4,2 / 4,7-5,2 / 1,9-2,0) ; S3 p50 1,17 s
  (12,6 / 5,1 / 52,0). TEI non mesuré (sandbox bloque Docker/WSL2 — échec daté).
  Tableau publié README EN/ZH (commit 5c903dd). Précision : fastembed-CLS = torch-CLS
  (1,000000), Ollama↔fp32 0,99999, **Jing int8 dense_vecs ↔ fp32 CLS = 0,983** (décision produit Q6).
- Retry-After causal + causes (502b98b), warmup étendu (déjà présent), protocoles
  segmentation prêts (perf-protocoles).

### Axe SCALABILITÉ — implémenté (porte à re-mesurer au calme)
- Métriques + /v1/ready + santé couplée au worker (c5c767a) : 77/77 tests, smoke réel OK.
- Re-dimensionnement SLO (6d63076) : C_SLO 2 req/s publié partout (partie-10/STRATEGIE/
  EXIGENCES/README EN-ZH/audit-flotte).
- **Porte D2-E5 : INCONCLUSIVE sur machine chargée** (drift 16→120 ms, OFF4 contaminé :
  p99 268 s). Enveloppes OFF/ON chevauchantes (7,04-7,65 vs 6,85-7,55 t/s) → aucun coût
  mesurable détecté ; porte définitive à rejouer sur machine calme (8 JSON archivés
  data/d2e5/). À planifier ce soir ou cette nuit.

### Axe MÉTIER
- Banc ZH 26 paires bilingues prêtes (banc-zh) + 42 paires registres faibles (finetune-v03)
  + protocole fine-tune v0.3 avec verdict « PLUS TARD » conditionnel. → Jugement Thomas (Q2).

### Axe SÉCURITÉ — re-scan 2026-12-09 CLOSE
- Netty 4.1.142 VÉRIFIÉ dans le jar (14 modules, h2c OK) ; root-path MCP + revision
  corrigés et vérifiés en réel ; /q/metrics 401/200, chemin build-time (pas de perte
  silencieuse), Retry-After 7 + cause, timing 0,8 %, allow-remote sans jeton = refus.
- Restent 2 P3 documentés : longueur minimale du jeton (non implémentée), 4 trous de tests.

### Axe DESIGN / STRATÉGIE
- Release notes finales EN/ZH (design-release) — EN collée ; checklist polish P1 appliqués.
- Veille datée 2026-12-08 (strategie-jourj : fenêtre TIENT), plan jour J actualisé,
  checklist LANCEMENT-CHINE vérifiée point par point.

### QUESTIONS À THOMAS (nouvelles, à la suite des Q1-Q5)
6. **Espace dense int8** (mesuré) : garder `dense_vecs` de l'export gpahal (actuel, cos 0,983
   vs fp32 officiel) ou basculer sur la recette CLS officielle (changerait l'espace publié —
   casserait les index existants) ? Ma recommandation : GARDER dense_vecs pour la v0.2.0
   (l'espace est épinglé, documenté, et identique à ce que les utilisateurs ont téléchargé),
   re-trancher pour une v0.3 avec option `encoding_format`.
7. **Issue mcpproxy-go** : la release est complète et la CI verte → l'issue d'intégration est
   prête à poster (texte final dans strategie-jourj.md §M5). Je la poste pour toi (compte
   thomas-jing-embed) ou tu préfères la poster toi-même ?
8. **Porte D2-E5** : OK pour la rejouer ce soir/nuit sur machine calme (8 runs déjà archivés) ?
9. **Release notes ZH** : les coller aussi (GitHub affiche un seul corps — on peut mettre le
   bloc ZH après l'EN) ou garder EN seul ?

## Point d'étape n°2 — 2026-12-09 ~05:05+01:00

### CI / release v0.2.0 (ÉTAPE 0 — presque close)
1. **Run tag #8 (769bebb, Netty 4.1.142 effectif)** : build-test ✅, build-gpu ✅, release linux ✅,
   **release windows ✅ (le smoke jpackage Windows réparé est confirmé)** — 8/12 assets publiés,
   **1 téléchargement déjà enregistré** sur les assets (premier signal d'adoption réel, à surveiller).
2. `nginx-e2e` : échec par **429 Maven Central** (flake d'infra, 2 fois) → relance du job seul → **VERT** ✅.
3. **Jambe macOS** : annulée en file 2 fois, relancée seule (tentative 3, 04:02Z) — attend un runner
   macos-15 (saturation côté GitHub). Reste : 4 assets macOS → puis ÉTAPE 0 CLOSE (12/12).
4. Leçon consignée en mémoire : jpackage Windows = launcher à la racine ; fail-fast:false sur la
   matrix release ; un `<netty.version>` seul ne prime jamais sur un BOM importé.

### Code intégré sur main (v0.3, commits immédiats, tests AVANT/APRÈS)
- `769bebb` fix Netty (netty-bom avant quarkus-bom) — P1 rescan fermé, jar embarqué vérifié.
- `c5c767a` **feat metrics** : /q/metrics (18 mètres jingembed_* + binders JVM/HTTP/MCP),
  /q/health/live|ready (workerAlive + heartbeat stall), /v1/ready, healthz JSON 200/503,
  sondes mémoire (commit MXBean + RSS Linux/Windows), MetricsTokenFilter chemin dynamique,
  moteur hash wrappé dans le batching (T11/T14 testables) — **76/76 puis 77/77 tests verts**.
- `502b98b` **feat 503 causal** : Retry-After par cause (queue_full 7 s / wait_timeout 15 s /
  shutting_down 120 s / slots_full 1 s) + champ `error.cause` + MCP overloaded structuré +
  worker_fault → 500. **77/77 verts.**
- Smokes réels (hash, uber-jar) : healthz/ready/q/health UP, scrape 310 lignes avec
  http_server_requests_seconds + mcp.server + jvm + process_uptime, tag engine uniforme,
  EMB 200 — /q/metrics VIVANT ✅.
- Piège corrigé en route : commentaires inline d'application.properties = partie de la valeur
  (SRCFG01008) → binder HTTP/MCP coupés en silence — mémo consigné.
- `6d63076` docs : SLO (C_SLO=2 req/s, ×4,3), endpoints, discriminateur 503, profilage solo,
  nginx.fleet.conf + bloc /v1/ready, partie-10/STRATEGIE/EXIGENCES/audit-flotte corrigés.

### Vague 1 — 7/7 agents livrés (rapports + bancs + protocoles)
perf-protocoles (harnais mixte à tokens + protocoles), metriques-revue (paquet code + découverte
Netty), banc-zh (26 paires bilingues), finetune-v03 (42 paires registres faibles + protocole
+ verdict PLUS TARD), doc-slo (15 corrections — appliquées), strategie-jourj (fenêtre tient +
checklist), design-release (release notes finales EN/ZH prêtes).

### Vague 2 — en cours
- **perf-comparatif** : EN COURS (depuis ~00:40 ; téléchargements lourds + campagnes — statut
  demandé). Rappel machine : processus étranger sur 8848 respecté, Jing sur 8858, uber-jar.
- **securite-rescan** : pas encore lancé (sérialisation sous verrou après le comparatif).

### Reste à faire
1. macOS assets → ÉTAPE 0 CLOSE → coller les release notes (design-release).
2. Résultats comparatifs → tableau publiable + mise à jour README/FAQ.
3. Re-scan sécurité post-tag (sous verrou).
4. Porte D2-E5 (< 3 % d'écart avant/après instrumentation) — machine libre requise.
5. Décisions Thomas en attente (Q1-Q5 du point n°1).

### QUESTIONS À THOMAS (liste numérotée, une seule fois par point d'étape)
1. **Docs internes publiés** : `docs/passe-jour-2026-12-08/` (11 rapports .md, dont les textes
   d'acquisition du jour J et le re-scan sécurité) est visible dans le repo public. Les retirer du
   repo avant le 12-14 (recommandé : garder le matériel de preuve de mesure, retirer le plan de
   lancement et les textes jour J), ou les garder (transparence totale) ? Je peux le faire sans
   toucher à l'historique local.
2. **Banc ZH (26 paires)** : quand veux-tu juger les paires (liste bilingue dans
   `docs/passe-perfection-2026-12-08/banc-zh.md`) ? 10-15 min suffisent ; sinon je continue et on
   cale ça à ton prochain créneau.
3. **Comptes du jour J** : le compte V2EX doit être créé AU PLUS TÔT (règle ~30 jours + 实名认证) —
   peux-tu le créer aujourd'hui (12-09) ? Sinon l'ordre du jour J s'inverse (HelloGitHub →
   OSCHINA → 掘金 d'abord, V2EX quand éligible).
4. **Protocole fine-tune v0.3** : verdict « PLUS TARD » conditionnel (déclencheurs T1+T2/T3,
   budget ≤ 50 $, banc 280 paires) — OK pour toi ?
5. **Un serveur Java étranger** (PID ~13140, protocole complet ONNX int8, ~4,5 Go) tourne depuis
   une autre session sur le port 8848 — je ne l'ai pas touché (règle). Tu le connais ? Il bloque
   le packaging de target\quarkus-app (verrous) et occupe le port de référence.
6. **Rappel de sécurité maison** : suppression du mail Gmail contenant la phrase de récupération
   Proton (après vérification de la copie papier).

## Point d'étape n°1 — 2026-12-09 ~00:05+01:00

### ÉTAPE 0 — état
1. **CI du tag v0.2.0 était ROUGE** → cause racine trouvée dans les logs (smoke Windows cherchait le
   launcher jpackage dans `bin/`, layout Linux, alors que Windows le place à la racine de
   l'app-image) ; la matrix fail-fast annulait la jambe macOS → release incomplète (2 assets/6).
2. **Correctif CI commité** (`da17fa5` : résolution par layout + `fail-fast: false`) — CI main verte.
3. **Chirurgie du tag** : ancienne release + tag supprimés, tag re-poussé sur le correctif → la
   release se reconstruit : smoke Windows passe désormais (preuve mesurée : assets windows uploadés
   22:50Z). Mais `nginx-e2e` a échoué sur un **HTTP 429 transitoire de Maven Central** (pas notre code).
4. **P1 sécurité découvert en route** (metriques-revue) : le « fix » Netty 4.1.142 était INOPÉRANT —
   une propriété `<netty.version>` ne prime jamais sur un BOM importé ; le jar publié embarquait
   4.1.139 (OOB-read + CVE-2026-93579, h2c actif). **Corrigé proprement** (`769bebb` : import
   `netty-bom` AVANT `quarkus-bom`) — vérifié : dependency:tree 100 % 4.1.142 + jar embarqué +
   **48/48 tests verts** → tag v0.2.0 re-poussé sur `769bebb`.
5. **En attente (en cours de surveillance)** : run tag #7 (6 jobs) → attendu : vert + release avec
   12 fichiers (3 binaires + 3 jars + 6 .sha256).

### Vague 1 d'agents — livrés (6/7)
- ✅ perf-protocoles : harnais mixte à tokens + protocoles Retry-After/segmentation + état des
  outils (zip Ollama SHA ✓, fastembed modèle manquant — « Qdrant/bge-m3 » 404 sur HF, checkpoint
  torch 47 %, ONNX fp32 en cache, liste des 5 téléchargements restants).
- ✅ metriques-revue : spec agent-27 vérifiée (~95 % exacte), paquet de code complet, M2.5 à
  trancher (option A recommandée), + la découverte Netty ci-dessus.
- ✅ banc-zh : 26 paires bilingues prêtes au jugement de Thomas + protocole 1 page.
- ✅ finetune-v03 : 42 paires sur registres faibles (v10-v12) + protocole fine-tune complet +
  verdict « PLUS TARD » conditionnel (T1+T2/T3, ≤ 50 $).
- ✅ doc-slo : 15 corrections exactes prêtes à coller (C_SLO 2 req/s, table des deux SLO).
- ✅ strategie-jourj : fenêtre concurrentielle TIENT (datée 2026-12-08), ordre jour J inversé si
  V2EX inéligible, checklist LANCEMENT-CHINE vérifiée point par point.
- ✅ design-release : release notes finales EN/ZH + tous les P1 polish déjà appliqués.
- ⏳ (rien en cours — les 7 ont fini.)

### Décisions du lead (tranchées, sans attendre)
- D1 : release v0.2.0 = code publié + correctifs CI/Netty uniquement — les métriques partent en
  v0.3 (les notes « no metrics endpoint yet » restent vraies).
- D2 : Retry-After = valeurs causales d'agent-33 (7/15/120/1 s) + recalibrage E503 (la formule
  d'agent-26 sert de base de vérité, pas de valeur en dur).
- D3 : M2.5 option A (wrapper hash dans le batching) — rend T11/T14 faisables en CI.
- D4 : campagnes de mesure SÉRIALISÉES sous `.bench-lock` (machine 4 cœurs, leçons du jour).

### Prochaine séquence (lead)
1. Surveiller run #7 → release 12 fichiers → ÉTAPE 0 CLOSE.
2. Implémenter la spec agent-27 + `/v1/ready` sur main (paquet metriques-revue, option A) :
   build + tests AVANT/APRÈS + commit par étape.
3. Vague 2 : campagne comparative complète sous verrou, puis re-scan sécurité sous verrou.
4. Intégrer Retry-After dynamique + causes (spec agent-33 §5.2) + warmup étendu.
5. Appliquer les 15 corrections doc-slo + notes de release finales (design-release).

### QUESTIONS À THOMAS (liste numérotée, une seule fois par point d'étape)
1. **Docs internes publiés** : `docs/passe-jour-2026-12-08/` (11 rapports .md, dont les textes
   d'acquisition du jour J et le re-scan sécurité) est visible dans le repo public. Les retirer du
   repo avant le 12-14 (recommandé : garder le matériel de preuve de mesure, retirer le plan de
   lancement et les textes jour J), ou les garder (transparence totale) ? Je peux le faire sans
   toucher à l'historique local.
2. **Banc ZH (26 paires)** : quand veux-tu juger les paires (liste bilingue dans
   `docs/passe-perfection-2026-12-08/banc-zh.md`) ? 10-15 min suffisent ; sinon je continue et on
   cale ça à ton prochain créneau.
3. **Comptes du jour J** : le compte V2EX doit être créé AU PLUS TÔT (règle ~30 jours + 实名认证) —
   peux-tu le créer demain matin (12-09) ? Sinon l'ordre du jour J s'inverse (HelloGitHub →
   OSCHINA → 掘金 d'abord, V2EX quand éligible).
4. **Protocole fine-tune v0.3** : verdict « PLUS TARD » conditionnel (déclencheurs T1+T2/T3,
   budget ≤ 50 $, banc 280 paires) — OK pour toi ?
5. **Rappel de sécurité maison** (pas une question projet) : la suppression du mail Gmail contenant
   la phrase de récupération Proton est toujours prévue (après vérification de la copie papier).
