# EXECUTION-TERMINEE

# ETAT — Passe code 2026-12-14 — Session Flash (exécution)

## GATE d'entrée
- `pro/02-plan-execution.md`, `pro/01-backlog.md`, `pro/ETAT.md` présents ; `pro/ETAT.md`
  contient `REVUE-TERMINEE` → **GATE OK** (2026-12-14 12:27). `pro/` jamais modifié (lecture seule).

## Résultat global (mis à jour 2026-12-14 ~17:15)
- **T0-T22 traités** : 16 tâches = commits (T1-T16) ; T17-T21 = mesures datées ; T18/T20/T21
  variantes mesurées puis revertées avant décision ; `pro/` intact.
- **Décisions de Thomas (2026-12-14 ~17:00)** : Thomas a délégué (« je te suis dans tes
  décisions »). Décidé et appliqué : **Q1 → (a) committé** (`9264a00`), **Q2 → (a) committé**
  (`a5f324a`, après mesure complémentaire du premier appel), **Q3/Q4/Q8** déjà appliqués,
  **Q5 (a)** en T13, **Q6 → pas de sémaphore committé, limite documentée au README**,
  **Q7 (b)** rien.
- **Tests** : baseline 98/98 → **125/125 vert** (98 + 27 nouveaux), `mvn package` BUILD SUCCESS
  au HEAD `a5f324a`.
- **22 commits** depuis `29d8079` — **poussés sur `origin/main` le 2026-12-14 17:10**
  (`29d8079..a5f324a main -> main`, fast-forward) ; **aucun tag, aucune release**.
  CI `build` run 49331328983 sur `a5f324a` : `build-test` ✅ (125 tests), `build-gpu` ✅,
  `nginx-e2e` ✅ (dont le nouveau pas « Sondes exemptées du rate limiting (bascule sous flood) »),
  `release` skipped (normal sans tag).
- `.bench-lock` absent, port 8858 libre, aucun serveur résiduel.

## Décisions Thomas (Q1-Q8)
| Q | Décision | Application |
|---|---|---|
| Q1 (C-C2) | Thomas délègue → **option (a) rejeter les scalaires** | commit `9264a00` (embeddingsRejectScalarEntries + tokenArrayEntriesAreRejected ; 125/125) ; branche/worktree Q1 supprimés après application |
| Q2 (C-B1) | Thomas délègue → **option (a) warmup réduit, après mesure** | commit `a5f324a` ; mesure Q2 : cold start 8,0-11,7 s, premier appel dense 520-785 ms puis 169-394 ms, sparse/colbert 205-352 ms, S1 p50 148,8-210,5 ms (2 campagnes), pas de régression ; README mis à jour |
| Q3 (C-E1) | défaut (b) message enrichi | commit `266b635` |
| Q4 (C-H2) | défaut (b) refuser hf-mirror + documenter | commit `8dd4cd4` |
| Q5 (C-A2) | défaut (a) attente illimitée | T13 `a8e00e6` |
| Q6 (C-D1) | **pas de commit du sémaphore ; limite documentée** | note README (dans `a5f324a`) : rerank pire cas 55,8-59,6 s, témoin ×196 à c=1, timeouts c≥5, sémaphore=2 inefficace |
| Q7 (C-I4) | défaut (b) après lancement | rien fait |
| Q8 (C-J5) | défaut (b) archiver avec note | `349ca53` + `d9c582e` |

## Tâches T0-T22
| id | statut | commit | test | mesure / preuve |
|---|---|---|---|---|
| T0.1 | FAIT | — | 98/98 baseline | `flash/data/baseline.txt` |
| T0.2 | FAIT | — | — | ce fichier + `flash/04-execution-log.md` |
| T1 C-C1 | FAIT | `9f40246` | 99/99 | message `… null …` → `… float …` |
| T2 C-C6 | FAIT | `ad55711` | 100/100 | écho 200 chars → 64 + `…(tronqué)` |
| T3 C-C3 | FAIT | `f38ca46` | 104/104 | pré-découpage 16 384 → 4 096 + drapeau ; smoke T19 |
| T4 C-C4 | FAIT | `36baf0f` | 105/105 | `/v1/models.created` stable |
| T5 C-A5 | FAIT | `38a8ef1` | 106/106 | Retry-After ColBERT ≥ 10 (avant : 7) |
| T6 C-A6 | FAIT | `f4895d5` | 108/108 | résultat n−1 → `engine result size mismatch` |
| T7 C-A4 | FAIT | `9272fb4` | 109/109 | course close/submit 500× : OK ×3 |
| T8 C-H3 | FAIT | `46484ba` | 109/109 | 5 sites `LOG.errorf(e, …)` |
| T9 C-I3 | FAIT | `312274f` | 110/110 | rss-refresh ≥ 1 ; waitFor 30 s |
| T10 C-D4 | FAIT | `b112cd7` | 110/110 | MCP 2.1.0 → 2.1.1 |
| T11 C-J2 | FAIT | `e2d1ffd` | 110/110 | timeouts 45/45/45/120 min |
| T12 C-J3 | FAIT | `a6f81db` | 110/110 | URL Documentation systemd |
| T13 C-A2 | FAIT | `a8e00e6` | 111/111 | close() attend le lot ; shutdown.timeout=90s |
| T14 C-A1/A3 | FAIT | `ac54c45` | 114/114 | texte mort compté ; admission atomique ; vidange ⇒ 0 |
| T15 C-G1 | FAIT | `326a41c` | 124/124 | 10 tests MCP QuarkusTest |
| T16 C-J1 | FAIT | `6aa5b56` | 124/124 | 3 locations exemptées + pas CI |
| T17 C-I1 | FAIT | — | 124/124 | 74 familles, 0 doublon, `jvm_gc_pause_seconds` absent → rien à corriger |
| T18 C-B1 | FAIT | — | 124/124 | réf : repos 4,45 Go / après 64×512 8,69 Go / cold 152-157 s ; réduit : 1,24 / 4,45 / 8,7-10,7 s |
| T19 smoke | FAIT | — | 124/124 | **44/44 PASS** (api 30 + mcp 14) |
| T20 C-D1 | FAIT | — | 124/124 | rerank 55,8-59,6 s ; témoin ×196,6 c=1, timeouts c≥5 ; sémaphore inefficace |
| T21 S1 | FAIT | — | 124/124 | 184,9-216,9 ms vs 133,7-153,9 (13/12) ; contrôle même jour 193,0-200,8 → parité |
| T22 | FAIT | — | 125/125 HEAD `a5f324a` | clôture + décisions Q1/Q2/Q6 + push |
| **Q1** | FAIT | `9264a00` | 125/125 | C-C2 rejet des scalaires (option a) |
| **Q2** | FAIT | `a5f324a` | 125/125 | warmup réduit + README (mémoire/cold start/S1/rerank) ; mesure Q2 `flash/data/Q2-reduced-warmup*/` |

