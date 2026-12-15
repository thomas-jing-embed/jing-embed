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
