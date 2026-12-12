# Guides d'intégration écosystème — Dify · FastGPT · LangChain (Jing-Embed v0.2.1)

*Rédigé le 2026-12-12 (passe Excellence, marche 4). Identité : « Thomas Jing ».
Tous les faits externes (menus, noms de classes, versions) portent leur URL et leur date de
consultation ; ce qui n'a pas pu être vérifié est marqué « à vérifier ».*

> **Ce que font ces trois guides** : brancher Jing-Embed (le serveur local qui transforme un
> texte en « embedding », une flèche de 1024 nombres qui en code le sens) sur trois outils
> d'IA très répandus, en utilisant son interface **OpenAI-compatible**. Analogie : Jing-Embed
> parle la même langue que l'API d'OpenAI (`POST /v1/embeddings`) ; Dify, FastGPT et
> LangChain savent déjà parler cette langue — il suffit de leur donner l'adresse de votre
> serveur au lieu de celle d'OpenAI. C'est tout le principe.

---

## 0. Prérequis communs (à faire UNE fois, 5 minutes)

1. **Binaire téléchargé et lancé.** Téléchargez la release v0.2.1
   (`jing-embed-windows-x64.zip` / linux / macos) sur
   https://github.com/thomas-jing-embed/jing-embed/releases, décompressez, lancez
   `jing-embed.exe`. Premier démarrage : ~570 Mo de modèle téléchargés une seule fois,
   puis la ligne « Jing-Embed ready ». (Pas à pas filmé : demo-5min.md.)
2. **Vérifiez** : `curl -s http://127.0.0.1:8848/v1/health` → `{"status":"ok",…}`.
3. **L'adresse à donner partout est `http://127.0.0.1:8848/v1`** — avec le **`/v1` final**
   (les trois outils ajoutent eux-mêmes `/embeddings` derrière).
4. **Jeton (uniquement si exposition).** En local (`127.0.0.1`), aucun jeton n'est requis :
   mettez n'importe quelle valeur non vide là où un outil exige une « API key » (ex.
   `jing-embed`). Si vous avez lancé avec `JINGEMBED_ALLOW_REMOTE=true`, le serveur exige
   `Authorization: Bearer <JINGEMBED_API_TOKEN>` — ce jeton devient alors la valeur du champ
   « API key » de chaque outil.