## Commits (22, depuis `29d8079`), poussés le 2026-12-14 17:10
`9f40246` T1 · `ad55711` T2 · `f38ca46` T3 · `36baf0f` T4 · `38a8ef1` T5 · `f4895d5` T6 ·
`9272fb4` T7 · `46484ba` T8 · `312274f` T9 · `b112cd7` T10 · `e2d1ffd` T11 · `a6f81db` T12 ·
`a8e00e6` T13 · `ac54c45` T14 · `326a41c` T15 · `6aa5b56` T16 · `349ca53` Q8 · `266b635` Q3 ·
`8dd4cd4` Q4 · `d9c582e` Q8b · `9264a00` Q1 · `a5f324a` Q2.

## Pushs / tags / releases / CI
- **Push fait** : `origin/main` = `a5f324a` (22 commits). **Aucun tag, aucune release.**
- CI `build` (run 49331328983, head `a5f324a`) : `build-test` ✅, `build-gpu` ✅,
  `nginx-e2e` ✅ (nouveau pas « sondes exemptées sous flood » : succès), `release` skipped
  (pas de tag). **La preuve end-to-end T16 est acquise en CI.**
- **v0.2.2 reste l'artefact de lancement du 22/12** ; v0.2.3 envisagée après le lancement
  (décision Thomas / Pro n°3).

## Mesure Q2 complémentaire (2026-12-14, `flash/data/Q2-reduced-warmup*/`)
- `run1` : cold start 11,73 s ; dense court #1 785,2 ms puis 393,9 → 287,7 → 260,9 → 225,0 ;
  sparse #1 204,7 ; colbert #1 351,7 ; S1 p50 204,1 / 209,4 / 210,5 ms (p99 532 / 1305 / 1266 ms
  — bruit machine : Docker Desktop + navigateurs actifs).
- `run2` : cold start 8,03 s ; dense court #1 520,1 ms puis 192,6 → 175,6 → 169,1 → 190,1 ;
  sparse #1 209,2 ; colbert #1 215,8 ; S1 p50 148,8 / 183,8 / 188,6 ms (p99 273 / 320 / 353 ms).
- Conclusion : premier appel court = surcoût unique ~0,3-0,5 s, aucun mur ; S1 dans la plage
  du jour (T21 184,9-216,9 ; baseline même jour 193,0-200,8).

## Points ouverts (pour Thomas / Pro n°3)
1. **Pro n°3 (contre-expertise)** : lire `flash/ETAT.md` + `flash/04-execution-log.md` +
   `flash/data/` ; vérifier « échouait avant / passe après » ; GO/NO-GO.
2. **v0.2.3** : à décider après le lancement (ou avant le gel 21/12 si les matériaux de
   lancement/README_ZH sont mis à jour par leur propriétaire).
3. **Rerank** : correctif réel (worker/file dédié ou rejet si file occupée) à planifier
   après lancement ; ne pas committer le sémaphore seul.
4. `README_ZH.md` (do-not-touch) : encore « hf-mirror prévu v0.2.2 » (périmé) et chiffres
   mémoire/cold start du 13/12 (à mettre à jour par la session ZH).
5. Observation hors plan : clé `quarkus.micrometer.binder.jvm.enabled` non reconnue par
   Quarkus 3.40 (ligne sans effet, binders JVM par défaut présents).

## Reprise / preuves
- Journal détaillé : `flash/04-execution-log.md`.
- Données brutes : `flash/data/` (`baseline.txt`, `T17/`…`T21/`, `T18-synthese.json`,
  `Q1-*`, `Q2-*`, `T22-final-package.log`, `Q2-package.log` …).
- Scripts : `flash/scripts/` (t17-metrics.ps1, t18-memory.ps1 + t18-request.mjs,
  t19-smoke.ps1 + smoke-t19.mjs, t20-rerank.ps1 + t20-rerank.mjs, t21-s1.ps1,
  q2-first-requests.ps1 + q2-first-requests.mjs, t17-fetch.mjs).
- Convention : `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <script>`.
