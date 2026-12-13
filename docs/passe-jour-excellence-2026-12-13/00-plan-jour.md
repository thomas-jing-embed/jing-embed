# 00 — Plan de la passe du 2026-12-13 (jour)

**Rédigé :** 2026-12-13 13:00 (Europe/Paris), session FLASH (mesure & production).
**Contexte :** v0.2.2 publiée (tag `2febb54`, 98/98, 12/12 assets, Latest, corps EN/ZH) ;
lancement public **décalé au 22/12** (décision Thomas) ; gel le **21/12 au soir**.
**Objectif du jour :** vérifier tous les axes, consolider le pack de lancement, mesurer les
preuves manquantes, corriger les affirmations publiques contredites — **sans régression**.
**Le frontend/GPT n'est pas dans le chemin critique** : génération déléguée hors DSH
(ChatGPT/GPT-6.3 Astra), intégration à la passe du 21. Pas d'installation Codex/DSH aujourd'hui.

## 1. Périmètre d'écriture

**Autorisé :** `README.md` (EN, committé) ; `docs/passe-jour-excellence-2026-12-13/` ;
`src/**` **uniquement** pour des correctifs testés (aucune nouvelle fonctionnalité) ;
GitHub (release, About, topics) via le compte propriétaire ; commits/push datés.
**Interdit :** `README_ZH.md`, `docs/STRATEGIE.md`, `docs/LANCEMENT-CHINE.md`,
`docs/passe-lancement/`, `docs/cursus/`, `docs/deploy/nginx-expose.conf`,
`docs/formation-maths/`, `docs/L-ASCENSION-JING-EMBED.docx` — fichiers non committés d'autres
sessions ; aucun secret en clair.

## 2. Déjà fait dans cette passe (2026-12-13)

- README EN : MCP 5 outils, `encoding_format` + `usage.truncated`, re-mesure v0.2.2 datée,
  chemin Chine 2026-12-12, plafonds par tête, Roadmap v0.2.2 « shipped » avec latences mesurées.
- GitHub About : description + website + 10 topics posés (vérifié API).
- Release v0.2.1 : note macOS obsolète retirée ; `Latest` toujours v0.2.2 (vérifié).
- TEI : conteneur relancé (chargement en cours) pour le re-run du même jour.

## 3. Priorités restantes

### P0 — preuves et honnêteté publique
1. **TEI même jour** (S1/S2/S3 ×3) une fois le conteneur sain ; si succès, ajouter la cellule
   TEI 2026-12-13 au comparatif README et la comparer à Jing 13/12 (même jour).
2. **MCP 3 nouveaux outils** : smoke réel `embed_sparse`, `similarity_sparse`, `rerank`
   (+ `embed`, `similarity`) sur le serveur v0.2.2 ; preuve des schémas et des bornes.
3. **Mémoire** : réconcilier 4,40 Go WS / 8,69 Go private (13/12) avec le « ~1,27 Go » du
   README — audit NMT/`jcmd`, puis corriger ou qualifier les phrases publiques. **Bloquant
   pour un README honnête.**
4. **Commit/push** du README + des rapports du jour (après tests et audit).

### P1 — contrôle et consolidation
5. **Uber-jar** : S1/S2/S3 ×3, mêmes flags, pour expliquer l'écart 12-09 vs 13-12.
6. **Vérification finale** : build 98/98, smoke v0.2.2, release 12/12, `hybrid.mjs --selftest`,
   grep secrets, cohérence README/release notes.
7. **Rapport du jour** + deltas mesurés vs concurrents (ce qui nous distingue : 3 têtes,
   MCP natif, Chine, un binaire, sécurité).

### P2 — non bloquant
8. Frontend : intégration si le HTML GPT-6.3 Astra arrive ; sinon à la passe du 21.
9. Dockerfile local, E4/E6/systemd : seulement si le temps le permet (VPS/Linux requis).
10. GPU : protocole prêt, exécution après accord de dépense — pas aujourd'hui.

## 4. Matrice de vérification (à remplir au fil de la journée)

| Axe | Élément | Statut | Preuve |
|---|---|---|---|
| Performance | matrice v0.2.2 S1/S2/S3 | ✅ 13/12 | `flash/data/dense-quarkus-app/` |
| Performance | têtes sparse/ColBERT | ✅ 13/12 | `flash/data/heads-quarkus-app/` |
| Performance | TEI même jour | ⏳ | `data/tei/` |
| Performance | uber-jar control | ⏳ | à venir |
| Scalabilité | mémoire / plafonds | ⏳ audit | à venir |
| Sécurité | 0 P1/P2 (rapport Pro) | ✅ statique | `pro/securite-agent.md` |
| Sécurité | grep secrets | ⏳ | à venir |
| Design | README EN v0.2.2 | ✅ patché | `README.md` |
| Design | About/topics + note macOS | ✅ | API GitHub |
| Fonctionnel | MCP 5 outils | ⏳ smoke | à venir |
| Production | release 12/12 + Latest | ✅ | API GitHub |

## 5. Définition de « journée réussie »

- TEI mesuré le 13/12 **ou** échec daté avec cause précise (pas de « inconnu »).
- MCP : 5 outils listés, 3 nouveaux appelés avec succès, bornes vérifiées.
- Mémoire : chiffre public unique, daté, méthode nommée — plus de « 1,27 Go » non qualifié.
- README sans affirmation fausse sur v0.2.2 ; commité et poussé.
- Build 98/98 et release 12/12 re-vérifiés.
- Rapport du jour + liste des « à vérifier » restants.
