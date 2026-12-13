# 12 — Intégrer GPT-6.3 Astra dans DSH (via Codex subagent) — faisabilité et message d'ouverture

**Rédigé :** 2026-12-13. **Statut :** faisabilité vérifiée sur l'installation réelle ;
**aucune modification effectuée** — message d'ouverture prêt pour une session dédiée.

## 1. Réponse courte

**Oui, mais pas comme modèle principal.** L'installation DSH actuelle (**Desktop 0.2.2-rc.5**,
profil `C:\Users\thoma\.dsh\profiles\desktop`) ne contient **aucun provider LLM OpenAI /
ChatGPT** : le catalogue ne fournit que des adaptateurs **DeepSeek** (`dsh-llm-deepseek-api-key`,
`dsh-llm-deepseek-account`, et `dsh-llm-pi-ai` qui est un adaptateur DeepSeek, pas OpenAI).
Le provider principal du profil est `deepseek-official` / `deepseek-v4-pro` — il n'est pas
remplacé par GPT.

**Le seul chemin supporté** est le bundle officiel **`@deepseek-ai/dsh-subagent-codex`**
(« One-shot Codex subagent provider over the official app-server protocol »), présent au
catalogue mais **non installé** (`availability: missing`, version cible `0.2.2-rc.5`). Il
permet de **déléguer des tâches one-shot à Codex** — donc à GPT-6.3 Astra — comme **sous-agent**,
pas comme modèle de la session principale. Prérequis : installer et authentifier le **Codex
CLI** sur la machine (il n'est pas installé : `Get-Command codex` vide), puis installer le
bundle DSH.

**Ce qui n'est pas raisonnable maintenant :** écrire un **plugin provider LLM OpenAI** pour
l'interface `ctx.llm` de DSH. C'est possible techniquement (l'interface est provider-neutral),
mais c'est un développement de plusieurs jours, avec maintenance, catalogue de modèles,
credentials et UI de sélection — hors périmètre de la passe du 21/12. À reconsidérer seulement
si l'usage de GPT dans DSH devient quotidien.

**Pour le frontend, ce chantier n'est PAS nécessaire** : Thomas ouvre ChatGPT (GPT-6.3 Astra,
publié le 2026-12-11), colle le prompt `flash/11-brief-frontend-demo.md` §6, et rapporte le
fichier HTML. C'est le chemin le plus court et le plus sûr.

## 2. Faits vérifiés le 2026-12-13 (lecture seule)

| Fait | Preuve |
|---|---|
| DSH Desktop **0.2.2-rc.5** | bundles `@deepseek-ai/dsh-base` / `dsh-web-app` v0.2.2-rc.5 |
| Provider principal = `deepseek-official` / `deepseek-v4-pro` | `~/.dsh/profiles/desktop/cordis.patch.yml` |
| Aucun provider LLM OpenAI dans le catalogue | `references/packages.md` : `llm` = DeepSeek uniquement ; `dsh-llm-pi-ai` = adaptateur DeepSeek |
| Bundle Codex officiel **non installé** | `plugin_manager list_bundles` : `@deepseek-ai/dsh-subagent-codex`, `availability: missing`, `installTarget` 0.2.2-rc.5 |
| Codex CLI / Claude Code absents | `Get-Command codex` / `claude` → rien |
| GPT-6.3 Astra livré le **2026-12-11** | [release notes OpenAI](https://help.openai.com/en/articles/6825453-chatgpt-release-notes) ; presse du 12/12 ([Yonhap](https://www.yna.co.kr/view/AKR20261212007400091)) |
| Installation Codex CLI citée par des sources tierces | `npm i -g @openai/codex` (à confirmer dans la doc officielle OpenAI au moment de l'installation) |

**Réserve :** le bundle Codex passe par le protocole **app-server** ; des rapports tiers
(2026) décrivent des échecs « failed to start codex app-server » sous Windows, avec des
contournements (`CODEX_CLI_PATH`, usage CLI direct). Ces sources sont **non officielles** :
le message ci-dessous demande de vérifier et de s'arrêter proprement en cas d'échec, sans
bricoler le profil.

## 3. Ce que l'intégration donnera — et ce qu'elle ne donnera pas

**Donnera :** la possibilité, depuis une session DSH, de déléguer une tâche one-shot à un
sous-agent Codex qui utilise GPT-6.3 Astra (revue de code, génération d'un composant,
analyse). Utile pour la division du travail backend/frontend.

**Ne donnera pas :** GPT comme modèle du chat principal, ni la sélection du modèle GPT depuis
l'UI DSH (le modèle est choisi dans Codex), ni un partage de contexte automatique (le
sous-agent reçoit une tâche, pas toute la conversation). Coût et quotas = compte OpenAI de
Thomas ; aucune clé dans le repo ni dans le chat.

## 4. Message d'ouverture de la discussion DSH (à coller tel quel)

```text
Mission : intégrer GPT-6.3 Astra dans DSH comme sous-agent Codex, sans toucher au modèle
principal. Session dédiée, lecture seule d'abord, puis installation avec approbation.

Contexte vérifié le 2026-12-13 (ne pas re-vérifier sans raison) :
- DSH Desktop 0.2.2-rc.5, profil C:\Users\thoma\.dsh\profiles\desktop.
- Le profil utilise deepseek-official / deepseek-v4-pro comme modèle principal ; NE PAS y
  toucher.
- Le catalogue DSH n'expose AUCUN provider LLM OpenAI/ChatGPT : seulement des adaptateurs
  DeepSeek. Le bundle officiel @deepseek-ai/dsh-subagent-codex existe mais est "missing"
  (non installé, installTarget 0.2.2-rc.5).
- Codex CLI et Claude Code ne sont pas installés sur la machine.
- GPT-6.3 Astra (OpenAI) est sorti le 2026-12-11 ; c'est le modèle visé.

Étapes, dans l'ordre :
1. Vérifier la doc officielle OpenAI pour installer le Codex CLI (les sources tierces citent
   `npm i -g @openai/codex` ; ne pas inventer la commande). Installer, puis `codex --version`.
2. Faire authentifier Codex par Thomas (login ChatGPT ou clé API — AUCUN secret dans le chat,
   aucun secret dans le repo). Vérifier et noter le modèle exact utilisé (attendu : GPT-6.3
   Astra ; le nom exact se lit dans la config Codex).
3. Installer le bundle DSH @deepseek-ai/dsh-subagent-codex@0.2.2-rc.5 via plugin_manager
   (danger-full-access, approbation de Thomas). Ne pas installer d'autre bundle.
4. Vérifier que list_subagent_models expose un provider codex. Tester un sous-agent trivial
   (ex. « lis ce fichier et résume-le ») et prouver le modèle utilisé dans la réponse.
5. Documenter dans docs/passe-excellence-2026-12-21/12-integration-gpt-dsh.md : versions
   (DSH, Codex, modèle), commandes exactes, preuves, limites (sous-agent one-shot, pas le
   modèle principal, facturation OpenAI, dépendance app-server), rollback (désinstaller le
   bundle ; supprimer le CLI si Thomas le demande).

Règles :
- Si l'app-server Codex échoue sous Windows (erreur connue), essayer CODEX_CLI_PATH puis
  l'usage CLI direct ; si toujours bloqué, STOP et rapporter la preuve (commande + sortie),
  sans hacker le profil ni cordis.patch.yml.
- Ne pas modifier le provider principal ni ajouter un provider LLM OpenAI à la main : ce
  serait un plugin à écrire, hors mission.
- Aucune clé API en clair ; aucun secret commité ; identité Thomas Jing.
- Si l'objectif est seulement de produire le frontend, ne pas faire ce chantier : utiliser
  ChatGPT directement avec flash/11-brief-frontend-demo.md §6.
```

## 5. Décision recommandée

1. **Frontend** : déléguer la génération à GPT-6.3 Astra **hors DSH** (ChatGPT), intégrer et
   itérer ici. C'est immédiat et sans risque.
2. **Intégration DSH** : la faire **après** le lancement du 22/12, ou pendant un créneau calme
   de la semaine du 21 — c'est un confort de délégation, pas un prérequis du produit.
3. **Ne pas** écrire un plugin provider OpenAI pour le modèle principal avant d'avoir un
   besoin mesuré et du temps de maintenance.
