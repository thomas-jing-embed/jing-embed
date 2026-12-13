# 00 — Synthèse PRO (analyse & texte) — Passe Nuit d'Excellence 2026-12-13

**Rédigée par :** lead (session V4 PRO, ANALYSE/TEXTE), 2026-12-13 00:15-00:45 (Europe/Paris).
**Périmètre respecté :** lecture seule du repo + veille web ; AUCUNE mesure locale, AUCUN
serveur, AUCUN benchmark, AUCUN commit ; toutes mes écritures sont dans
`docs/passe-nuit-excellence-2026-12-13/pro/`. Fichiers des autres sessions : non touchés.

---

## 1. Ce qui est FAIT (livrables pro/, tous datés 2026-12-13)

| Axe | Rapport | Brouillons livrés avec |
|---|---|---|
| **Sécurité** | `securite-agent.md` | protocole de mesure rerank (§3.5) pour la session Flash |
| **Design** | `design-agent.md` | `release-notes-v022-en.md`, `release-notes-v022-zh.md`, `patch-readme-en-v022.md`, `checklist-thomas-lundi-14-12.md` |
| **Fonctionnel/Stratégie** | `fonctionnel-strategie-agent.md` | `pitch-v2-en.md`, `pitch-v2-zh.md`, `soumission-hellogithub-finale.md`, `pack-vps-chine.md` + `test-vps-chine.sh`, `question-date-14-12.md` |

## 2. Verdicts clés (détails dans les rapports)

### Sécurité — verdict : v0.3 n'introduit AUCUNE faille P1/P2 ; 2 recommandations P3 + 1 mesure à faire

1. **Zéro dépendance ajoutée en v0.3** (pom.xml identique v0.2.1→HEAD, vérifié par git).
2. **encoding_format** : validation stricte, écho JSON-échappé, corps borné 4 Mo → pas
   d'injection exploitable. **Sparse** : borne réelle = **min(max-tokens=512,
   sparse.max-entries=2048) = 512** par défaut — le 2048 est un plafond mort en config
   défaut (à documenter tel quel).
3. **ColBERT/rerank MCP** : arène ≤ 32 MiB/chunk, heap ≤ ~44 Mo/appel, MaxSim pire cas
   ≈ 5,4 G MACs ≈ 1-3 s mono-thread — exécuté sur **thread worker** (doc officielle
   quarkus-mcp-server 2.1.x : retour non-async = blocking par convention), donc pas de
   blocage d'event loop ; risque résiduel = saturation du pool worker (20 threads) par
   ~20 reranks concurrents authentifiés. **À mesurer (protocole fourni), pas bloquant.**
4. **Filtres de jeton** : les 3 nouveaux outils vivent sur `/mcp` déjà couvert ;
   `encoding_format` ne crée aucun chemin réseau. Rien à faire.
5. **CVE veille 2026-12-13** : Netty 4.1.142.Final absorbe les 2 CVE du 10/12 ; Jackson
   2.21.8 (BOM 3.40.1.2) couvre les 6 CVE récentes ; DJL 0.40.0 > 0.37.0 (CVE-2026-85228) ;
   ORT 1.32.0 hors range CVE-2026-14647 ; **CVE-2026-149279 (MCP ReDoS)** inapplicable
   (aucun @Resource) et corrigée dans MCP 2.1.1 → **bump 2.1.0→2.1.1 recommandé (P3)** ;
   ORT 1.33 toujours non publié (veille maintenue).
6. **Secrets** : re-grep des fichiers suivis → 0 hit. Action Thomas : changer le mdp Gitee.

### Design — verdict : tout est prêt, application conditionnée au tag

- Release notes EN/ZH **prêtes à coller**, honnêtes sur les 2 « jamais mesuré » (latence
  des têtes ; qualité hybride) et sur le chemin Chine (local 12-12, pas encore réseau
  chinois, fp32 dense-only, 1,9 s/emb).
