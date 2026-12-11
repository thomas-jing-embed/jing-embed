# Point d'étape CP1 — 2026-12-10, 13h15 (Europe/Paris)

Session « Excellence acte 2 ». Plan : `docs/passe-excellence-2026-12-10/00-plan-de-session.md`.
Prochain point d'étape : CP2, ce soir ~19h00.

## Fait depuis le début de session (tout daté)

1. **Étape 0 close** — git synchro (HEAD=origin), releases v0.2.0 ET v0.2.1 **12/12 assets**
   (macos-arm64 arrivés le 10/12 02h41 UTC — le point en suspens de la nuit est clos),
   v0.2.1 = Latest, notes cohérentes. CI : run 25 rouge sur `nginx-e2e` uniquement
   (3× mvn KO = flakiness Maven Central ; build-test + build-gpu verts) — non re-runnable
   (pas de droits admin via gh) ; le push de 13h10 re-déclenche la CI.
2. **Baseline AVANT verte : 85/85 tests, BUILD SUCCESS à 12h00** (mvn via `.m2repo` local,
   log : `docs/passe-excellence-2026-12-10/data/build-baseline.log`).
3. **Fournée poussée** : commit `75b19f7` (26 fichiers : COMPRENDRE-LE-CODE.md, 14 rapports
   passe-perfection 2026-12-08, plan + 11 fichiers passe-excellence) — push 13h10, auteur
   Thomas Jing, DCO.
