# Passe Nuit d'Excellence 2026-12-13 — Plan de session

**Rédigé par :** lead. **Date :** 2026-12-12, 23h45 (Europe/Paris).
**Mission :** une nuit multi-agents pour combler les écarts MESURABLES sur les 5 axes
(Performance, Scalabilité, Sécurité, Design, Fonctionnel) + transverses (Stratégie,
Production) — afin de décider AU MATIN, sur preuves, de la date de livraison.
**Règle de la nuit :** on ne promet rien ; on mesure, on comble, on publie.
**Thomas dort.** Aucune question avant 8h ; les décisions humaines attendent dans
`decisions-pour-thomas-2026-12-13.md` (créé au matin par le lead).

## 1. État réel (vérifié 2026-12-12 23h40 — ne pas re-vérifier sans raison)

- git : HEAD = origin = `2febb54` ; CI **verte** sur main (run 32 success).
- Releases : **v0.2.1 = 12/12 assets** (Latest), v0.2.0 = 12/12. v0.2.1 = 85/85 tests ;
  main = **98/98 tests** (v0.3 codée + troncature corrigée, non taguées).
- **⚠️ Écart critique : la v0.2.1 publiée n'a PAS `usage.truncated` ni la v0.3.** Le
  lancement doit publier un binaire corrigé → **livrable n°1 de la nuit : v0.2.2**
  (tag + release notes EN/ZH + 12/12 assets via la CI).
- Working tree : contient des fichiers **NON committés d'une AUTRE session**
  (`README_ZH.md`, `docs/LANCEMENT-CHINE.md`, `docs/STRATEGIE.md`, `docs/passe-lancement/`,
  `docs/cursus/`, `docs/deploy/nginx-expose.conf`, `docs/L-ASCENSION-JING-EMBED.docx`) —
  **interdiction absolue de les committer, modifier ou écraser.** La nuit travaille dans
  `docs/passe-nuit-excellence-2026-12-13/` uniquement (rapports + data).

## 2. Ce qui est ACQUIS (ne pas refaire, ne pas contredire)

- Marche 1 publiée (70d1f9f) : **Jing n°1 des 5 moteurs mesurés sur les 3 scénarios**
  (TEI 1.10.1 mesuré : S1 186-202 ms, S2 4,1-4,9 t/s, S3 6,8 s ; précision TEI=torch cos
  1,000000 ; réserves publiées). Rapports : `tei-analyse-agent.md` + `data/tei/`.
- v0.3 sur main (`1ad1d26` + `a8bfa21`) : `encoding_format` float|sparse|multivector,
  sparse [batch,seq,1] mesuré par introspection, colbert [batch,seq,1024], batching groupé
  par tête, MCP `embed_sparse`/`similarity_sparse`/`rerank`, `scripts/hybrid.mjs` (selftest
  OK), 98/98 tests, smoke réel 3 têtes 200.
- Troncature corrigée (`a16d977`) : `usage.truncated` (court=false, 60×→true prouvés) ;
  bug latent DJL maxLength=512 corrigé.
- Chemin Chine prouvé en local (`data/china-test/RESULTAT-2026-12-12.md`) : ModelScope
  téléchargé 2,3 Go anonyme + 4 SHA-256 officiels fail-closed + smoke 200/1024 dims.
- Marche 4 publiée (`75270cc`) : guides Dify/FastGPT/LangChain + démo RAG ZH + rag-demo.mjs.
- Audit de nuit 2026-12-07 : axes sécurité/scalabilité/design déjà couverts (PLAN-PRODUCTION §5).
- Comptes (12/12) : GitHub récupéré (e-mail primaire `jingembed@gmail.com`, reset MDP) ;
  Gmail projet créé ; Gitee compte créé **sans repo** (téléphone +86 requis — mail support
  envoyé, `lancement/support-gitee-email.md`) ; ModelScope/OSChina parqués (même cause).
  → Le lancement **ne dépend pas** des miroirs : GitHub + HelloGitHub (formulaire) suffisent.

## 3. Les écarts restants par axe (les questions de la nuit)

### Axe 1 — Performance
1. **GPU jamais mesuré** (hard gap n°1) : préparer la campagne RunPod/Vast.ai (protocole +
   scripts prêts, budget 10-40 € accordé en principe) — l'exécution attend le lead/l'argent.
2. **Re-run Jing le même jour que TEI** (les cellules comparatives datent de jours
   différents — réserve déclarée) : rejouer Jing int8 (modèle en cache local) avec la
   matrice S1/S2/S3 × 3 pour resserrer le tableau.
3. **Latence des nouvelles têtes** : sparse et colbert sur le modèle réel — mesurer p50/p99
   et payloads (jamais mesurées) ; le smoke v0.3 n'a vérifié que les dimensions.
4. **Chemin Chine fp32 = 1,9 s/embedding mesuré** — documenter honnêtement (pas un bug).
5. Warmup fp32 191 s / warmup int8 : à documenter dans les limites du produit.

