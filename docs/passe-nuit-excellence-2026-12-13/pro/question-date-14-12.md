# Question de date — 14/12 maintenu vs nouvelle date ferme (critères objectifs)

> **Préparé par le lead (session Pro) la nuit du 12→13/12. Décision prise AU MATIN du
> 13/12 ou au plus tard lundi 14/12 08h30, sur l'état des critères ci-dessous — jamais sur
> une impression.** Règle : « on ne promet rien ; on mesure, on comble, on publie » et
> « le 14/12 prime toujours » (STRATEGIE). Une décision de report n'est acceptée que si
> elle nomme une NOUVELLE DATE FERME et la raison objective — jamais un « bientôt » flottant.

## 1. Les critères objectifs (binaires, vérifiables par API/git)

| # | Critère | Comment on le vérifie (au matin) | Bloquant ? |
|---|---|---|---|
| C1 | **v0.2.2 tagué + CI verte** (build + 98/98 tests AVANT/APRÈS le tag) | Actions GitHub, run vert sur le tag | **OUI** — c'est le livrable n°1 de la nuit |
| C2 | **Release v0.2.2 complète : 12/12 assets + badge « Latest »** | API `GET /repos/…/releases/latest` (piège macOS : les 4 assets macos-arm64 comptent) | **OUI** |
| C3 | **Aucun P1/P2 de sécurité non résolu** | rapport sécurité de cette nuit (§8) : aucun bloquant ; seuls des P3 (bump MCP 2.1.1, écho 400, rejet anticipé) | **OUI** (si un P1/P2 apparaît dans la contre-lecture Flash) |
| C4 | **Textes prêts** : release notes EN/ZH, patch README EN, pitch v2 EN/ZH, soumission HelloGitHub figée, checklist Thomas | fichiers `pro/` de cette session (faits, datés) | **OUI** |
| C5 | **Vitrine GitHub** : About rempli (description + topics) + note macOS v0.2.1 supprimée | page GitHub + corps de release (actions Thomas 2×2 min, lundi matin) | **OUI** (5 min de clics — ne pas lancer sans ça) |
| C6 | **Rapports Flash** (perf re-run Jing/TEI, latence des têtes, bornes mémoire) lus et contre-lus ; aucune contradiction bloquante | `flash/` + contre-lecture Pro (§2 de la synthèse) | **OUI pour la synthèse** ; non bloquant si un chiffre manque mais la réserve « à mesurer » est posée |

## 2. Ce qui ne bloque PAS (à dire explicitement pour éviter le faux dilemme)

- **Le test VPS Chine** (option A) : s'il est fait dimanche, il remplace « 尚未在境内网络实测 »
  par un fait daté ; s'il ne l'est pas, la formulation de repli existe déjà partout. **Jamais
  un motif de report.**
- **Les miroirs Gitee/GitCode** : non créés (téléphone +86 requis) et le plan du 13/12 tranche :
  « le lancement ne dépend pas des miroirs ». Les mentions miroir sont retirées des textes
  (soumission HelloGitHub figée). **Jamais un motif de report.**
- **La vidéo de démo** (champ optionnel HelloGitHub), **le compte V2EX** (éligibilité
  mi-janvier, plan B déjà écrit), **l'upload int8 ModelScope** (post-lancement), **le
  bêta-testeur chinois** (issue part le 14/12, test après).
- **La latence non mesurée des têtes sparse/colbert** et **la qualité hybride non
  benchmarkée** : elles sont PUBLIÉES comme limites honnêtes (release notes + README) — le
  produit se lance avec « servi, pas mesuré » écrit noir sur blanc, cohérent avec la règle
  « rien ne s'affirme sans mesure ».

## 3. Décision type (matin)

- **Si C1-C6 tiennent** → **14/12 maintenu.** Ordre du jour J : vérification release →
  About + note macOS (Thomas) → soumission HelloGitHub → posts OSChina/掘金 → réponses
  mandarin (créneau 2 semaines).
- **Si C1 ou C2 tombe** (tag cassé, assets incomplets) → **report à une nouvelle date
  ferme** (ex. 2026-12-15 ou 2026-12-16 selon le temps de réparation), annoncée telle
  quelle dans `decisions-pour-thomas-2026-12-13.md`, avec la raison exacte (run CI, asset
  manquant). La nuit sert précisément à ce que ça n'arrive pas.
- **Si un P1/P2 de sécurité apparaît à la contre-lecture** → report ferme + correctif
  d'abord ; un P3 ne reporte pas (backlog daté).
- **Si C5 seulement manque** (Thomas pas dispo le matin) → 14/12 maintenu MAIS le premier
  post attend les 4 clics (jamais de post avant About rempli).

## 4. Garde-fous de la décision (anti-dérive)

- Toute décision de report nomme : la date ferme, la cause, et le critère qui a failli.
- Personne ne « sent » la date : chaque critère est binaire et vérifiable.
- Le garde-fou monétisation reste hors débat (rien sans signaux — STRATEGIE §7, rappel
  dans le rapport fonctionnel/stratégie).

*Lead (session Pro), 2026-12-13. La décision elle-même sera consignée au matin dans
`docs/passe-nuit-excellence-2026-12-13/decisions-pour-thomas-2026-12-13.md` (créé par le
lead, après lecture des rapports Flash).*