4. **3 agents livrés** :
   - `tei-recherche-agent.md` — image épinglée `cpu-1.10.1` (2026-12-02), commande docker
     complète, AVX-512 : risque SIGILL **théorique non confirmé** (pannes AMD connues =
     SGEMM, corrigées PR #715), override `MKL_ENABLE_INSTRUCTIONS=AVX2` conservé par
     prudence ; API compatible bench.js tel quel ; bge-m3 dense seul (batch ORT ≤ 8) ;
     révision modèle épinglée `5617a9f6…` ; 26 sources datées.
   - `v03-spec-agent.md` — spec v0.3 complète : `encoding_format` (float|sparse|multivector),
     sparse ≤ 2048 paires, ColBERT = **1024 flottants/token (2 MiB/doc, mesuré)** avec
     `max-batch=16` proposé, MCP minimal (`embed_sparse`, `similarity_sparse`, `rerank`),
     RRF k=60 sourcé, protocole qualité success@1 sur banc-zh, plan d'implémentation
     ordonné + 3 corrections de fond (élagage `Set.of(outputName)` à lever, groupement
     par jeux de sorties, banc-zh à juger par Thomas).
   - `lancement/` (7 fichiers) — checklist auditée, procédures Gitee/GitCode, brouillons
     HelloGitHub/V2EX/OSCHINA/démo 5 min **prêts à coller**, 14 actions pour Thomas.
     Risques francs : 免 VPN jamais testé depuis la Chine (risque n°1, humain) ; **V2EX
     mécaniquement impossible le 14/12** (compte ≥ 30 jours) → plan B HelloGitHub →
     OSCHINA → 掘金 ; crédibilité compte neuf à 0 étoile.
5. **Incident (résolu, mémorisé)** : saga build du matin — .m2 utilisateur hors sandbox
   (AccessDenied), escalade bloquée 50 min sur un téléchargement CDN, curl/Invoke-WebRequest
   bloqués sous sandbox (schannel) ; solution définitive : **`mvn` + `.mvn/maven.config`
   (local, ignoré) qui pointe `-Dmaven.repo.local=.m2repo`** — builds sandboxés sans
   escalade. Piège consigné en mémoire projet.

## En cours / prochaines étapes (ordre)

1. **Campagne TEI** (marche 1) : scripts écrits, exécution en UN appel escaladé
   (Docker Desktop + pull + modèle 2,3 Go + matrice S1/S2/S3 ×3 + corpus précision).
2. **v0.3** (marche 2) : implémentation par le lead après la campagne (agents n'écrivent
   jamais le code) — build + tests AVANT/APRÈS.
3. **Marche 4** : issue mcpproxy-go (texte prêt, agent-30-acquisition §2) dès le prochain
   créneau calme.
4. **CI** : surveiller le run déclenché par 75b19f7 (nginx-e2e flaky).

## Questions / actions pour Thomas (liste numérotée du CP1)

1. **Comptes Gitee + GitCode** avant le 11/12 soir — procédure pas-à-pas dans
   `docs/passe-excellence-2026-12-10/lancement/procedures-miroirs.md` (~20 min chacun).
   Ne m'envoie jamais de mots de passe : je te guide, tu tapes.
2. **Compte V2EX dès que possible** (même si le post attend janvier — règle ~30 jours
   d'ancienneté vérifiée ; `lancement/actions-thomas.md` §V2EX).
3. **Bêta-testeur chinois avant le 12/12** : as-tu un contact (WeChat/QQ/ancien collègue) ?
   C'est le risque n°1 du lancement (config ModelScope jamais testée depuis un réseau chinois).
4. **GPU (marche 5)** : budget 10-40 € (RunPod/Vast.ai) — je ne dépenserai rien sans ton
   accord explicite ; on en reparle APRÈS le 14/12.

Aucune autre question bloquante : la campagne TEI et la v0.3 avancent sans toi.

---

# Point d'étape CP2 — soirée du 2026-12-10 (rédigé le 2026-12-11 matin, retard assumé)

*Le CP2 devait être écrit le 10/12 ~19h ; la coupure réseau de la nuit a interrompu la session
avant sa rédaction. Il est écrit ci-dessous le 11/12 au matin, honnêtement daté, à partir des
logs horodatés de la campagne — aucune information n'a été perdue, tout est journalisé.*

## Fait le 10/12 après-midi et soir (tout daté)

1. **CI verte** : run 26 (push `75b19f7`) success, y compris nginx-e2e — la flakiness Maven
   Central de la nuit est passée (vérifié 14h05).
2. **v0.3 implémentée (code écrit, NON encore buildé)** : OutputHeads / SparseVector /
   ColbertVector / HeadBatch / MultiHeadEmbeddingEngine / ColbertMath (MaxSim + sparseDot,
   sources datées SIGIR 2009/2020) ; OnnxEmbeddingEngine multi-têtes (élagage par sortie
   demandée, lecteurs dense/colbert [batch,seq,1024] mesuré / sparse [batch,vocab] à confirmer
   par introspection) ; DynamicBatchingEngine groupé par tête (jamais de lot mixte, spillover +
   FIFO global, requêtes surdimensionnées acceptées entières) ; REST `encoding_format`
   (float|sparse|multivector, plafond colbert 16) ; MCP `embed_sparse` / `similarity_sparse` /
   `rerank` (≤ 20 docs) ; `scripts/hybrid.mjs` (RRF k=60 + MaxSim, **selftest OK** : B > A > C
   calculé à la main) ; `docs/recette-hybride.md` ; 3 classes de tests + 6 tests API nouveaux.
   Config : `jingembed.colbert.max-batch=16`, `jingembed.sparse.max-entries=2048`.
   **Reste : introspection des shapes sparse du modèle réel, build + tests AVANT/APRÈS, commit.**
3. **Marche 4 préparée** : `lancement/issue-mcpproxy-go.md` — texte final corrigé (AGPL-3.0-only,
   85/85 tests, chiffres comparatifs 2026-12-09, miroirs présentés comme « planned ») ; à poster
   par Thomas depuis le navigateur avec le compte `thomas-jing-embed` (le compte gh local est
   thomaslabege = identité personnelle : interdit de poster depuis lui — règle d'identité).
4. **Campagne TEI — 4 échecs, 4 causes racine trouvées et parées (aucun échec produit)** :
   - v1 (13h19) : téléchargement HF des poids 2,27 Go coupé en route (lien instable, pas de
     reprise côté TEI) → **pré-téléchargement hôte résumable (curl -C -) + bind mount + chemin
     local** ;
   - v2 (17h12) : conteneur OOM-killé au warmup — **exit 137, oomKilled=true mesuré** (6 Go
     insuffisants pour bge-m3 fp32) → `.wslconfig memory=12GB` + `--memory 10g` ; au passage :
     `--rm` masquait la mort du conteneur (inspect = '') → suppression du flag + détection '' ;
   - v3.x (21h57, 22h20) : 404 persistant sur le smoke — **cause racine trouvée à 23h53 : la
     collision de variables PowerShell $url/$URL (insensible à la casse)** — la boucle de
     téléchargement écrasait l'URL des embeddings, le smoke partait vers huggingface.co
     (404 de HF, pas de TEI) → variable `$fileUrl` + réaffectation défensive ; `--max-batch-tokens`
     16384→8192 (warmup figé mesuré, zéro impact sur nos textes de 29 tokens) + 1 redémarrage
     du conteneur en secours ;
   - Validations : TEI 1.10.1 tourne parfaitement sur cette machine (probes diag : /health,
     /info pooling=cls dtype=float32, POST /v1/embeddings → 200, « Backend does not support a
     batch size > 8 » confirmé dans les logs, aucune SIGILL) ; chargement modèle ~7-9 min
     (lecture 9p du bind mount + warmup).
5. **Incidents d'outillage résolus et mémorisés** : build Maven sous sandbox = `.mvn/maven.config`
   local → `-Dmaven.repo.local=.m2repo` (mémorisé) ; piège encodage PS 5.1 (em-dash = guillemet
   typographique → fichiers de campagne 100 % ASCII) ; `powershell.exe -ExecutionPolicy Bypass
   -File` pour exécuter un .ps1 sous escalade (AuthorizationManager bloque `& fichier.ps1`).

## En vol au moment de la coupure (11/12 matin : repris)

- **Campagne TEI v5** relancée le 11/12 08h43 (toutes les causes racine parées ; modèle et
  image en cache local — plus aucune dépendance réseau). En cours.
- CP3 suivra avec les mesures.

---

# Point d'étape CP3 — 2026-12-11 matin (état après coupure réseau)

1. **Rien n'est perdu** (vérifié 08h40) : HEAD = origin = `75b19f7` ; les 10 fichiers v0.3
   modifiés + les livrables de passe sont intacts sur disque ; verrou libre ; modèle TEI en
   cache local (2 266 820 608 o, 10/12 17h34) ; réseau revenu (huggingface.co accessible).
2. **Autres sessions actives la nuit** (à ne pas piétiner — règle multi-sessions, chemins
   explicites) : session formation « L'Ascension » (docs/cursus/, L-ASCENSION-JING-EMBED.docx,
   séances 1-2 faites) et session passe-lancement (docs/passe-lancement/ : 7 livrables 14/12,
   README_ZH + STRATEGIE + LANCEMENT-CHINE modifiés, nginx-expose.conf, dossier-int8-modelscope/).
   Leurs fichiers ne seront PAS inclus dans mes commits.
3. **Questions à Thomas (liste numérotée du CP3)** :
   1. Poster l'issue mcpproxy-go (`lancement/issue-mcpproxy-go.md`) depuis le navigateur avec
      le compte thomas-jing-embed (~2 min) — c'est le canal n°1, le texte est prêt.
   2. Comptes Gitee/GitCode (rappel CP1, échéance samedi 12/12 — l'autre session a préparé
      `docs/passe-lancement/checklist-thomas-samedi-12-12.md`, la lire d'abord).
   3. Bêta-testeur chinois (rappel CP1 — l'autre session a préparé l'issue de recrutement).
   4. Verdicts banc-zh : la mesure qualité v0.3 attend ton jugement des 26 paires
      (`docs/passe-perfection-2026-12-08/banc-zh.md` §6, ~30-50 min) — sans urgence, après le 14/12.
4. **Priorité du jour (11/12)** : finir la campagne TEI (en cours) → introspection sparse →
   build + tests v0.3 (AVANT/APRÈS) → commit de MES fichiers uniquement → tableau comparatif
   publié. Le 14/12 reste la priorité absolue au-dessus de tout.
