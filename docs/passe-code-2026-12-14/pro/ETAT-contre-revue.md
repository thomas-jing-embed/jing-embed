# ETAT-contre-revue — Contre-revue finale de la passe code 2026-12-14 (session lead)

**Auteur :** lead (contre-revue finale, 2026-12-15). **Règles :** lecture seule + 2 fichiers
(`06-contre-revue-finale.md`, ce fichier) + dossier de preuves `../contre-revue/` ; aucun commit,
aucun push, aucun tag, aucune release ; `pro/00-05`, `pro/ETAT.md`, `flash/**`, `passe-nuit/**`,
`passe-jour/**` intacts.

## Statut
TERMINÉE (2026-12-15 14h21 → 14h45, reprise possible via ce fichier).

## Fait
1. Goal persistant créé (plafond 30 rounds) et suivi.
2. Lecture obligatoire complète : `pro/00, 01, 02, 03, 05, ETAT` ; `flash/ETAT`,
   `flash/04-execution-log.md` ; `gates-14-12.md` ; `question-date-14-12.md` (critères C1-C6).
3. Les 22 commits (`29d8079..a5f324a`) relus UN PAR UN (diff complet) : périmètre = 23 fichiers
   attendus ; pom limité à `mcp.version` 2.1.0→2.1.1 ; aucun secret (scan) ; aucun fichier
   d'autre session ; `pro/` et `flash/` jamais commités (non suivis).
4. Chaque P1/P2 vérifié : correctif + test discriminant (logs rouge/vert relus) + mesure.
   Aucun P1/P2 abandonné silencieusement (C-D1 → Q6 documenté, C-I1 → mesuré sans doublon).
5. Mesures brutes relues : T18-synthese.json, T19 (44/44 + `truncated=true` réel), T20
   (nosemaphore + semaphore2), T21 + T21-baseline + Q2-reduced-warmup meta.json — chiffres de
   `flash/ETAT.md` conformes aux JSON.
6. Vérification indépendante :
   - `mvn package` local (`.m2repo`) sur `a5f324a` : **BUILD SUCCESS, 125/125**, 1 min 45
     (log `pro-contre-revue-mvn.log`).
   - Mesure de contrôle (verrou `.bench-lock`, serveur int8 port 8858, kill de MON PID, verrou
     libéré, port libre) : **cold start 8,64 s ; repos private 1 252 Mo ; 1er appel dense court
     242 ms puis 166 ms** (`contre-revue/controle-coldstart.json`).
   - CI run 49331328983 : headSha = `a5f324a` ✓ ; build-test (125/125 dans le log), build-gpu,
     nginx-e2e (pas « Sondes exemptées » vert), release skipped (pas de tag).
7. Tests : aucun `@Disabled`/`@Ignore`/tag flaky ; T5/T7/T13 verts ×3 runs (logs relus) ;
   MCP = 10 tests JSON-RPC réels sur `/mcp` (pas de mock).
8. Cohérence publique vérifiée : About/topics remplis ; v0.2.2 = Latest 12/12 assets, corps
   daté 13/12 **sans** les 22 commits ; README EN (main) honnête et réconcilié ; README_ZH
   périmé (hf-mirror « prévu v0.2.2 » = décision inverse désormais ; mémoire 1,1-1,3 Go) ;
   aucun tag v0.2.3 (local + distant) ; preuves 13/12 intactes (dernier commit = `29d8079`).
9. Verdict rédigé dans `06-contre-revue-finale.md` : **GO AVEC RÉSERVES pour le 22/12 sur
   v0.2.3** (recommandation), NO-GO sur v0.2.2 inchangé.

## Reste
1. Décision Thomas : v0.2.3 (recommandé) vs v0.2.2 (conditions dans `06`).
2. Avant le gel 21/12 : voir liste « Actions avant le 21/12 » dans `06`.

## Prochaine action
Lire `06-contre-revue-finale.md`, trancher v0.2.2/v0.2.3, lancer les actions pré-gel.

## Après le verdict — exécution v0.2.3 (2026-12-15, décision Thomas « allons-y »)
- Release notes v0.2.3 EN/ZH : `docs/passe-code-2026-12-14/release-notes-v023.md` (committé `eeffe08`).
- Commits main poussés : `eeffe08` (dossier de preuves + contre-revue + notes), `0a42a2f`
  (backoff Maven 8 tentatives), `53b3d9c` (miroir GCS Central en CI), `d48f5e7` (miroir via
  drapeau `-s` — l'input `maven-settings` n'existe pas dans le setup-java épinglé).
- Tag v0.2.3 (annoté) → finalement pointé sur `53b3d9c` (release.yml avec backoff ; le miroir
  via `-s` est sur main pour les tags FUTURS, pas dans le tag v0.2.3).
- CI tag (run 49603570064) : build-test ✅, build-gpu ✅, nginx-e2e ✅, release windows-x64 ✅,
  release linux-x64 ✅, **release macos-arm64 ANNULÉE par GitHub** (saturation soirée, piège
  connu) → release publiée avec 8/12 assets, corps vide.
- Reste (2 actions UI de Thomas, mon jeton gh = thomaslabege sans droits d'écriture) :
  1. Actions → run 49603570064 → « Re-run failed jobs » (jambe macOS seule ; au creux ~04h UTC si re-annulation).
  2. Éditer la release v0.2.3 : coller `docs/passe-code-2026-12-14/release-notes-v023.md` comme corps (EN/ZH).
- État au 2026-12-16 10h15 : **corps v0.2.3 posé ✅ (10 329 car., EN/ZH)** ; Latest = v0.2.3 ✅ ;
  jambe macOS ANNULÉE 2× (15/12 soir + 16/12 matin, saturation runners macos-15) → 8/12 assets ;
  stratégie = relances patientes de Thomas aux créneaux calmes (12/12 exigé avant le gel 21/12, critère C2).
- **CLÔTURE ✅ (2026-12-19 12h10 Paris)** : après 21 annulations par pénurie de runners macos-15
  (15/12 soir → 19/12 midi, GitHub « not acquired by Runner of type hosted », aucune panne
  déclarée), la jambe macOS a finalement réussi (job 155759668912) : **release v0.2.3 complète
  12/12 assets** (3 app-images + 3 fat-jars + 6 .sha256), Latest = v0.2.3, corps EN/ZH posé,
  tag `53b3d9c` = code `a5f324a` + preuves + notes, CI verte. Rappel programmé supprimé.
  Reste avant le gel 21/12 : mise à jour README_ZH par sa session (hf-mirror refusé, mémoire
  1,24 Go/4,45 Go, cold start) — lignes 42-46 et 250-251 toujours périmées au 19/12.
- Ensuite (moi) : vérifier 12/12 assets + badge Latest + corps posé ; E6 reporté (impossible en
  SIGTERM réel sur Windows — réserve honnête déjà écrite dans les notes) ; README_ZH : la
  session ZH l'a déjà modifié (94 lignes dans le working tree, non committé par moi).
- Commits main complémentaires : `16d2e91` (état d'exécution).