5. **Avertissement sécurité (à lire avant d'exposer quoi que ce soit).** Exposer
   Jing-Embed sur le réseau ne se fait JAMAIS nu : `allow-remote=true` + jeton + reverse
   proxy authentifié avec limite de débit — configuration de référence
   [docs/deploy/nginx.conf](../../deploy/nginx.conf) (validée en CI). La règle : tant que
   l'outil et le serveur sont sur la même machine, restez en `127.0.0.1`.
6. **Note honnête (partout, tout le temps).** La v0.2.1 sert **uniquement les embeddings
   denses** (1024 dims). Les sorties sparse et ColBERT et la fusion hybride RRF sont sur la
   **roadmap publique** (v0.3, cible fin janvier 2027) — **non livrées, non promises** :
   aucune de ces intégrations ne peut les activer aujourd'hui.

**Lexique express (une définition à la première rencontre, rien de plus)** :
- *Embedding / vectorisation* — transformer un texte en une flèche de nombres (1024 ici) qui
  code son sens ; deux textes de même sens donnent deux flèches quasi parallèles.
- *Provider / modèle* — dans Dify/FastGPT, une « fiche d'identité » qui dit *où* envoyer les
  textes à vectoriser (adresse + clé) et *sous quel nom* le modèle est déclaré.
- *Base URL / Endpoint* — l'adresse de base de l'API (`http://127.0.0.1:8848/v1`), à laquelle
  l'outil colle le chemin (`/embeddings`, `/models`…).
- *API key* — le mot de passe que l'outil envoie dans l'en-tête `Authorization` ; en local,
  Jing-Embed n'en exige pas (valeur libre non vide suffit).

---

## 1. Dify — ajouter Jing-Embed comme provider d'embeddings

**Fait vérifié le 2026-12-12** : dernière release Dify = **v1.21.0** (publiée 2026-12-11,
https://github.com/langgenius/dify/releases). Depuis cette version, la gestion des modèles
est protégée par une permission `configure-models` (seuls propriétaire/admins du workspace
peuvent ajouter un provider).

### 1.1 La vérité d'abord (critique franche)

- **Dify Cloud (le SaaS dify.ai) ne peut PAS joindre votre `127.0.0.1`** : ses serveurs sont
  ailleurs. Ce guide ne fonctionne tel quel que sur **Dify auto-hébergé** (Community Edition
  Docker, ou votre propre instance).
- **Si Dify tourne dans Docker** (le cas standard), `127.0.0.1` désigne le CONTENEUR, pas
  votre machine. Utilisez `http://host.docker.internal:8848/v1` (Windows/Mac), ou l'IP LAN de
  la machine qui héberge Jing-Embed (Linux, avec le serveur en `allow-remote=true` + jeton +
  nginx — voir §0.5).
- Dify change régulièrement ses menus (1.21.0 est sorti hier) : les noms ci-dessous sont
  vérifiés pour la ligne 1.x fin 2026, **à re-vérifier sur votre version** si l'écran diffère.

### 1.2 Étapes (noms de menus de la console Dify auto-hébergée)

1. **Ouvrir la console** (par défaut `http://localhost` ou le port de votre déploiement).
2. Menu **设置 (Settings) → 模型供应商 (Model Provider)** — sur les versions récentes le
   menu s'appelle aussi **Integrations → Model Providers** (docs officielles
   https://docs.dify.ai/en/cloud/use-dify/workspace/model-providers, consultée 2026-12-12).
3. Chercher la carte **「OpenAI-API-compatible」** (OpenAI-API-compatible / OpenAI 兼容接口).
   Si elle est affichée en « installée », cliquer **设置/Setup** pour la configurer.
4. Remplir le formulaire du provider :
   | Champ | Valeur |
   |---|---|
   | **API endpoint URL** (Base URL) | `http://127.0.0.1:8848/v1` *(ou `http://host.docker.internal:8848/v1` si Dify est en Docker)* |
   | **API Key** | une valeur non vide (ex. `jing-embed`) ; en `allow-remote=true`, votre `JINGEMBED_API_TOKEN` |
5. **Ajouter un modèle de type Embedding** dans ce provider :
   | Champ | Valeur |
   |---|---|
   | **Model Type** (模型类型) | **Embedding** (c'est ce que les bases de connaissances utilisent) |
   | **Model Name** | `bge-m3` (le serveur sert bge-m3 ; il accepte ce nom) |
   | **Model Context Size** (si demandé) | `512` (la troncature par défaut de Jing-Embed) |
6. **Enregistrer (Save)**. Dify teste alors la connexion — l'échec le plus fréquent est le
   réseau (conteneur qui ne voit pas votre machine, cf. 1.1).
7. **Déclarer le modèle comme embedding par défaut** : même page, section
   **系统模型设置 (System Model Settings)** → champ **Embedding Model** → choisir le modèle
   `bge-m3` que vous venez d'ajouter. Sans cette étape, les bases de connaissances (Knowledge)
   continuent d'utiliser le modèle par défaut.
8. **Test de bout en bout** : créer une **知识库 (Knowledge / base de connaissances)** →
   importer un petit document → lancer l'indexation → la console doit afficher les segments
   indexés (l'indexation appelle `POST /v1/embeddings` en lot).

### 1.3 Dépannage Dify

| Symptôme | Cause probable | Remède |
|---|---|---|
| « Connection failed » à la sauvegarde du provider | Dify en Docker ne voit pas `127.0.0.1` | `host.docker.internal` (Win/Mac) ou IP LAN + `allow-remote` + jeton |
| L'indexation Knowledge échoue alors que le provider est « connecté » | embedding non choisi dans System Model Settings | étape 7 |
| Les segments s'indexent mais la recherche est nulle | vous avez changé de modèle/quantisation après coup (int8 ↔ fp32 = deux espaces vectoriels différents) | réindexer la base avec UNE seule configuration |

### 1.4 Sources (faits externes, datées)

- Menus « Settings → Model Provider → OpenAI-API-compatible », champs « API endpoint URL /
  API Key », types de modèles LLM + Embedding : tutoriel communautaire
  https://github.com/18534516725/llm-api-setup-guides/blob/main/guides/self-hosted/dify.md
  et article https://cloud.tencent.cn/developer/article/2771454 (consultés 2026-12-12) —
  cohérents entre eux, mais **tierce partie : re-vérifier sur votre instance**.
- Docs officielles du menu Model Providers : https://docs.dify.ai/en/cloud/use-dify/workspace/model-providers
  (consultée 2026-12-12).
- Version 1.21.0 + permission `configure-models` : https://github.com/langgenius/dify/releases
  (release v1.21.0, 2026-12-11).
- **À vérifier sur votre instance** : l'intitulé exact du bouton du provider
  (OpenAI-API-compatible) et l'emplacement de System Model Settings (certaines versions le
  logent dans un onglet séparé).

---

## 2. FastGPT — brancher Jing-Embed sur le gateway de modèles

**Fait vérifié le 2026-12-12** : dernière release FastGPT = **v4.18.1** (2026-12-10,
https://github.com/labring/FastGPT/releases ; la doc officielle annonce aussi une ligne
4.19.x). **La méthode actuelle passe par le gateway « AI Proxy » intégré** — le successeur
embarqué de one-api : depuis la v4.8, un déploiement FastGPT standard contient déjà son
service proxy (`fastgpt-proxy`), **on n'installe plus one-api séparément**.

### 2.1 La vérité d'abord (critique franche)

- **La plupart des tutoriels chinois datent** : ils décrivent « one-api séparé + config.json
  vectorModels ». Cette méthode reste valable pour les vieilles versions (< v4.8), mais sur
  une installation actuelle c'est l'interface **Admin → System Models** qu'il faut utiliser.
- **Réseau Docker, même piège que Dify** : l'AI Proxy tourne dans un conteneur ; `127.0.0.1`
  y désigne le conteneur. Si FastGPT (docker-compose) et Jing-Embed sont sur la même machine,
  utilisez `http://host.docker.internal:8848/v1` (Win/Mac) ou l'IP LAN + `allow-remote` +
  jeton (Linux). Sur un serveur dédié où Jing-Embed écoute `127.0.0.1`, ajoutez
  `extra_hosts: ["host.docker.internal:host-gateway"]` au service proxy (à vérifier selon
  votre compose).
- Jing-Embed ne facture rien et ignore le `model` envoyé : indiquez `bge-m3`, prix `0`.

### 2.2 Étapes (noms de menus de l'admin FastGPT v4.18)

1. Ouvrir l'admin FastGPT → menu **系统资源 (System Resources) → 系统模型 (System Models)**
   (docs officielles : https://doc.fastgpt.io/en/docs/self-host/config/model/intro,
   consultée 2026-12-12 — « Admin → System Resources → System Models »).
2. Onglet **模型渠道 (Model Channels)** → bouton **新增渠道 (Add Channel)** en haut à droite.
3. Remplir le formulaire du canal :
   | Champ | Valeur |
   |---|---|
   | Channel Name (渠道名称) | `jing-embed-local` (libre) |
   | **Protocol Type (协议类型)** | **OpenAI** (le protocole qu'on exploite) |
   | **Proxy URL** | `http://127.0.0.1:8848/v1` *(ou `http://host.docker.internal:8848/v1` selon votre réseau — c'est la BaseUrl, PAS l'URL complète d'un endpoint ; vérifier que `/v1` est bien présent)* |
   | **API Key** | valeur non vide (`jing-embed`) ; en `allow-remote=true`, votre `JINGEMBED_API_TOKEN` |
   | **Models (模型)** | ajouter `bge-m3` — si absent de la liste, « Add Model » → type **Embedding**, modèle `bge-m3`, nom d'affichage libre |
4. **Enregistrer (New / 确认)**.
5. **Tester le canal** : bouton **模型测试 (Model Test)** → cocher `bge-m3` → **批量测试
   (Batch test)**. Une ligne verte + un temps de réponse = OK.
6. **Activer le modèle** : onglet **模型配置 (Model Configuration)** → trouver/créer le
   modèle Embedding `bge-m3` → l'activer (`Enable`). Le système exige au moins UN modèle
   d'embedding actif pour fonctionner.
7. **Test de bout en bout** : créer une **知识库 (Knowledge Base)** → importer un document →
   l'indexation appelle le canal Jing-Embed → vérifier que les segments sont indexés.

### 2.3 Variante « ancienne méthode » (versions < v4.8, ou config par fichier)

La doc officielle documente encore l'ajout par fichier de configuration (JSON) et le chemin
via un one-api séparé — utile si vous héritez d'une vieille installation :

- one-api séparé : y créer une « Custom Channel » OpenAI pointant sur `http://…:8848/v1`,
  puis déclarer `bge-m3` ; FastGPT appelle one-api, qui relaie (guide M3E historique :
  https://doc.fastgpt.io/zh-CN/docs/self-host/custom-models/m3e, consulté 2026-12-12).
- `config.json` : ajouter `bge-m3` dans `vectorModels` (champs `model`, `name`, `defaultToken`,
  `maxToken`) — cette voie est décrite comme héritée (legacy) dans la doc actuelle.

**Recommandation** : sur une installation ≥ v4.8, utiliser UNIQUEMENT le §2.2 ; ne pas
mélanger config.json et interface (l'import remplace toute la config).

### 2.4 Dépannage FastGPT

| Symptôme | Cause probable | Remède |
|---|---|---|
| Batch test rouge / timeout | le proxy conteneurisé ne joint pas `127.0.0.1` | `host.docker.internal` ou IP LAN + `extra_hosts` |
| Batch test rouge « invalid model » | le modèle `bge-m3` n'existe pas dans Model Configuration | ajouter le modèle custom (étape 3) puis tester |
| L'indexation Knowledge tourne sans fin | embedding model non activé | étape 6 |
| Recherche médiocre après changement de modèle | int8 ↔ fp32 = deux espaces vectoriels | réindexer |

### 2.5 Sources (faits externes, datées)

- Méthode actuelle AI Proxy, menus et champs exacts (« Add Channel », « Protocol Type =
  OpenAI », « Proxy URL = BaseUrl, vérifier /v1 », « API Key ») : doc officielle
  https://doc.fastgpt.io/en/docs/self-host/config/model/intro (consultée 2026-12-12).
- Version v4.18.1 (2026-12-10) : https://github.com/labring/FastGPT/releases/tag/v4.18.1
  (API GitHub consultée 2026-12-12).
- Guide one-api hérité (M3E) : https://doc.fastgpt.io/zh-CN/docs/self-host/custom-models/m3e
  (consultée 2026-12-12) ; l'intégration one-api séparée reste documentée :
  https://doc.fastgpt.io/en/docs/self-host/config/model/intro (« One API »).
- **À vérifier sur votre installation** : l'exacte traduction des menus selon la langue de
  l'interface (ZH/EN) et la disponibilité du bouton « Add Channel » selon votre édition.

---

## 3. LangChain — snippets Python et JavaScript (classes actuelles)

**Fait vérifié le 2026-12-12** :
- Python : `langchain-openai` **1.8.9** (dernière release PyPI le 2026-12-12,
  https://pypi.org/project/langchain-openai/ ; Python ≥ 3.11 requis).
- JavaScript : `@langchain/openai` **1.8.8** (registre npm consulté 2026-12-12,
  https://registry.npmjs.org/@langchain/openai/latest ; **Node ≥ 22 requis**).
- Les deux exposent la classe **`OpenAIEmbeddings`** ; en Python l'adresse se passe par
  **`base_url`** (l'ancien nom `openai_api_base` est encore accepté mais hérité), en JS elle
  se passe par **`configuration.baseURL`** — une différence piège entre les deux langages.

### 3.1 Python (langchain-openai 1.8.9)

```python
# pip install "langchain-openai==1.8.9"
from langchain_openai import OpenAIEmbeddings

embeddings = OpenAIEmbeddings(
    model="bge-m3",                    # nom du modèle (le serveur sert bge-m3)
    api_key="jing-embed",              # valeur libre en local ; JINGEMBED_API_TOKEN si allow-remote
    base_url="http://127.0.0.1:8848/v1",   # ← l'adresse du serveur, /v1 compris
    # openai_api_base="…"  est l'ANCIEN nom, encore accepté mais à éviter
)

# Un texte → une flèche de 1024 nombres (les vecteurs servis sont normalisés,
# longueur ≈ 1 : le produit scalaire ≈ le cosinus).
v = embeddings.embed_query("高铁退票手续费怎么算？")
print(len(v))          # 1024

# Un lot de documents → autant de flèches (une requête = un batch, max 64 textes)
docs = embeddings.embed_documents(["开车前48小时以上可改签任意车次。", "退票手续费阶梯计算。"])
print(len(docs))       # 2
```

**Mini-RAG complet (la même logique que `rag-demo.mjs`, sans dépendance supplémentaire)** :

```python
import numpy as np

# 1. Vectoriser : corpus + requête en UNE requête (un seul batch côté serveur)
texts = ["改签时间规则…", "退票手续费…", "开车后改签…"]   # votre corpus
q = np.array(embeddings.embed_query("已经开车了还能改签吗？"))
D = np.array(embeddings.embed_documents(texts))

# 2. Cosinus à la main : produit scalaire (vecteurs déjà normalisés, longueur 1)
scores = D @ q
for i in np.argsort(-scores)[:3]:
    print(f"{scores[i]:.4f}  {texts[i]}")
```

*Résolution de l'adresse (ordre officiel, 1er qui existe gagne — docs LangChain 2026-12-12) :
① `base_url` (ou l'ancien `openai_api_base`) passé au constructeur ; ② variable d'env
`OPENAI_API_BASE` ; ③ variable d'env `OPENAI_BASE_URL` lue par le SDK openai sous-jacent.*

### 3.2 JavaScript (@langchain/openai 1.8.8, Node ≥ 22)

```js
// npm install @langchain/openai@1.8.8
import { OpenAIEmbeddings } from "@langchain/openai";

const embeddings = new OpenAIEmbeddings({
  model: "bge-m3",
  apiKey: "jing-embed",                          // valeur libre en local
  configuration: {                               // ← en JS, l'adresse va ICI
    baseURL: "http://127.0.0.1:8848/v1",
  },
});

const v = await embeddings.embedQuery("高铁退票手续费怎么算？");
console.log(v.length);   // 1024
const docs = await embeddings.embedDocuments(["改签时间规则…", "退票手续费…"]);
```

*Piège JS ≠ Python : `baseURL` est un attribut du sous-objet `configuration` (les options du
client openai), pas un argument direct. L'écrire `baseURL: …` au premier niveau ne fait rien.*

### 3.3 Sources (faits externes, datées)

- Classe et paramètres Python (`base_url`, ordre de résolution, `openai_api_base` hérité) :
  https://docs.langchain.com/oss/python/integrations/embeddings/openai (consultée 2026-12-12)
  et la référence https://reference.langchain.com/python/langchain-openai/embeddings/base/OpenAIEmbeddings
  (consultée 2026-12-12).
- Version 1.8.9 : https://pypi.org/project/langchain-openai/ (2026-12-12).
- Classe et paramètres JS (`configuration.baseURL`) : https://docs.langchain.com/oss/javascript/integrations/embeddings/openai
  (consultée 2026-12-12).
- Version 1.8.8 + exigence Node ≥ 22 : https://registry.npmjs.org/@langchain/openai/latest
  (2026-12-12).

---

## 4. Frictions connues (l'honnêteté qui reste vraie après le guide)

| Intégration | Friction n°1 | Friction n°2 |
|---|---|---|
| Dify | SaaS Cloud incapable de joindre un serveur local ; auto-hébergé requis | Docker : `127.0.0.1` ≠ votre machine → `host.docker.internal` |
| FastGPT | Tutoriels périmés (one-api séparé) qui égarent les débutants | Même problème de réseau Docker + config par fichier qui écrase tout |
| LangChain | API en mouvement permanent (`openai_api_base` → `base_url` ; JS `configuration.baseURL` ; Node ≥ 22) | L'outil n'indexe rien lui-même : le stockage/la recherche vous reviennent (cosinus manuel ou vector store) |

**Ce qu'aucune de ces intégrations n'apporte aujourd'hui** (v0.2.1) : sparse, ColBERT,
fusion hybride RRF. Les trois outils enverront du dense, point final — jusqu'à la v0.3
(roadmap publique, cible fin janvier 2027, non promise). N'écrivez JAMAIS le contraire dans
une annonce : la crédibilité du projet repose sur « dense seulement, c'est dit ».