- **README EN : usage.truncated et encoding_format ne sont PAS documentés** → 4 blocs
  exacts prêts (`patch-readme-en-v022.md`), à appliquer APRÈS publication v0.2.2 (les faits
  annoncés ne sont vrais qu'au tag). La section Performance contient déjà TEI (OK).
- **Clics Thomas consolidés** (checklist) : About (description + website + 10 topics,
  textes exacts — API du 13/12 confirme `description=null`, `topics=[]`), note macOS v0.2.1
  à supprimer (confirmée présente, assets macOS arrivés le 10/12 02:41 UTC), corps v0.2.2,
  mdp Gitee, HelloGitHub.

### Fonctionnel/Stratégie — verdict : textes à jour, TEI intégré avec réserves, date prête

- Pitch v2 EN/ZH : « n°1 des **5** moteurs mesurés sur les 3 scénarios » avec l'écart S1
  ≈ +7 % écrit tel quel + réserves d'équité ; règle « 3 sorties servies » désormais
  autorisée APRÈS v0.2.2 avec les 2 réserves accolées.
- HelloGitHub **figé** (base = brouillon 12-10, TEI ajouté, 98/98, 5 outils MCP, mentions
  Gitee/GitCode retirées) — à envoyer lundi après pré-vérification, un seul canal.
- Pack VPS Chine prêt (guide + script unique, aucun secret, ICP inutile pour un test,
  résultat = fait daté ou réserve conservée — jamais bloquant).
- Monétisation : rappel STRATEGIE §7 (rien sans signaux) — hors débat cette nuit.
- Date : 6 critères binaires + liste des non-bloquants + arbre de décision
  (`question-date-14-12.md`).

## 3. Contre-lecture Flash — état à 00:15 (première passe, rapports d'axe pas encore écrits)

- **Lu et validé** : `flash/JOURNAL.md` + data. À 00:07, tag annoté **v0.2.2** créé sur
  `2febb54` (= HEAD = origin) et poussé → CI réveillée. Build+tests **AVANT** : 98/98, 0
  échec (surefire 18 fichiers) ; artefacts cohérents (quarkus-app 101 928 510 o ; uber-jar
  101 683 775 o, sha256 9b42910a…).
- **Points de vigilance pour la relecture du matin** (à vérifier quand les rapports
  Flash arrivent) : (1) build+tests **APRÈS** le tag (le run CI sur le tag doit servir de
  preuve) ; (2) 12/12 assets + badge Latest sur v0.2.2 (piège macOS documenté) ; (3) les
  chiffres de latence des têtes sparse/colbert (jamais mesurés — toute valeur devra porter
  machine+date+JSON) ; (4) le nom de l'uber-jar local reste `0.2.0-SNAPSHOT` (normal :
  `versions:set` ne s'applique qu'au build du tag — ne pas s'alarmer) ; (5) aucune
  contradiction avec mes bornes statiques (arène 32 MiB, sparse ≤ 512, MaxSim ~5,4 G MACs).
- **Non fait ici (rapports Flash absents au moment de ma fin)** : la contre-lecture ciblée
  complète (chiffres douteux, hypothèses non vérifiées) — à faire par le lead au matin dès
  que les rapports existent ; mes points (1)-(5) ci-dessus en sont le canevas.

## 4. Ce que le lead doit encore faire AU MATIN (dans l'ordre)

1. **Relire les rapports Flash** avec les points §3 (contre-lecture ciblée) + compléter la
   synthèse finale + `decisions-pour-thomas-2026-12-13.md` (décisions humaines : date,
   choix de la vidéo, QR WeChat, sort des dossiers `docs/passe-*` publics — Q1 de
   gates-14-12 toujours ouverte).
2. **Vérifier la release v0.2.2** (12/12 + Latest) puis appliquer `patch-readme-en-v022.md`
   au README EN et committer (le README_ZH reste à l'autre session — coordonner).
3. **Coller les release notes** dans le corps v0.2.2 (EN) — ou guider Thomas (checklist §3).
4. **Décision de date** sur les critères C1-C6 (`question-date-14-12.md`) — si tout est
   vert : **14/12 maintenu**.
5. **Présenter à Thomas** : checklist de clics + soumission HelloGitHub + (si dimanche)
   exécution du pack VPS Chine.

## 5. Limites assumées de cette session (à dire à la contre-expertise)

- Mes verdicts sécurité sont **statiques** (lecture de code + docs officielles), pas des
  mesures : le threading MCP (worker, pas event loop) repose sur la doc 2.1.x, pas sur une
  observation ; le « 1-3 s » du MaxSim est un ordre de grandeur calculé, étiqueté « à
  mesurer » partout.
- Les textes ZH (release notes, pitch, HelloGitHub) sont rédigés avec soin mais méritent
  une relecture par la session ZH/Thomas avant collage (règle de prudence assumée).
- La soumission HelloGitHub annonce « 3 sorties servies » : elle n'est valable qu'APRÈS la
  publication v0.2.2 — la pré-vérification §1 du fichier figé l'exige explicitement.

*Lead (session Pro), 2026-12-13 00:45. Fin de mon périmètre de nuit ; la suite appartient
au matin (relecture croisée + décisions).*
