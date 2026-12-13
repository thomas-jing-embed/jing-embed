# Journal de la passe du 2026-12-13 (jour)

- 12:37 — début de la passe (Thomas présent toute la journée). Décision : pas d'installation
  GPT/Codex aujourd'hui (détour inutile pour le frontend) ; priorité aux preuves et au pack
  de lancement du 22/12.
- 12:40 — plan du jour + périmètre d'écriture (`00-plan-jour.md`).
- 12:45 — README EN corrigé : MCP 5 outils, `encoding_format` + `usage.truncated`, re-mesure
  v0.2.2 datée (S1 133,7-153,9 ms / S2 8,80-8,83 t/s / S3 157,9-186,3 ms), chemin Chine
  2026-12-12, plafonds par tête, Roadmap « v0.2.2 shipped » avec latences mesurées.
  **Contradiction mémoire publique corrigée** : le README ne dit plus « RSS ~1,27 Go » ;
  il publie 4,40 Go WS au repos / 7,05 Go pic / 8,69-8,74 Go private (13/12), avec la
  mention « non reproduit » et la recommandation ≥ 8 Go par instance.
- 12:45 — GitHub About rempli (description + website + 10 topics) via API propriétaire ;
  note macOS obsolète retirée de la release v0.2.1 ; `Latest` toujours v0.2.2 (vérifié).
- 12:50 — MCP : smoke réel **14/14 PASS** sur le serveur v0.2.2 — 5 outils listés, `embed`,
  `similarity`, `embed_sparse`, `similarity_sparse`, `rerank` appelés avec succès, bornes et
  tri vérifiés. Preuve : `data/mcp-smoke.json`.
- 12:50 — `scripts/hybrid.mjs --selftest` : **SELFTEST-OK** (RRF k=60 + MaxSim). Grep secrets
  fort : 0 hit.
- 12:39-12:49 — TEI : conteneur démarré, prêt en **9 min 24 s** (health 200, « Ready »).
  Puis **bug de mon script** : en mode `SkipContainer`, il exécutait `docker rm -f` avant de
  vérifier → conteneur chargé détruit. Script corrigé ; conteneur relancé à 13:15.
- En attente : matrice TEI S1/S2/S3 ×3, contrôle uber-jar, audit mémoire, commit/push,
  rapport du jour.
- 15:08-15:18 — **matrice TEI même jour** sur conteneur pret (SkipContainer) : S1 p50 197,9/225,3/216,6 ms ; S2 4,42/4,37/4,08 t/s (p50 3,2-3,4 s) ; S3 p50 6,6/6,1/7,6 s ; **0 rejet**, drift ≤ 33,6 ms. Face à Jing 13/12 : ~1,4-1,7x en S1, ~2,0-2,2x en S2, ~33-48x en S3.
- 15:20 — conteneur TEI arrete et supprime ; plus aucun java ; verrou absent.
- 15:42 — README : comparatif **meme jour** ajoute (les deux cellules 2026-12-13) ; corps de la release v0.2.2 mis a jour (10 320 caracteres, TEI meme jour + MCP 5 outils).
- 15:45 — commit **9054fdd** (README + rapports nuit flash/pro + passe du jour, 136 fichiers) pousse sur origin/main (= 9054fdd).
- 15:44-15:48 — controle **uber-jar S1** (meme flags, 3 reps) : p50 154,6/147,1/147,3 ms, 0 rejet -> identique a quarkus-app ; **packaging exclu** comme cause de l'ecart 12-09 (flags/etat machine).
- 15:51 — audit memoire : apres prechauffe 16c64, **WS 4,72 Go / private 9,11 Go** ; jcmd VM.native_memory refuse par le sandbox (attach Access denied) -> attribution JVM/ORT reportee, README deja qualifie.
- 15:52 — CI : run du commit 9054fdd rouge sur **429 Maven Central** (infra) ; commit 4c4d4f1 vert ; relance de la jambe echouee demandee.
