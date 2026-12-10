# Procédures miroirs : Gitee puis GitCode — pas-à-pas pour Thomas

*Rédigé le 2026-12-10. Objectif : que le repo
`https://github.com/thomas-jing-embed/jing-embed` soit accessible en Chine
continentale via Gitee et GitCode AVANT le 2026-12-14. Toutes les procédures
s'appuient sur les pages d'aide officielles (URL + date de consultation
2026-12-10). Durée totale : ~1 h pour les deux plateformes.*

---

## Rappels de sécurité (identiques pour les deux plateformes)

- E-mail dédié : `thomas.jingembed@proton.me` (nom affiché « Thomas Jing »).
- Mots de passe : gestionnaire Proton Pass + copie papier ; jamais dans un chat.
- Identifiants/secrets dans ce document : placeholders `A-REMPLACER-*`.
- Identité publique : « Thomas Jing ». Ne lier aucun compte Evotec/identité
  professionnelle à ces comptes.
- Vérifier la 2FA si la plateforme la propose (compte Google personnel →
  Google Authenticator).

---

# PARTIE 1 — Gitee (码云)

## 1.1 Créer le compte Gitee

1. Ouvrir **https://gitee.com** et cliquer « 注册 » (inscription).
2. Renseigner : pseudo conseillé `thomas-jing-embed` (sinon une variante
   proche), e-mail dédié `thomas.jingembed@proton.me`, mot de passe fort
   (`A-REMPLACER-GITEE-MDP`).
3. Confirmer l'e-mail de vérification (boîte Proton).
4. Optionnel mais recommandé : activer la double authentification
   (头像 → 设置 → 安全设置).

*Durée : ~10 min.*

## 1.2 Importer le repo depuis GitHub (fonction d'import)

La doc officielle décrit l'import en un clic depuis le bouton « + » :

1. Connecté sur Gitee, cliquer le **« + »** en haut à droite → **« 从 GitHub
   导入仓库 »** (importer depuis GitHub).
2. Gitee demande d'**autoriser l'accès à votre compte GitHub** (OAuth) :
   se connecter avec le compte `thomas-jing-embed`.
3. Dans la liste des repos GitHub, sélectionner **`jing-embed`** (repo public :
   aucune clé nécessaire).
4. Cliquer **« 创建 »** (créer). L'import copie le dépôt (branches + tags +
   commits) vers `https://gitee.com/<pseudo-gitee>/jing-embed`.
5. Vérifier que la page du repo Gitee s'ouvre et que `README_ZH.md` s'affiche
   en tête.

Sources (consultées le 2026-12-10) :
- https://help.gitee.com/questions/GitHub%E4%BB%93%E5%BA%93%E5%BF%AB%E9%80%9F%E5%AF%BC%E5%85%A5Gitee%E5%8F%8A%E5%90%8C%E6%AD%A5%E6%9B%B4%E6%96%B0
  (« GitHub 仓库快速导入 Gitee 及同步更新 »)
- https://blog.gitee.com/2026/01/23/github-gitee-mirror-sync-one-commit-two-repos/
  (blog officiel Gitee, 2026-01-23 : « 单向导入同样支持… 点击右上角+后选择从
  GitHub/GitLab 导入仓库，连接自己的 GitHub 账号即可实现仓库的一键导入 »)

