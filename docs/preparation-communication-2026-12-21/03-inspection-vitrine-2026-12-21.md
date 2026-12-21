# 03 — Inspection vitrine (état public du repo au 2026-12-21)

- **Auteur** : agent inspection (fil Champion)
- **Date** : 2026-12-21
- **Objet** : livrable 3 de la préparation de communication — l'état PUBLIC (= `git show 7580c94:<fichier>`) distingué de l'état working tree (= disque, travail non poussé des autres sessions), pour répondre à : « l'état public est-il prêt pour une communication EN + Chine au 2026-12-21 ? Sinon, quelles conditions bloquent ? »
- **Méthode** : lecture locale (read/grep), git via pwsh (`git show 7580c94:<fichier>`, `git ls-tree`, `git ls-remote`, `git log`, `git diff origin/main`), API GitHub publique via web_fetch (releases). Aucun build, aucun serveur, aucune modification d'autre fichier, aucun commit/push.

## 0. État git constaté

| Fait | Valeur constatée |
|---|---|
| `main` (HEAD) | `7580c94` (« verif6: addendum rapport final — fusion + push executés sur GO Thomas (2026-12-21 ~10:45) ») |
| `origin/main` (`git ls-remote`) | `7580c943678778c8030c47f1b99a40576e670cfd` — **identique à main, tout est poussé** |
| CI | verte (run 51 — contexte fourni par le lead, non re-vérifié ici) |
| Tag `v0.2.3` | → commit `53b3d9c5f4d31c15fabb77e78c02202406b3901f`, **ancêtre de 7580c94** (20 commits d'écart : `git rev-list --count v0.2.3..7580c94` = 20) |
| Working tree | 3 fichiers modifiés NON poussés (donc invisibles publiquement) : `README_ZH.md` (+97/−43, session ZH), `docs/LANCEMENT-CHINE.md` (+43/−14, session stratégie), `docs/STRATEGIE.md` (+1/−2, session stratégie). Plusieurs fichiers untracked sans lien public (cursus, formation-maths, .work-rerank, etc. — hors vitrine). |

## 1. Tableau de synthèse

| # | Item | État public (7580c94) | État working tree | Verdict | Preuve |
|---|---|---|---|---|---|
| A1 | Roadmap EN : entrée v0.2.3 (2026-12-15) | ✔ présente | = public | **OK** | « ## Roadmap (honest status) » + « **v0.2.3 — shipped (2026-12-15).** Fast start … 125/125 tests » ; entrée v0.2.2 (2026-12-13) au-dessus |
| A2 | FAQ VPN EN honnête (int8 = HF-only → VPN ; fp32 ModelScope sans VPN) | ✔ | = public | **OK** | « **Does it work without a VPN?** It depends on the model. The default **int8** model … is hosted on HuggingFace only (verified 2026-12-07) — in mainland China it requires a VPN (community mirrors such as `hf-mirror.com` are not accepted …). The official **fp32** model via the ModelScope (魔搭社区) mirror needs **no VPN** … proven locally on 2026-12-12 (not yet tested from a mainland network …) » |
| A3 | Section Download EN avec URL GitHub Releases | ✔ | = public | **OK** | « ## Download — **GitHub Releases** (app-images Windows x64 / macOS arm64 / Linux x64 + fat-jars — 12 assets, each with its `.sha256`): <https://github.com/thomas-jing-embed/jing-embed/releases> » |
| A4 | Exemple Chine EN : SHA 40 hex + 4 empreintes `EXPECTED_SHA256` (pas de SHA court, pas d'`ALLOW_UNPINNED`) | ✔ | = public | **OK** | `JINGEMBED_MODEL_REVISION='e44369c5623cc146f016da906583db4ee0e3488d' # full 40-hex SHA, proven 2026-12-12` + `JINGEMBED_MODEL_EXPECTED_SHA256=` 4×64hex ; grep : **aucun** `e44369c5'` court, **aucun** `ALLOW_UNPINNED=true` (la propriété n'apparaît que dans la table de config, valeur `false`, « escape hatch (discouraged) ») |
| A5 | `jpackage --app-version 0.2.3` | ✔ | = public | **OK** | « jpackage --type app-image --name jing-embed --app-version 0.2.3 \ » + note « official releases are built by CI from the `v*` tag » |
| A6 | Liens markdown relatifs EN | ✔ 14 liens, tous résolvent (détail §2) | = public | **OK** | `git ls-tree`/`cat-file` sur 7580c94, liste §2 |
| B | 404-sur-clone (5 docs publiques) | ✔ **aucun 404** ; les 2 404 historiques sont committés (nginx-expose.conf + docs/passe-lancement/, commit `6dca282`) | ✔ les références ajoutées en working tree pointent vers des fichiers committés | **OK** | §3 |
| C | README_ZH — corrections Z1-Z16 | ❌ **0/16 appliquées** (pire : statut « MVP 开发中 », SHA court + `ALLOW_UNPINNED='true'` dans l'exemple Chine) | ❌ **0/16 appliquées** | **BLOQUANT (Chine)** | §4 |
| D | LANCEMENT-CHINE — LC1-LC6 | LC1/LC2 soldés au niveau 404 (cibles committées) ; LC3 absent ; LC4/LC5/LC6 non corrigés | LC1/LC2 soldés ; LC3/LC4/LC5/LC6 non corrigés | **à corriger** (bloquant secondaire Chine) | §5 |
| E | Release v0.2.3 (GitHub) | ✔ latest, non-draft, non-prerelease, 12/12 assets (avec .sha256), une seule entrée, id stable | — | **conforme** (note assets macOS) | §6 |
| F | État public global | ✔ origin/main == 7580c94 ; ✔ les modifs working tree ne sont PAS sur origin | — | **OK** | §7 |

## 2. A6 — Liens markdown du README EN public (7580c94)

14 liens relatifs uniques, chacun vérifié présent dans le tree 7580c94 (`git cat-file -e` / `git ls-tree`) :

| Lien | Verdict |
|---|---|
| LICENSE | ✔ committé |
| docs/POSITIONNEMENT.md | ✔ committé |
| docs/LANCEMENT-CHINE.md | ✔ committé |
| docs/deploy/nginx.conf | ✔ committé |
| docs/deploy/jing-embed.service | ✔ committé |
| docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md | ✔ committé |
| docs/recette-hybride.md | ✔ committé |
| docs/STRATEGIE.md | ✔ committé |
| scripts/hybrid.mjs | ✔ committé |
| README_ZH.md | ✔ committé |
| CONTRIBUTING.md | ✔ committé |
| THIRD-PARTY-NOTICES.md | ✔ committé |
| .github/workflows/release.yml | ✔ committé |
| Ancres `#configuration`, `#jvm-flags-measured`, `#license` | ✔ titres « ## Configuration », « ### JVM flags (measured) », « ## License » présents |

Mentions en backticks (pas des liens markdown, donc pas de 404 possible) : `scripts/bench.js` et `docs/verification-6-axes-2026-12-20/08-rapport-mesures.md` — les deux fichiers sont **committés** dans 7580c94 (cat-file OK). La mission demandait aussi `docs/deploy/nginx-expose.conf`, `docs/passe-lancement/` (dossier) : committés dans 7580c94 (voir §3).

**Verdict A6 : OK — aucun lien mort dans le README EN public.**

## 3. B — 404-sur-clone (liens des docs publiques)

Cibles vérifiées dans le tree 7580c94 (`git ls-tree` / `git cat-file -e`) :

| Doc | Liens relatifs | Cible dans 7580c94 ? |
|---|---|---|
| README.md (public) | 14 liens (liste §2) | ✔ tous OK |
| README_ZH.md (public) | LICENSE, docs/POSITIONNEMENT.md, docs/deploy/nginx.conf, CONTRIBUTING.md, THIRD-PARTY-NOTICES.md (+ ancres 配置/许可证) | ✔ tous OK |
| docs/POSITIONNEMENT.md (public) | docs/LANCEMENT-CHINE.md, docs/recette-hybride.md, scripts/hybrid.mjs | ✔ tous OK |
| docs/recette-hybride.md (public) | 0 lien relatif | — |
| docs/LANCEMENT-CHINE.md (public) | 0 lien relatif | — |

**404 historiques — VÉRIFIÉS SOLDÉS dans 7580c94 :**
- `docs/deploy/nginx-expose.conf` : **committé** dans 7580c94 (`git cat-file -e` OK ; introduit par `6dca282` « verif6-docs: corrections documentaires P1 » — la branche docs fusionnée, comme annoncé).
- `docs/passe-lancement/` : **committé** dans 7580c94 (`git ls-tree` : `article-oschina.md`, `checklist-thomas-samedi-12-12.md`, `dossier-int8-modelscope/` (tree), `gates-14-12.md`, `hellogithub.md`, `issue-recrutement-testeurs-chinois.md`, `pitch-honnete.md`).

Working tree (non poussé) : les références ajoutées par la session stratégie (LANCEMENT-CHINE : `nginx-expose.conf`, `dossier-int8-modelscope/`, `hellogithub.md`, `issue-recrutement-testeurs-chinois.md` ; STRATEGIE L131 : `nginx-expose.conf`) pointent toutes vers des fichiers/dossiers committés → **aucun nouveau 404** même après fusion de ces modifs.

**Verdict B : OK — aucun 404-sur-clone dans l'état public ni dans les modifs working tree en cours.**

## 4. C — README_ZH : corrections Z1-Z16 (source : 04-axe-design.md §2.2)

**Résultat : 0/16 appliquées dans l'état public (7580c94), 0/16 appliquées dans le working tree.** Le working tree contient des améliorations ANTÉRIEURES au rapport 04 (ajout de la section « 中国大陆快速配置 » avec SHA complet + 4 empreintes, statut passé de « MVP 开发中 » à « v0.2.1 已发布 »), mais aucune des 16 corrections du 20/12. L'état public est encore plus en retard que le working tree.

| # | Correction attendue (résumé) | État public 7580c94 | État working tree | Verdict |
|---|---|---|---|---|
| Z1 | Statut « v0.2.3 已发布, dense+sparse+ColBERT livrés » | ❌ « **状态：MVP 开发中。** » | ❌ « v0.2.1 已发布（2026-12-09）… v0.2.1 只服务稠密向量… 不是已交付功能 » (L9-12) | **BLOQUANT** — la page publique chinoise annonce un produit non publié / dense-only |
| Z2 | hf-mirror refusé (int8 = HF + VPN), pas « prévu v0.2.2 » | ❌ bloc hf-mirror absent du public (pas de section Chine) | ❌ « …计划在 v0.2.2 加入 » (L45) — **phrase introduite par la session ZH, contraire à la décision du 14/12 (refusé)** | **BLOQUANT** — ne jamais pousser cette phrase telle quelle |
| Z3 | Mémoire 1,24 / 4,45 / 8,69-9,11 GB | ❌ « 冷启动约 1.1 GB，满载 64 条批量约 1.3 GB » (2026-11-30) | ❌ idem (L250-251) + « 负载下 RSS 稳定在约 1.27 GB » (L305) | **BLOQUANT** — chiffres réfutés par T18 |
| Z4 | Roadmap réécrite (livrés datés, rerank expérimental, pas de dates futures) | ❌ « v0.2——现在。仅稠密向量 » + « 稀疏向量与 ColBERT——仅内部存在，尚未开放 API » | ❌ v0.3 (2027-01) / v0.4 (2027-02) / v0.5 (2027-03) « 目标 » + « 今天（v0.2.1）REST 和 MCP 接口都不对外提供稀疏或 ColBERT 向量 » (L387-412) | **BLOQUANT** — la page publique annonce comme futur ce qui est livré depuis le 13/12 |
| Z5 | 5 outils MCP | ❌ « 工具：`embed`、`similarity` » | ❌ idem (L264) | à corriger (🟠) |
| Z6 | Paragraphe `encoding_format` + troncature | ❌ absent | ❌ absent (seule occurrence : roadmap v0.3, L395) | **BLOQUANT** — fonctionnalité phare absente |
| Z7 | TEI mesuré (186-202 ms) | ❌ « TEI 1.10.x \| 未实测（本地沙箱阻止 Docker/WSL2…） » | ❌ idem (L347) + « TEI 待测 » (L355) | **BLOQUANT** — contredit le README EN (« fastest of the 5 measured servers », TEI inclus) |
| Z8 | Cold start 8,0-11,7 s | ❌ absent | ❌ absent | à corriger (🟠) |
| Z9 | Section drain (SIGTERM, 90 s) | ❌ absente | ❌ absente | à corriger (🟠) |
| Z10 | Section coût rerank MCP (55,8-59,6 s) | ❌ absente | ❌ absente | à corriger (🟠) |
| Z11 | Preuve Chine : « prouvé localement 2026-12-12 » | ❌ « 中国大陆首次使用需一次 ModelScope 镜像配置 » sans preuve | ❌ « 权重存在性经 API 验证，尚未在境内网络实测 » (L19, L62, L434) — sans la preuve locale 2026-12-12 | à corriger (🟠 sous-état) |
| Z12 | FAQ VPN nuancée (int8 → VPN) | ❌ « 可以：配置 ModelScope… » sans nuance int8 | ❌ idem (L431-433) | **BLOQUANT** — fausse promesse « no VPN » sur le chemin par défaut |
| Z13 | `--enable-native-access=ALL-UNNAMED` sur les 2 blocs ZH | ❌ absent des deux blocs | ❌ absent (jpackage L174-180 ; from-source L242-244) | à corriger (🟠 divergence EN/ZH) |
| Z14 | `--app-version 0.2.3` | ❌ « 0.2.0 » | ❌ « 0.2.0 » (L174) | à corriger (🟠) |
| Z15 | Commentaire backtick sorti du bloc bash | ❌ présent dans le bloc | ❌ « --win-console \`# 仅 Windows：让服务日志可见\` » (L176) | à corriger (🟡) |
| Z16 | « ×3.8 idle » réconcilié | ❌ « 私有提交峰值 4.43 GB（×3.8 空闲） » | ❌ idem (L323-324) | à corriger (🟡) |

Vérifications par chaînes clés (working tree, fichier lu intégralement) : `v0.2.3 已发布` absent · `仅托管在 HuggingFace` présent seulement dans la note L155-156 (sans la conséquence VPN dans la FAQ) · `8.0-11.7` absent · `5 个工具` absent (L264 dit 2 outils) · `186-202` absent · `encoding_format` absent hors roadmap · `enable-native-access` absent · `1.24 GB` / `4.45 GB` / `8.69` absents · `RESULTAT-2026-12-12` absent.

**VERDICT C : BLOQUANT pour la communication Chine — tant que la session ZH n'a pas appliqué Z1-Z16 PUIS fusionné/poussé, l'état public chinois reste faux et contradictoire avec le README EN. C'est dit noir sur blanc : la communication Chine est BLOQUÉE dans l'état public actuel (7580c94).**

## 5. D — LANCEMENT-CHINE : corrections LC1-LC6 (source : 04-axe-design.md §2.5)

| # | Correction attendue | État public 7580c94 | État working tree | Verdict |
|---|---|---|---|---|
| LC1 | Lien nginx-expose.conf (404) soldé | ✔ n/a dans le texte public (aucune référence) ; le fichier est committé (`6dca282`) → 404 impossible | ✔ référence texte « docs/deploy/nginx-expose.conf, 2026-12-11 » (L20) → cible committée → pas de 404 | **Soldé** (nuance : « validation CI PAS encore câblée — gate maintenue » reste, honnête) |
| LC2 | Liens docs/passe-lancement/ (404) soldés | ✔ n/a dans le texte public ; dossier committé → 404 impossible | ✔ 3 références (L36-37 `dossier-int8-modelscope/`, L46 `hellogithub.md`, L69 `issue-recrutement-testeurs-chinois.md`) → toutes committées → pas de 404 | **Soldés** |
| LC3 | hf-mirror « prévu v0.2.2 » → refusé | ✔ n/a (le public ne mentionne pas hf-mirror) | ❌ « …n'est PAS supportée par le binaire v0.2.1 — documentée « 未上线 » au README_ZH, **prévue en v0.2.2** » (L34-35) | **Non corrigé** (🟠) |
| LC4 | En-tête re-daté (lancement reporté, porte 6 axes) | ❌ « checklist v0.2 (révisée 2026-12-07) » + « **Jour J fixé … lundi 2026-12-14.** » — date passée, aucun re-datage | ❌ identique (L1, L3-4) | **Non corrigé** (🟠 — plan « mort » affiché publiquement, et lié depuis le README EN L484) |
| LC5 | Tests 125/125 (v0.2.3) puis 131/131 (main) | ❌ « Tests \| 48/48 (2026-12-08 — REST, batch…) » | ❌ « Tests \| 85/85 (v0.2.1, 2026-12-09) — 48/48 était l'état v0.2.0 » (L83) | **Non corrigé** (🟠 — amélioré à 85/85 par la session, mais toujours 2 versions en retard) |
| LC6 | Chiffres v0.2.1 → warmup 8,0-11,7 s + mémoire 1,24 GB ajoutés | ❌ tableau sans warmup ni mémoire | ❌ idem (L76-83) | **Non corrigé** (🟠) |

**Verdict D : LC1/LC2 soldés (le problème 404 est réglé par les commits docs). LC3-LC6 restent à appliquer par la session stratégie puis à fusionner/pousser — à corriger avant communication Chine.**

## 6. E — Release v0.2.3 (API GitHub publique, 2026-12-21)

| Point | Constat | Verdict |
|---|---|---|
| « latest » ? | `GET /releases/latest` → release `id 483627228`, `tag_name: v0.2.3`, `target_commitish: main` | ✔ **v0.2.3 est latest** |
| draft / prerelease | `draft: false`, `prerelease: false` | ✔ |
| Date de publication | `published_at: 2026-12-15T17:35:00Z` (created_at 17:31:36Z) | ✔ 2026-12-15, 18:35 heure de Paris |
| Assets | 12 assets : 3 app-images (windows-x64, macos-arm64, linux-x64) + 3 fat-jars (jar-windows-x64, jar-macos-arm64, jar-linux-x64), **chacun avec son `.sha256`** (6 sommes) | ✔ 12/12 avec .sha256 |
| Une seule entrée v0.2.3 ? | liste `/releases` : `v0.2.3`, `v0.2.2` (publiée 2026-12-12T23:26:15Z = 13/12 00:26 Paris, cohérent avec « shipped 2026-12-13 »), `v0.2.1`, `v0.2.0` — **1 seule occurrence du tag v0.2.3** | ✔ une seule entrée, id stable 483627228 |
| Republication du binaire ? | les 8 assets Windows/Linux ont `created_at` 2026-12-15 et n'ont pas bougé ; **les 4 assets macOS ont `created_at` 2026-12-19T11:09:53Z** (`updated_at` de la release = 2026-12-19T11:10:01Z) : complément tardif d'assets (app-image + jar macOS + leurs .sha256), pas une nouvelle release ni une republication des binaires Win/Linux | ✔ conforme, avec la note macOS du 19/12 à connaître |
| Tag ancêtre de main ? | tag `v0.2.3` → `53b3d9c5…`, `git merge-base --is-ancestor v0.2.3 7580c94` = **oui** (20 commits d'écart) | ✔ le binaire publié est bien un ancêtre du main courant (les correctifs post-gel vivent dans la prochaine release — le README EN public le documente, « Note (published v0.2.3 vs `main`) ») |
| Body de la release | honnête : E6 « not executed », rerank pire cas 55,8-59,6 s, logs FR, README_ZH « may lag behind » | ✔ conforme à la ligne « mesure d'abord » |

**Verdict E : release v0.2.3 CONFORME.**

## 7. F — État public global

| Point | Constat | Verdict |
|---|---|---|
| origin/main == 7580c94 ? | `git ls-remote origin main` = `7580c943678778c8030c47f1b99a40576e670cfd` (= 7580c94) | ✔ |
| Les modifs working tree ne sont PAS sur origin ? | `git diff origin/main -- README_ZH.md docs/LANCEMENT-CHINE.md docs/STRATEGIE.md` = 97 insertions / 43 suppressions (non vide) → les 3 fichiers modifiés ne sont pas dans origin/main | ✔ confirmé : rien du travail ZH/stratégie n'est visible publiquement |

## 8. VERDICT GLOBAL (2026-12-21)

🔴 **À signaler au lead / Thomas en tête :**
1. **La page publique chinoise actuelle (README_ZH.md @7580c94) est fausse et dangereuse** : statut « MVP 开发中 » alors que v0.2.3 est publiée depuis le 15/12 ; exemple Chine avec **SHA court `e44369c5`** et **`JINGEMBED_MODEL_ALLOW_UNPINNED='true'`** (le chemin non testé, SHA court refusé par le binaire) ; TEI « 未实测 » ; mémoire « 1,1/1,3 GB » réfutée ; roadmap « 稀疏/ColBERT 仅内部存在 ». Tout contredit le README EN et la release v0.2.3.
2. **Le working tree de la session ZH contient une phrase à ne JAMAIS pousser en l'état** : « hf-mirror.com … 计划在 v0.2.2 加入 » (Z2) — la décision du 14/12 est l'inverse (refusé, allowlist `huggingface.co`/`modelscope.cn` uniquement).
3. **LANCEMENT-CHINE public = plan « mort » affiché et lié depuis le README EN** : « Jour J fixé … lundi 2026-12-14 » (date passée, lancement reporté) et « Tests 48/48 » — un lecteur peut exécuter des étapes périmées (poster le 14/12, recruter un testeur…).

**Verdicts :**
- **État public prêt pour communication EN : OUI.** README EN conforme sur les 6 points A (roadmap v0.2.3, FAQ VPN honnête, section Download, exemple Chine SHA-40 + 4 empreintes, app-version 0.2.3, 0 lien mort), aucun 404-sur-clone, release v0.2.3 conforme. Réserve mineure avant jour J : corriger LC4/LC5 dans LANCEMENT-CHINE (doc FR pointé depuis le README EN). **Rappel : la porte GO Thomas reste fermée (refus du 21/12 « pas encore ») — cette conclusion technique ne vaut pas GO.**
- **Communication Chine : BLOQUÉE.** Conditions de déblocage : (1) session ZH applique Z1-Z16 (0/16 à ce jour, ni working tree ni public) puis fusionne et pousse ; (2) session stratégie applique LC3-LC6 (LC1/LC2 déjà soldés) puis fusionne et pousse ; (3) nouvelle inspection vitrine après push. Tant que Z1-Z16 ne sont pas dans l'état public, la communication Chine est bloquée — noir sur blanc.
- **Release v0.2.3 : conforme.** Latest, non-draft, non-prerelease, publiée 2026-12-15 17:35 UTC, 12/12 assets avec .sha256, une seule entrée (id 483627228), tag ancêtre de main ; note : 4 assets macOS ajoutés le 19/12 (complément, pas de republication des binaires Win/Linux).
