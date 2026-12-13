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