*Durée : ~10 min (l'import peut prendre quelques minutes selon la taille).*

## 1.3 Activer le miroir automatique GitHub → Gitee (Pull)

Doc officielle : https://help.gitee.com/repository/settings/sync-between-gitee-github
(« 仓库镜像管理（Gitee<->Github 双向同步） », consultée le 2026-12-10).

1. Sur la page du repo Gitee, ouvrir **「管理」 → « 仓库镜像管理 »** → **« 添加镜像 »**.
2. **方向** : choisir **Pull** (GitHub → Gitee).
3. **镜像仓库** : sélectionner le repo GitHub `thomas-jing-embed/jing-embed`
   (le compte GitHub doit être lié à Gitee — fait à l'étape 1.2).
4. **个人令牌** : coller un **GitHub Personal Access Token** (voir §1.5) avec
   l'autorisation **`repo`** — et **`admin:repo_hook`** si vous cochez
   l'option automatique.
5. Cochez **« 自动从 GitHub 同步仓库 »** (génère un webhook côté GitHub :
   chaque push sur GitHub déclenche la synchro Gitee automatiquement).
6. **« 添加 »**.

**Ce qui est synchronisé automatiquement** : branches, tags, commits
(⚠ pas les GitHub Releases : les binaires doivent être déposés à la main, §1.6).
**Ce qui est manuel** : le bouton **« 更新 »** de la page 仓库镜像管理 (re-sync
à la demande) ; l'intervalle minimal entre deux synchros est **5 minutes** ;
une synchro de plus de **30 minutes** est considérée en échec (repo léger ici :
aucun risque) ; **Git-LFS non supporté** (non utilisé par Jing-Embed).

**Piège documenté (à lire avant de valider)** : la page d'aide porte une note
« 该功能限时开放至 2022 年 08 月 31 日 » — probablement un texte résiduel : le
blog officiel de janvier 2026 décrit la fonction comme active. **Au moment de
l'exécution, vérifier à l'écran que « 仓库镜像管理 » existe bien** dans le menu
« 管理 ». S'il n'existe pas : passer directement au plan B §1.7 (push direct +
re-sync manuel par `git push`), le lancement n'en dépend pas.

## 1.4 Que faire si l'import (1.2) échoue

Si le bouton d'import échoue (échec OAuth, repo introuvable, timeout) :

**Plan B — import par URL (fonction officielle)** : « + » → « 新建仓库 » →
en bas de page « 导入已有仓库 » → coller l'URL
`https://github.com/thomas-jing-embed/jing-embed.git` → créer.

**Plan C — push direct (fonctionne toujours)** :

```powershell
git clone --bare https://github.com/thomas-jing-embed/jing-embed.git jing-embed.git
cd jing-embed.git
git push --mirror https://gitee.com/<pseudo-gitee>/jing-embed.git
```

(Le repo Gitee cible doit d'abord exister, vide, créé via « + » → « 新建仓库 »,
sans cocher « 初始化仓库 ».) Le `--mirror` pousse toutes les branches + tous
les tags en une commande. Ensuite configurer le miroir Pull (§1.3) quand même,
pour les synchros futures.

## 1.5 GitHub Personal Access Token (pour le miroir)

1. GitHub → 头像 → **Settings** → **Developer settings** →
   **Personal access tokens** → **Generate new token**.
2. Note : `Gitee_Mirror`. Scopes : **`repo`** (obligatoire) +
   **`admin:repo_hook`** (pour l'auto-synchro par webhook).
3. Copier le token immédiatement (`A-REMPLACER-GITHUB-PAT`) → le stocker dans
   Proton Pass. Le coller dans Gitee à l'étape 1.3. Ne jamais le mettre dans un
   chat ni dans ce fichier.

## 1.6 Déposer les binaires sur Gitee (manuel, une fois par release)

Le miroir ne copie PAS les GitHub Releases. Pour que la phrase du README
« Mirrors of the binary: Gitee / GitCode » soit vraie :

1. Télécharger depuis GitHub Releases (v0.2.1, Latest) les **3 app-images** :
   `jing-embed-windows-x64.zip`, `jing-embed-macos-arm64.zip`,
   `jing-embed-linux-x64.zip` (les fat-jar sont optionnels).
2. Sur le repo Gitee → **「发行版」** (Gitee Releases) → créer une release
   `v0.2.1` → joindre les 3 zip. (Gitee calcule lui-même un checksum à
   l'upload ; ajouter les 3 fichiers `.sha256` comme fichiers joints si
   possible.)
3. Durée : ~10 min + temps de téléchargement (~450 Mo cumulés).

*Si cette étape n'est pas faite avant le 14/12 : ne PAS supprimer le lien
GitHub Releases des posts (les utilisateurs chinois auront le code via Gitee
et le binaire via GitHub — dégradé mais acceptable ; le faire quand même, c'est
le geste « Frère Baleine » n°1).*

## 1.7 Récapitulatif Gitee — automatisé vs manuel

| Action | Automatisé ? |
|---|---|
| Import initial (branches/tags/commits) | une fois (1.2), puis |
| Synchro des commits/branches/tags après chaque push GitHub | **oui** si « 自动从 GitHub 同步仓库 » + webhook actifs (1.3) |
| Re-sync à la demande | manuel : bouton « 更新 » (≥ 5 min d'intervalle) |
| Binaires de release | **manuel** : dépôt dans Gitee 发行版 (1.6) |
| Re-sync si l'auto échoue | plan C : `git push --mirror` (1.4) |

---

# PARTIE 2 — GitCode (CSDN)

## 2.1 Créer le compte GitCode

1. Ouvrir **https://gitcode.com** → connexion via **compte CSDN** (GitCode est
   la plateforme de CSDN). Sans compte CSDN : en créer un (e-mail dédié
   `thomas.jingembed@proton.me`, pseudo `thomas-jing-embed` si libre,
   `A-REMPLACER-CSDN-MDP`). Doc GitCode : l'inscription CSDN requiert un
   numéro de téléphone pour l'activation (aide wiki « star community join
   plan »).
2. Retourner sur gitcode.com connecté.

*Durée : ~10 min.*

## 2.2 Importer le repo depuis GitHub

Doc officielle : https://docs.gitcode.com/docs/help/home/org_project/project_manage/getting_started/project_creation_and_import/
(« 项目创建、导入与迁移 », consultée le 2026-12-10).

Deux voies officielles, dans l'ordre de préférence :

**Voie A — « 迁移项目 » (depuis GitHub, avec token)** :
1. En haut de page : **« + 新建 » → « 导入项目 »**.
2. Choisir **迁移自 GitHub** (la doc liste GitHub / Gitee / GitLab).
3. Saisir un **GitHub Personal Access Token** (le même qu'au §1.5,
   `A-REMPLACER-GITHUB-PAT` — GitCode « se souvient » du dernier token valide).
4. Rechercher et sélectionner **`jing-embed`**.
5. Configurer : compte d'appartenance, chemin public
   (`<pseudo-gitcode>/jing-embed`), visibilité **公开**.
6. Cliquer **« 导入项目 »** et attendre la fin.

**Voie B — import par URL** (plus simple, sans token) :
1. « + 新建 » → « 导入项目 » → **« 按 URL Repo »**.
2. URL : `https://github.com/thomas-jing-embed/jing-embed.git`
   (⚠ la doc exige que l'URL se termine par `.git` ; repo public → aucun
   identifiant requis).
3. Choisir le compte, le nom `jing-embed`, la visibilité 公开 → « 创建项目 ».

**Limite officielle à connaître** (doc citée) : la migration n'importe que le
**dépôt git** — « 项目 Wiki、Issue、PR 及 Release 暂不支持迁移和导入 ».
Conséquences : (a) re-créer la release sur GitCode à la main (§2.5) ;
(b) le README et les tags arrivent bien, c'est l'essentiel.

*Durée : ~10 min.*

## 2.3 Activer le miroir Pull (GitHub → GitCode)

Doc officielle : https://docs.gitcode.com/docs/help/home/org_project/project_manage/project_settings/repository_mirroring/
(« 仓库镜像 », consultée le 2026-12-10).

1. Page du projet GitCode → **「项目设置」 → « 仓库镜像 »**.
2. Onglet **« Pull »** : renseigner l'URL du repo source
   `https://github.com/thomas-jing-embed/jing-embed.git` (+ identifiants si
   demandés).
3. Option **« 覆盖分叉分支（pull-f） »** : pour un miroir pur, l'activer
   (force tous les branches sur l'état du source — c'est ce qu'on veut : la
   source de vérité est GitHub).
4. **« 设置镜像 »**.

**Ce qui est automatisé** : GitCode synchronise branches/tags/commits du repo
source. La doc précise pour le sens Push « 每次提交都会自动触发同步 » ; pour
le sens Pull, des retours d'usage (article Tencent Cloud 2025-01-06,
https://cloud.tencent.cn/developer/article/2484172) décrivent un bouton de
synchro manuelle — **vérifier à l'écran s'il existe une option de synchro
automatique/périodique ; sinon, la re-sync est le geste manuel « 立即同步 »
après chaque release**. Limite officielle : push de plus de 30 min = timeout
(sans objet ici).

## 2.4 Que faire si l'import échoue

Plan B — push direct (identique au §1.4, avec l'URL GitCode) :

```powershell
git clone --bare https://github.com/thomas-jing-embed/jing-embed.git jing-embed.git
cd jing-embed.git
git push --mirror https://gitcode.com/<pseudo-gitcode>/jing-embed.git
```

(Repo GitCode cible créé vide au préalable via « + 新建 » → « 新建项目 »,
sans initialisation README.) Puis configurer le miroir Pull (§2.3) pour la
suite.

## 2.5 Déposer les binaires sur GitCode (manuel, une fois par release)

La doc GitCode a une rubrique « 发行版管理 »
(https://docs.gitcode.com/docs/help/home/org_project/project_manage/release_management/,
consultée 2026-12-10) : sur le projet → **「发行版」** → créer `v0.2.1` et
joindre les 3 app-images (+ les `.sha256`). Même remarque qu'au §1.6.

## 2.6 Récapitulatif GitCode — automatisé vs manuel

| Action | Automatisé ? |
|---|---|
| Import initial (dépôt git uniquement) | une fois (2.2) |
| Synchro branches/tags/commits | miroir Pull (2.3) — vérifier l'option auto à l'écran ; sinon bouton manuel |
| Wiki / Issues / PR / Releases | **jamais importés** — recréer à la main si besoin |
| Binaires de release | **manuel** : GitCode 发行版 (2.5) |

---

# PARTIE 3 — Après les deux miroirs (checklist de contrôle, 5 min)

1. Les deux URLs répondent : `https://gitee.com/<pseudo>/jing-embed` et
   `https://gitcode.com/<pseudo>/jing-embed` (README_ZH visible en tête).
2. Les **tags v0.2.0 et v0.2.1** apparaissent sur les deux plateformes.
3. Remplir sur Gitee ET GitCode la description du repo (réutiliser la
   description GitHub — à créer au préalable, action 11 de
   `actions-thomas.md`).
4. Le lead vérifie ensuite les liens « Mirrors of the binary » des README et
   met à jour toute URL miroir dans les textes du jour J.
5. Consigner les URLs exactes + la date dans la mémoire du projet (elles
   serviront dans tous les posts).

*Fait externe = URL + date : procédures Gitee d'après help.gitee.com (pages
citées, consultées 2026-12-10) ; procédures GitCode d'après docs.gitcode.com
(pages citées, consultées 2026-12-10). Toute divergence entre la doc et
l'écran le jour de l'exécution prime sur ce document : noter l'écart et
l'appliquer.*