### Axe 2 — Scalabilité
1. **Linéarité N×C (E4, 2 machines)** : jamais mesurée — préparer le protocole exact.
2. **Bascule douce E6** (kill -TERM sous charge, 0×5xx) : jamais mesurée — protocole + échéance.
3. **systemd/Dockerfile** : jamais smoke-testés sur Linux réel — protocole CI ou VPS.
4. **Bornes mémoire après v0.3** : re-mesurer la file (queue-char-limit) et l'arène avec les
   têtes sparse/colbert actives (le plafond 16 ColBERT est calculé, pas mesuré en charge).
5. **nginx expose** : config livrée par l'autre session, CI jamais câblée — préparer le job CI.

### Axe 3 — Sécurité
1. **Rescan de la NOUVELLE surface v0.3** : `encoding_format` (injection, tailles),
   payload sparse 2048 entrées (borne réelle), colbert (16×512×1024 floats par doc — DoS
   potentiel du rerank MCP), les 3 nouveaux outils MCP (jeton, bornes, erreurs).
2. **Filtre de jeton** : vérifier que /v1/embeddings + /mcp couvrent bien les nouveaux chemins.
3. **CVE/dépendances** après l'ajout v0.3 (aucune nouvelle dépendance ajoutée — à confirmer,
   ORT/Netty/Quarkus déjà épinglés).
4. **Secrets** : hygiène — le mot de passe Gitee a été affiché en clair dans des captures
   (action Thomas : le changer) ; aucun secret dans le repo (re-grep).

### Axe 4 — Design
1. **Description + topics GitHub TOUJOURS VIDES** (API : description=null) — à remplir lundi
   matin (action Thomas 2 min, texte prêt dans la checklist).
2. **README** : `usage.truncated` et `encoding_format` ne sont PAS documentés (v0.2.2/v0.3
   doivent l'être au README EN) ; la note macOS obsolète du corps de release v0.2.1 (action
   Thomas non faite) ; le pitch EN est réservé à l'autre session (ne pas toucher README_ZH).
3. **Release notes v0.2.2** EN/ZH : à rédiger (troncature + chemins Chine + v0.3 sur main).
4. Cohérence erreurs/messages (les nouveaux 400 sont testés — re-vérifier les textes ZH).

### Axe 5 — Fonctionnel (Chine d'abord)
1. **HelloGitHub** : brouillon prêt (`passe-excellence/lancement/soumission-hellogithub.md`
   + `passe-lancement/hellogithub.md`) — relire et figer la version à envoyer lundi.
2. **Pitch honnête** : intégrer le résultat TEI (les textes du jour J datent d'avant la
   mesure TEI) — mettre à jour EN/ZH avec les chiffres datés 2026-12-11.
3. **Bêta-testeur chinois** : issue de recrutement prête (`passe-lancement/`) — à poster au
   lancement ; V2EX compte à créer (éligibilité mi-janvier).
4. **Test VPS Chine (option A)** : préparer le pack (guide Alibaba Cloud + script unique) —
   exécution dimanche avec Thomas si accord, sinon documenté comme à faire.
5. **Décision de date** : le matin, binaire et datée (14/12 ou nouvelle date ferme), sur
   l'état des livrables ci-dessus.

### Transverses
- **Production** : tag **v0.2.2** (après build+tests AVANT/APRÈS) → la CI publie 12/12
  assets → vérifier le nombre d'assets (piège macOS documenté).
- **Stratégie** : garde-fou monétisation (rien sans signaux) ; le 14/12 prime toujours.

## 4. Organisation de la nuit

- **Agents (1 par axe)** : rapport `docs/passe-nuit-excellence-2026-12-13/<axe>-agent.md`
  + `data/<axe>-*.json` ; lecture seule du reste du repo ; faits datés ; jamais de code modifié.
- **Avocats du diable** : au moins 2, qui attaquent les rapports des autres (les points faibles).
- **Lead** : intègre, tranche, build+tests si code touché, commit daté, écrit la synthèse
  du matin + `decisions-pour-thomas-2026-12-13.md`.
- **Ordre** : (1) v0.2.2 ready (le plus urgent), (2) les 5 axes en parallèle, (3) synthèse.

## 5. Règles d'or (rappel, non négociables)

1. Rien ne s'affirme sans mesure : date + machine + commande + JSON brut ; p99 = 3 reps +
   warmup 50 ; « à vérifier » sinon.
2. Les agents produisent des RAPPORTS ; le lead intègre (build + tests AVANT/APRÈS, commit daté).
3. Zéro effet de bord : campagne auto-contenue dans UN appel (verrou `.bench-lock`
   try/finally + kill de SON PID) ; jamais de build pendant qu'un serveur tourne ;
   jamais `Get-Process java | Stop-Process`.
4. Zéro hallucination : tout fait externe sourcé + daté ; franc, jamais d'optimisme.
5. Confidentialité : aucun secret en clair ; identité « Thomas Jing », jamais de lien
   nom réel ↔ projet ; ne pas toucher aux fichiers non committés des autres sessions.
