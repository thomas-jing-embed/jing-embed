# Checklist Thomas — samedi 2026-12-12 matin (~30 min, dans l'ordre, espacement anti-spam)

> Écrite par le lead (M3) le 2026-12-11 (nuit du 10 au 11 CET). **Règles de cette
> session, non négociables** : aucune publication avant le 14/12 (la création de
> comptes et les imports ne sont pas des publications) ; identité publique = « Thomas
> Jing » / compte `thomas-jing-embed` uniquement, jamais de lien nom réel ↔ projet ;
> mots de passe et tokens : jamais dans un chat — Proton Pass + papier
> (modèles `A-REMPLACER-*` ci-dessous) ; espacement ≥ 5 min entre les plateformes
> pour ne pas déclencher l'anti-spam (comptes neufs créés en rafale = drapeau rouge).
> Remplir le tableau récap en bas au fil de l'eau (dates + statuts).

| Horaire | Action | Durée | Réf pas-à-pas |
|---|---|---|---|
| 09:00 | **1. Gitee** — compte + import + miroir auto Pull | ~10 min | `docs/passe-excellence-2026-12-10/lancement/procedures-miroirs.md` §1.1-1.5 |
| — | pause (anti-spam) | 5 min | — |
| 09:15 | **2. ModelScope** — test de compte | ~5 min | ci-dessous |
| — | pause (anti-spam) | 5 min | — |
| 09:25 | **3. OSChina** — compte via OAuth GitHub | ~5 min | ci-dessous |
| — | pause (anti-spam) | 5 min | — |
| 09:35 | **4. HelloGitHub** — soumission | ~5 min | `docs/passe-lancement/hellogithub.md` §2 |
| 09:40 | **5. Extras (si le temps)** | 5-15 min | ci-dessous |

## 1. Gitee (~10 min)

1. `gitee.com` → 注册 : pseudo `thomas-jing-embed` (ou variante), e-mail dédié
   `thomas.jingembed@proton.me`, mot de passe `A-REMPLACER-GITEE-MDP` → Proton Pass.
   Confirmer l'e-mail (boîte Proton). 2FA si proposée (Google Authenticator, compte perso).
2. « + » → « 从 GitHub 导入仓库 » → OAuth avec le compte GitHub `thomas-jing-embed`
   → sélectionner `jing-embed` → créer. Vérifier que README_ZH s'affiche.
3. Miroir auto Pull : repo → 管理 → 仓库镜像管理 → 添加镜像, direction **Pull**,
   repo `thomas-jing-embed/jing-embed` ; coller un GitHub PAT (Settings →
   Developer settings → tokens : scopes `repo` + `admin:repo_hook`, nom `Gitee_Mirror`,
   valeur `A-REMPLACER-GITHUB-PAT` → Proton Pass), cocher 自动同步, 添加.
   ⚠ Si le menu n'existe pas à l'écran : plan B `git push --mirror` (§1.4 de la procédure).
4. ⚠ Les **binaires** (Gitee 发行版) ne sont PAS importés par le miroir : dépôt manuel
   des 3 app-images v0.2.1 — prévoir dimanche (ou samedi si 10 min de plus) ; sinon les
   posts du 14/12 gardent le lien GitHub Releases pour les binaires (dégradé acceptable,
   consigné dans la procédure §1.6).

## 2. ModelScope (~5 min) — tester, ne RIEN publier

1. Connexion `modelscope.cn` avec le compte déjà créé. Noter : login OK ?, statut
   实名认证 (profil/réglages), et si la création d'un repo modèle est **proposée**
   (ne pas créer).
2. Ne rien téléverser avant le 14/12 : le dossier int8 est prêt
   (`docs/passe-lancement/dossier-int8-modelscope/` — LICENSE MIT + README attribution
   BAAI/gpahal + SHA256SUMS), l'upload attend 实名认证 + feu vert post-lancement.
3. Résultat à consigner : `登录 OK / 实名认证 : oui|non|en attente / upload possible : oui|non`.

## 3. OSChina (~5 min)

1. `oschina.net` → 登录 → **GitHub OAuth** → choisir le compte `thomas-jing-embed`.
2. Compléter le profil (nom affiché « Thomas Jing », bio neutre, aucun lien réel↔projet).
3. Ne rien poster : l'article 源计划 (brouillon complet dans
   `docs/passe-lancement/article-oschina.md`) part le 14/12.

## 4. HelloGitHub (~5 min) — la SEULE action publique avant le 14/12

1. `hellogithub.com` → 提交项目 → coller les champs de
   `docs/passe-lancement/hellogithub.md` §2 (nom, URL, AGPL-3.0-only, pitch ZH, tags).
2. ⚠ C'est ton choix explicite de soumettre samedi : la soumission peut devenir visible
   publiquement tout de suite (issue/PR du repo 521xueweihan/HelloGitHub). Si tu préfères
   la règle stricte « rien avant le 14/12 », décale cette seule action au lundi matin
   (5 min) — tout le reste du calendrier tient.

## 5. Extras si le temps (ordre de valeur)

1. **GitHub About** (2 min) : Settings du repo → Description :
   `Local embedding server for the DeepSeek / MCP stack — one binary, native MCP,
   authenticated REST, ModelScope mirror (AGPL-3.0-only).` ; Topics :
   `embedding, mcp, deepseek, bge-m3, rag, onnx, self-hosted, modelscope, java`.
2. **Note macOS obsolète** (2 min) : édition du corps de la release v0.2.1 (bouton
   Edit release) → supprimer le bloc « macOS arm64 assets — publication note » (les
   4 fichiers sont là depuis le 10/12 02:41 UTC). ⚠ Garder cochée « Set as the latest
   release ».
3. **Compte V2EX** (2 min, si pas déjà fait) : l'ancienneté ~30 jours court dès
   l'inscription (éligibilité ~mi-janvier pour 分享创造 — le post V2EX est déjà
   planifié en plan B janvier).
4. **GitCode** (~20 min, si vraiment le temps) : procédure §2 de
   `procedures-miroirs.md` (compte CSDN requis — téléphone). Sinon dimanche ;
   d'ici là, retirer « GitCode » des mentions miroir dans les posts.

## Récapitulatif à remplir (dates + statuts, à recopier dans la mémoire projet)

| # | Action | Statut | URL exacte / notes |
|---|---|---|---|
| 1 | Gitee compte + import + miroir Pull | ☐ | `https://gitee.com/<pseudo>/jing-embed` |
| 2 | ModelScope test compte | ☐ | 实名认证 : ☐ oui ☐ non ☐ en attente |
| 3 | OSChina compte (OAuth GitHub) | ☐ | |
| 4 | HelloGitHub soumission | ☐ | canal utilisé : formulaire / issue / PR |
| 5a | GitHub About (description + topics) | ☐ | |
| 5b | Note macOS v0.2.1 supprimée | ☐ | Latest conservé : ☐ |
| 5c | Compte V2EX | ☐ | |
| 5d | GitCode (si fait) | ☐ | `https://gitcode.com/<pseudo>/jing-embed` |

*Après la checklist : le lead met à jour les URLs miroirs dans les textes du jour J
(article OSChina, soumissions) et la mémoire projet. Rien d'autre ne dépend de toi
avant le 14/12.*
