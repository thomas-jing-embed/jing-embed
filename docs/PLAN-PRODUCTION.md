# Plan production Jing-Embed — v2 (durci par 2 passes adversariales, 2026-12-06 → 2026-12-07)

> Référence de l'ingénierie de production de Jing-Embed. Passe v1 : 4 agents d'étude +
> 2 avocats du diable (2026-12-06). Passe v2 (2026-12-07) : un avocat du diable par axe —
> performance, scalabilité, sécurité, design, stratégie, production — intégrée ci-dessous
> (section 5). La doctrine stratégique vit dans docs/STRATEGIE.md §6 ; les exigences de
> performance dans docs/EXIGENCES-PERFORMANCE.md. Règle permanente : rien ne s'affirme
> sans mesure ; tout fait externe porte sa date.

## 1. État des lieux — ce qui est DÉJÀ FAIT et vérifié (2026-12-06)

| Livrable | État | Preuve |
|---|---|---|
| Doctrine infrastructure | ✅ STRATEGIE.md §6 (paliers 0-3, ICP → HK/SG, MCP deux voies) | fichier vérifié |
| CUDA EP profil gated | ✅ pom profil `gpu` (`${ort.artifact}`), `jingembed.execution-provider=cpu\|cuda`, fail-fast AVANT téléchargement | build `-P gpu` OK ; 48/48 tests |
| Tests négatifs (pas de repli silencieux) | ✅ `ExecutionProviderTests` : hash+cuda refusé ; cuda indisponible → échec avant téléchargement, répertoire modèle intact | 2 tests verts (CPU) |
| Corrections nginx/README/EXIGENCES | ✅ allow-remote non requis pour proxy local ; « Host-header validation » retirée (n'existait pas) ; DirectML = impasse Java | fichiers vérifiés |
| CI de base durcie | ✅ ubuntu-24.04 épinglé, macos-arm64 honnête, job `build-gpu`, `versions:set` (tag = version interne), smoke app-image par OS, bornes flood relaxées, runners windows-2025/macos-15 | workflow réécrit (validé au premier push) |
| systemd + Dockerfile | ✅ `docs/deploy/jing-embed.service` (DynamicUser, HOME, curl vérifié, variante GPU documentée) + `docs/deploy/Dockerfile` (non-root, HEALTHCHECK, avertissement exposition) | fichiers vérifiés |
| `.gitattributes` | ✅ LF imposé (service/Dockerfile/sh/yml/md/java/properties) | fichier créé |
| Guide partie-13 | ✅ note datée « pas de GPU = renoncement de lancement » | `build_guide_avance.py --check` : 0 anomalie |
| p99 + bench | ✅ mesurés et au README (tour précédent) | 512 req/run, 0 rejet |

## 2. Ce qui reste — dans l'ordre (P = packaging, F = corrections avocat)

1. **Mesure GPU (phase B, palier 2)** : louer un GPU NVIDIA À L'HEURE (RunPod/Vast.ai),
   protocole : `scripts/bench.js` CPU vs CUDA (débit, p50/p99, RSS/VRAM) sur int8 ET fp32,
   puis banc `scripts/eval` (parité qualité — TF32 actif par défaut), puis re-réglage
   batching/threads/sémaphore mesuré. Seulement alors : publication d'un artefact GPU avec
   chiffres datés. Aussi : lire les release notes ORT 1.32.0 pour confirmer « CC ≥ 7.5 /
   R580 » et le statut cuDNN (dlopen — requis ou non pour bge-m3, à mesurer).
2. **Job CI linux-packages (P1)** : deb + rpm + tarball depuis UNE app-image (jpackage),
   smoke hash + smoke natives jshell, tests d'installation en conteneurs ubuntu:24.04 et
   fedora:41. Épingler le digest de la base Docker au premier build vérifié (F13).
3. **arm64 (P2)** : ajouter ubuntu-24.04-arm à la matrice (natives linux-aarch64 présentes
   dans le jar ORT 1.32.0 — preuve par le smoke natives) ; nécessite un repo PUBLIC
   (runners arm64 gratuits seulement en public). Repli : jar + JRE système.
4. **Variante nginx « exposition »** (TLS + auth_basic + real_ip + clé de rate limiting
   composite `$binary_remote_addr$remote_user`), testée en CI — prérequis de TOUTE vitrine
   publique (STRATEGIE §6 palier 0).
5. **Métriques + OpenAPI (D2)** : jauges queue/batch/503/RSS natif (Micrometer ne voit pas
   la mémoire ORT), smallrye-openapi sur /v1.
6. **Figer les révisions de modèles** (HF `/resolve/main/` et ModelScope `Revision=master`
   sont des tags mouvants → une mise à jour amont casse les démarrages) + message d'erreur
   d'intégrité avec instruction de purge du cache + durcir : refuser de démarrer si un
   fichier de modèle > 1 Mo n'a pas d'empreinte épinglée (aujourd'hui : simple WARN).
7. **Test CI anti-log de textes** (marqueur aléatoire + grep des logs) — la ligne rouge
   est tenue aujourd'hui (audit des 21 sites LOG), elle doit rester mécaniquement prouvée.
8. **Signature des artefacts** (cosign keyless / minisign) — décision explicite ; les
   .sha256 protègent de la corruption, pas de la compromission du compte.
9. **postinstall/postrm deb** pour installer l'unité systemd proprement.

## 5. Passe adversariale v2 (2026-12-07) — un avocat du diable par axe

Six rapports d'attaque, triés et intégrés. Les P0 ci-dessous sont CORRIGÉS (2026-12-07,
builds à l'appui) ; le reste est planifié avec ordre et propriétaire.

### 5.1 Corrections P0 appliquées le 2026-12-07

| Objet | Correction appliquée |
|---|---|
| Perte sèche (stratégie+production) | Checkpoint git : passe 2026-12-06 committée (9677310) |
| Sécurité : modèle non épinglé = WARN | **Refus de démarrage** sans empreinte (échappatoire `jingembed.model.allow-unpinned=true`) + test |
| Sécurité : allow-remote nu | **`jingembed.api-token` obligatoire** dès allow-remote (fail-closed au démarrage) + filtre REST 401 (santé exemptée) + tests + Dockerfile sans exposition en dur |
| Sécurité : « Host-header validation » fantôme | Retirée des README EN/ZH ; la défense réelle (Origin MCP + CORS fermée) est documentée telle quelle |
| Production : échec createSession CUDA peu clair | Message CUDA explicite (pilote/runtime/device-id) autour de createSession |
| Production : app-image GPU jamais fumée | job CI build-gpu : jpackage + smoke hash (jar GPU embarqué démarre) |
| Production : smoke CI sans logs | trap + cat du log en échec (release + gpu) |
| Production : Dockerfile exposé en dur | 0.0.0.0 + allow-remote retirés des ENV ; run documenté avec jeton |
| Production : timeout systemd 6 min | 15 min + note « downloader sans reprise .part » |
| Scalabilité : parade MCP perdue | Exemple upstream `hash $http_mcp_session_id` commenté dans nginx.conf |
| Design : created:0 | Vrai timestamp Unix sur /v1/models |
| Design : 503 sans Retry-After | En-tête Retry-After: 5 sur les 503 overloaded |
| Design : README_ZH périmé | Synchronisé : p95/p99 2026-12-06, FAQ GPU, sécurité jeton, honnêteté bench |
| Design : README EN public/privé mélangé | Note d'honnêteté (boucle fermée, split non profilé) ; « Ollama footprint plus lourd » non mesuré retiré |
| Performance : machine non décrite | Machine consignée : AMD Ryzen 5 7520U (8 cœurs), 16 Go RAM, JDK 25 |
| Performance : bench boucle fermée | bench.js : `--open-loop --rate` (latence depuis l'envoi prévu) + `--warmup` |
| Performance : répartition 134 ms non profilée | Reformulée « non profilé » (EXIGENCES) + chantier profilage ORT ci-dessous |
| Stratégie : veille périmée | STRATEGIE §1/§5 datées 2026-12-07 (TEI v1.10.0, fork Ascend à vérifier, Xinference 3.0.0, CrispEmbed, mcpproxy-go hybrid, SiliconFlow 实名+rate limits, Gitee AI ¥0,07/M) ; signal de pivot n°3 ALLUMÉ |
| Stratégie : monétisation non écrite | Règle d'or ajoutée : zéro revenu prévu, actif de réputation, options support/entreprise |
| Stratégie : checklist périmée | LANCEMENT-CHINE v0.2 : 48/48, gates variante exposition + révisions figées, bêta chinois |

### 5.2 Reste à faire, dans l'ordre (avec propriétaire suggéré)

1. **Repo + push + tag v0.2.0** — propriétaire : Thomas (comptes) + lead (git). Jour J à fixer
   (proposition 2026-12-14). Bloquant : TOUT le reste est invisible sans push.
2. **Figer les révisions de modèles sur commit SHA** + durcir le message d'erreur (purge du
   cache) — lead, AVANT le push (un tag main/master mouvant peut casser tous les démarrages).
3. **Variante nginx « exposition »** (TLS + auth_basic + real_ip + clé composite) testée en CI —
   lead, gate bloquant de toute vitrine (STRATEGIE §6).
4. **Mesure GPU à l'heure** (RunPod/Vast.ai) : bench CPU vs CUDA + banc qualité (TF32) +
   re-réglage batching — lead, avant toute location mensuelle et tout chiffre GPU.
5. ~~**bench.js open-loop exécuté et publié**~~ **FAIT le 2026-12-07** (agent-14, audit de nuit :
   genou 9,5-10 req/s, 281-315 rejets à 12 req/s, courbe de longueur 27→512 tokens ≈ linéaire
   13 + 4,6·n ms, lot mixte ×13,6 — publié au README EN/ZH).
6. **Métriques** (jauges queue/batch/503/RSS/CPU, healthz couplée au worker) — **FAIT le
   2026-12-09** (commit c5c767a : /q/metrics, /q/health/live|ready, /v1/ready, 77/77 tests).
7. **MCP multi-instances validé** (vrai client, sticky hash puis stateless 2026-07-28).
8. **linux-packages CI** (deb/rpm/tarball + smokes + tests d'installation), **arm64** avec vraie
   inférence ONNX, **cosign keyless**, scan **OSV** en CI (zlib ORT CVE-2026-85091 à surveiller),
   postinstall deb, test CI anti-log de textes, logs console EN (China-first), profilage ORT.
9. **Mom Test** : 1 entretien utilisateur + 1 issue mcpproxy-go avant 2026-12-14 — propriétaire :
   Thomas (contact) + lead (rédaction).

### 5.3 Verdicts notables des avocats (datés, pour mémoire)

- « Fable 5.2 » : **existe réellement** — Claude Fable 5.2 (Anthropic, 2026-11-09), 76,3 % de
  CyScenarioBench multi-étapes (The Hacker News, 2026-11) ; garde-fous bloquant
  exploitation/pentest : l'IA offensive accélère, elle ne crée pas de nouvelles classes
  d'attaque — la défense se dimensionne sur les failles classiques (P0 ci-dessus), pas sur
  un spectre.
- La prétention « parmi les plus rapides du monde » n'a **aucune mesure** derrière elle
  (aucun comparatif TEI/Ollama) : à ne jamais formuler avant le protocole comparatif daté.
- CrispEmbed = concurrent le plus proche du delta « 3 sorties, un binaire » : à évaluer
  (MCP natif ? binaire unique ? qualité chinois ?) — veille datée.
- Les déclencheurs de paliers de STRATEGIE §6 restent inobservables sans métriques : c'est
  l'item 6 ci-dessus, pas un détail.

### 5.4 Annexe — corrections F1-F16 (passe avocat technique, 2026-12-06) telles qu'appliquées

| # | Objet de la correction | Fichier cible |
|---|---|---|
| F1 | Fail-fast CUDA déplacé AVANT le téléchargement du modèle (testable sans réseau) | OnnxEmbeddingEngine.java |
| F2 | try/catch sur getEnvironment()/getAvailableProviders() : contexte explicite sur échec de lib native (UnsatisfiedLinkError) | OnnxEmbeddingEngine.java |
| F3 | Job CI build-gpu : `mvn -P gpu -DskipTests package` (preuve compilation/packaging GPU) | release.yml |
| F4 | Tests négatifs du fail-fast (hash+cuda refusé ; cuda indisponible → échec avant téléchargement) | ExecutionProviderTests.java |
| F5 | Note datée « pas de GPU = renoncement de lancement » (contradiction partie-13 levée) | partie-13-excellence-fonctionnelle.md |
| F6 | Prérequis GPU COMPLETS (DT_NEEDED : runtime CUDA 13 cudart/cublas/curand + cuDNN 9 installés séparément + pilote R580 + CC ≥ 7.5) dans 5 endroits | pom.xml, application.properties, README, EXIGENCES-PERFORMANCE, message d'erreur |
| F7 | Doc « toujours mvn clean package -P gpu » (binaire hybride sinon) | README, pom.xml |
| F8 | systemd : commentaire variante GPU (PrivateDevices=no + DeviceAllow char-nvidia*) | jing-embed.service |
| F9 | versions:set dans le job release (version interne = tag) | release.yml |
| F10 | Smoke de l'app-image par OS (moteur hash) avant publication | release.yml |
| F11 | systemd : command -v curl + message explicite (dépendance) | jing-embed.service |
| F12 | systemd : Environment=HOME=/var/lib/jing-embed (DynamicUser) | jing-embed.service |
| F13 | Dockerfile : note « épingler le digest au premier build vérifié » | Dockerfile |
| F14 | Runners épinglés : windows-2025 / macos-15 (ubuntu-24.04 déjà) | release.yml |
| F15 | .gitattributes créé (eol=lf : service/Dockerfile/sh/yml/md/java/properties/xml/js/json/conf) | .gitattributes |
| F16 | Bornes du flood e2e relaxées (ok 20-50, rejected ≥ 10) | release.yml |

## 6. Risques qui resteront risqués même après corrections (acceptés, datés)

- **R1** Perf et qualité GPU totalement inconnues : réglages hérités CPU, risque réel que
  CUDA soit plus lent sur bge-m3 int8 (transferts H2D/D2H) — tout dépend de la mesure (2).
- **R2** Déploiement GPU réel jamais testé (systemd PrivateDevices, DLL CUDA dans le PATH
  Windows, licence de redistribution cuDNN — propriétaire) : documenter avant de promettre.
- **R3** Crash-loop systemd par design (`StartLimitIntervalSec=0`) : assumé pour un serveur
  sans état, à surveiller.
- **R4** arm64 jamais exécuté : le jar contient les natives, seul un smoke CI le prouve.
- **R5** CI non validée jusqu'au premier push (labels runners windows-2025/macos-15,
  `versions:set`) : le premier push doit être surveillé.

## 8. Passe de nuit 2026-12-07 — campagne de mesure réelle + intégration

11 agents (3 perf, 2 scalabilité, 2 mémoire, 1 sécurité, 1 design, 1 stratégie, 1 production),
~4 h, mesures réelles sous verrou. Rapports complets + 114+ JSON bruts : docs/audit-nuit-2026-12-07/.

### 8.1 Résultats mesurés (publiés au README EN/ZH, datés 2026-12-07)

- Capacité open-loop int8 ≈ **5,3 textes/s mono-flux** (4,4 fp32) ; genou **9,5-10 req/s** ;
  ≥ 12 req/s → 281-315 rejets stables. « 9,3-9,4 » = boucle fermée seulement.
- Warmup : p99 **−38 %** (warmup 50 = standard honnête). Variance inter-passes CV 70 % sous
  le genou (régime bistable) — 3 répétitions obligatoires, chiffre unique = anecdote.
- Longueur : p50 ≈ 13 + 4,6·n ms (512t = 2,4 s) — « O(seq²) ×330 » réfuté sur cette plage ;
  MAIS 1 texte 512t dans un lot de 8 → lot **×13,6** (segmenter les longs).
- fp32 : ×1,5-1,65 plus lent ; wait-ms 60 s se déclenche ; qualité int8-vs-fp32 non
  « transparente » (5 bascules/111 paires) + sortie dense fp32 = token_embeddings (à revérifier).
- Mémoire : pire cas 64×16k conc 64 = **4,43 Go** commit privé (62/64 rejetées 503, serveur
  vivant) → borne queue-char-limit appliquée.
- Linéarité même machine **RÉFUTÉE** (2 instances ≈ 1,0× ; 0,80-0,95) — duo = isolation/HA.
- Machine : RAM réelle **16 Go** (pas 128 — corrigé partout).
- Comparatif : AUCUN bench public CPU bge-m3 daté n'existe — « plus rapide du monde » non
  mesurable sur données publiques ; protocole 1re passe (Ollama/CrispEmbed/FastEmbed) ≈ 2-4 h, 0 €.

### 8.2 P0 appliqués le 2026-12-07 soir (commit 8b9efd0, 44/44 tests, smoke réel OK)

- Race `queue.add` du worker → `offer` + spillover + try/catch Throwable (ouvrier increvable).
- Élagage des sorties ONNX (`Set.of(output)`) — ~128 MiB d'arène économisés par lot.
- `jingembed.batching.queue-char-limit` = 2^25 (admission par caractères) + test.
- Jeton constant-time (MessageDigest.isEqual) ; erreurs MCP génériques ; F2 résidu CUDA.
- CI : A0/A1/A2/A3 (YAML, versions:set bash, .app macOS, version tag) ; bench.js v2 ESM pur.
- Docs : RAM 16 Go ; chiffres de nuit au README EN/ZH ; STRATEGIE §1/§2/§6/§7 re-datées
  (stateless MCP actif, jamais hash session-id, pitch recentré) ; nginx least_conn ;
  EXIGENCES re-calibrées.

### 8.3 Reste pour demain (ordre + propriétaire)

1. **Guide** : corriger 5 incohérences (partie-12 timeout 30 s / options / coordinated.js ;
   partie-09 intra-op cores-1 + virtual threads actifs ; « 3,8 Go/128 Go » ; buffers directs) — checker obligatoire. Propriétaire : lead.
2. **Design-nuit** : coller Configuration EN/ZH + Premier démarrage + Roadmap dans les README ;
   logs FR→EN (65 messages, inventaire fourni) ; Retry-After cohérent. Propriétaire : lead.
3. **/mcp** : verrouiller l'exposition (Bearer en allow-remote ou behind-proxy) — P1 sécurité. Lead.
4. **ORT 1.33** (zlib CVE-2026-85091) + SBOM cyclonedx + cosign — à planifier.
5. **Figer les révisions de modèles** (commit SHA) AVANT le push. Lead.
6. **Repo public** : pousser SANS .deepseek-harness/ ni docs/audit-nuit-* (scinder). Thomas + lead.
7. **Protocole comparatif 1re passe** (Ollama/CrispEmbed/FastEmbed) — seul chemin vers
   « plus rapide » mesurable. Lead (après le lancement).
8. **mcpproxy-go** : issue « upstream MCP » prête (strategie-veille §3) — poster après push.
9. **Mom Test** : 10 questions prêtes (FR+中文) — entretien avant 2026-12-14. Thomas.

## 9. À vérifier ABSOLUMENT avant de committer/pusher


- [ ] Build CPU vert (48/48) — FAIT le 2026-12-08 (39/39 le 2026-12-06, 43/43 le 2026-12-07).
- [ ] Build `-P gpu` vert — FAIT le 2026-12-06 22:20.
- [ ] `build_guide_avance.py --check` vert — FAIT le 2026-12-06.
- [ ] Premier smoke Linux réel de l'unité systemd (mapping env→config + HOME) — à faire
      sur une machine Linux (CI ou VPS).
- [ ] Relire les release notes ORT 1.32.0 (CC 7.5, pilote 580, statut cuDNN) et citer la
      source — à faire avant toute affirmation publique.
- [ ] Rien ne logge de texte utilisateur (audit à refaire à chaque touche du chemin
      d'inférence) — propre aujourd'hui.
