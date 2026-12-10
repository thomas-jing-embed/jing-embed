# Démo vidéo 5 minutes — Jing-Embed (B站 / YouTube) : script complet

*Rédigé le 2026-12-10. Timeline seconde par seconde, commandes exactes,
sous-titres ZH par segment, liste de préparation. La vidéo sert à
HelloGitHub (champ optionnel), au README et aux posts. Rien n'est improvisé :
une répétition sèche complète est obligatoire avant l'enregistrement.*

---

## 0. Préparation (la veille du tournage, ~1 h)

### 0.1 Machine propre

- Machine dédiée au tournage : VM neuve ou **nouveau profil utilisateur
  Windows** (aucune fenêtre personnelle, aucun secret à l'écran).
- Désactiver les notifications, masquer la barre des tâches, fond d'écran uni,
  terminal en police ≥ 16 pt, thème sombre.
- Vérifier qu'aucun autre programme ne tourne (CPU libre = latences propres).

### 0.2 Pré-télécharger le binaire ET le modèle (le point critique)

Le téléchargement du modèle int8 fait **~570 Mo** : il ne doit PAS apparaître
en direct (2 min de barre de progression tuent la démo).

```powershell
# 1. Binaire (v0.2.1 = Latest au 2026-12-10 — vérifier le jour J sur la page
#    Releases et adapter la version si une release plus récente est sortie)
#    URL : https://github.com/thomas-jing-embed/jing-embed/releases/download/v0.2.1/jing-embed-windows-x64.zip
# 2. Décompresser
Expand-Archive -Path .\jing-embed-windows-x64.zip -DestinationPath .\jing-embed
# 3. Premier démarrage OFF CAMERA → déclenche le téléchargement du modèle int8
.\jing-embed\jing-embed.exe
#    … attendre la ligne « Jing-Embed ready » dans la console, puis Ctrl+C.
```

- **Vérifier la structure** : `.\jing-embed\jing-embed.exe` existe à la racine
  du dossier décompressé (c'est ce qu'on montrera à l'écran).
- **Optionnel (segment 5, chemin Chine)** : pré-télécharger AUSSI le fp32 via
  ModelScope (~2,3 Go, ~5-30 min selon le débit) avec la config du §5 — sinon
  le segment 5 se filme en mode « explication des commandes » sans exécution.
- **Échauffement pour latences propres à l'écran** (le p99 baisse de −38 %
  après 50 requêtes — mesuré 2026-12-07) : serveur lancé, exécuter une boucle
  de 50 curl avant le tournage, puis garder le serveur fermé ; au tournage,
  redémarrer le serveur (modèle en cache → « Jing-Embed ready » en ~10-20 s).

### 0.3 Outillage d'enregistrement

- **OBS Studio** : capture d'écran 1080p, 30 fps, micro séparé ; réglage du
  niveau voix AVANT (test 30 s).
- Pas de visage requis (écran + voix), ou caméra en coin si souhaité.
- Chrono de 5 min visible pour le découpage ; les segments se ré-enregistrent
  individuellement.

### 0.4 Répétition sèche (obligatoire)

Filmer un run complet sans enregistrement : chronométrer chaque segment,
ajuster les textes si un segment déborde. Les 5 min sont TENDUS : viser
4 min 45 s filmées.

---

## 1. Timeline seconde par seconde (300 s)

### SEGMENT 1 — 0:00 → 0:20 (20 s) : titre + problème

| Temps | Écran | Voix / action |
|---|---|---|
| 0:00 | Titre plein écran : « Jing-Embed（鲸维）— 本地 Embedding 服务器 · 5 分钟上手 » | « 大家好，这是鲸维 Jing-Embed，一个本地 Embedding 服务器。5 分钟，从零到 MCP。 » |
| 0:10 | Carton problème : « DeepSeek 没有 Embeddings API · Python/Docker 太重 · 数据要留在本机 » | « DeepSeek 没有 Embeddings API；装 Python、PyTorch、Docker 又太重；数据最好留在本机。这就是 Jing-Embed 解决的问题。 » |

**Sous-titres ZH segment 1** :
```
鲸维 Jing-Embed：本地 Embedding 服务器，5 分钟上手。
DeepSeek 没有 Embeddings API；装 Python / Docker 太重；数据要留在本机。
```

### SEGMENT 2 — 0:20 → 1:05 (45 s) : installation

| Temps | Écran | Action/voix |
|---|---|---|
| 0:20 | Page GitHub Releases (v0.2.1, badge Latest, 12 assets visibles) | « 从 GitHub Releases 下载对应平台的 zip。这里已经提前下载好了。 » |
| 0:35 | Dossier Téléchargements avec `jing-embed-windows-x64.zip` (147 Mo) | « 解压后约 217 MB，里面内置了 JRE——不需要装 Java、Python、Docker。 » |
| 0:45 | Terminal PowerShell : `Expand-Archive -Path .\jing-embed-windows-x64.zip -DestinationPath .\jing-embed` | exécuter |
| 0:55 | `dir .\jing-embed` → `jing-embed.exe` + dossier runtime visibles | « 一个 exe，双击或命令行直接跑。 » |

**Sous-titres ZH segment 2** :
```
从 GitHub Releases 下载对应平台的 zip（已提前下载）。
解压后约 217 MB，内置 JRE：不需要安装 Java、Python 或 Docker。
```

### SEGMENT 3 — 1:05 → 1:40 (35 s) : premier démarrage

| Temps | Écran | Action/voix |
|---|---|---|
| 1:05 | `.\jing-embed\jing-embed.exe` → console | exécuter |
| 1:15 | Logs : modèle épinglé (commit SHA + SHA-256 vérifiés) → ligne « Jing-Embed ready » | « 启动时校验模型指纹：commit SHA 加 SHA-256 双重固定，对不上拒绝启动。模型已提前下载到缓存，所以启动很快。 » |
| 1:30 | Zoom ligne `listening on 127.0.0.1:8848` | « 默认只监听本机 127.0.0.1，端口 8848。 » |

**Sous-titres ZH segment 3** :
```
启动即校验模型指纹（commit SHA + SHA-256），不匹配拒绝启动。
模型已缓存，启动很快；默认只监听 127.0.0.1:8848。
```

### SEGMENT 4 — 1:40 → 2:30 (50 s) : curl REST (cœur de la démo)

| Temps | Écran | Action/voix |
|---|---|---|
| 1:40 | `curl -s http://127.0.0.1:8848/v1/health` → `{"status":"ok","model":…,"dimension":1024}` | exécuter, commenter le JSON |
| 1:55 | `curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"你好，世界"}'` → vecteur 1024 dims (affichage tronqué) | exécuter ; « 一条中文文本 → 一个 1024 维向量，OpenAI 兼容格式，现有代码直接替换。 » |
| 2:10 | Deuxième appel : `-d '{"input":"hello world"}'` puis (optionnel) `{"input":["你好，世界","hello world"]}` (liste = un seul batch) | « 支持字符串或列表，一个请求一个 batch。 » |
| 2:25 | Carton chiffres datés : « 单条 p50 ≈ 134 ms（2026-11-30，Ryzen 5 7520U 纯 CPU）· 数字全部可复现 scripts/bench.js » | « 实测数字都带日期、带机器，仓库里可复现。 » |

**Sous-titres ZH segment 4** :
```
curl 健康检查 → 1024 维模型在线。
一条文本 → 一个向量：OpenAI 兼容格式，现有代码可直接替换。
实测数字带日期、带机器，全部可复现。
```

### SEGMENT 5 — 2:30 → 3:40 (70 s) : MCP dans un client IA (Cline)

| Temps | Écran | Action/voix |
|---|---|---|
| 2:30 | VS Code + extension Cline → réglages MCP Servers | « 现在接 MCP：打开任意 MCP 客户端，这里用 Cline。 » |
| 2:40 | Coller la config : `{"mcpServers":{"jing-embed":{"transportType":"streamable-http","url":"http://127.0.0.1:8848/mcp"}}}` | coller + valider |
| 2:55 | Cline liste les outils : `embed` et `similarity` | « 两个工具出现了：embed 和 similarity。 » |
| 3:05 | Message à l'agent : « 这两句话意思是不是一样：“今天天气很好” 和 “外面阳光明媚”？用 similarity 工具回答。 » | envoyer |
| 3:15 | L'agent appelle `similarity` (visible dans l'interface) → score réel (ex. 0.87) | « 它自己调了 similarity，拿到 0.87 —— 数值以当天实际返回为准，绝不后期改。 » |
| 3:30 | L'agent répond en langage naturel | « 向量在本地算，文本没离开这台机器。 » |

*Note d'honnêteté : la valeur du score dépend du run — ne jamais truquer le
chiffre à l'écran ; si le résultat est décevant (ex. 0.6), le montrer quand
même et commenter : « 阈值用法见 README/guide ». La crédibilité est le produit.*

**Sous-titres ZH segment 5** :
```
MCP 端点 /mcp：Cline 直接连接，工具 embed、similarity。
Agent 自动调用 similarity 比较两句话；向量在本地计算，文本不出机器。
```

### SEGMENT 6 — 3:40 → 4:30 (50 s) : chemin Chine + limites honnêtes

| Temps | Écran | Action/voix |
|---|---|---|
| 3:40 | Terminal : les 5 variables d'environnement ModelScope (README_ZH §配置) : `JINGEMBED_MODEL_BASE_URL=https://modelscope.cn` / `JINGEMBED_MODEL_REPO=BAAI/bge-m3` / `JINGEMBED_MODEL_REVISION=e44369c5` / `JINGEMBED_MODEL_FILE=onnx/model.onnx` / `JINGEMBED_MODEL_EXTRA_FILES=…` | « 中国大陆：配置 ModelScope 镜像，模型走官方 fp32（约 2.3 GB），下载后完全离线，免 VPN。 » *(si le fp32 a été pré-téléchargé : le montrer démarrer réellement)* |
| 4:05 | Carton « 诚实的现状 » : ① 今天 API 只出 dense（sparse/ColBERT 在路线图）② GPU 未实测不吹 ③ TEI 未实测，「最快」不宣称 | « 诚实说现状：今天 API 只提供 dense 向量，稀疏和 ColBERT 在路线图上；GPU 没实测；TEI 还没对比过——所以我不说“最快”。 » |
| 4:25 | README_ZH visible (repo) | « 中文文档 README_ZH，代码镜像 Gitee / GitCode。 » |

**Sous-titres ZH segment 6** :
```
中国大陆：配置 ModelScope 镜像 → 官方 fp32 模型，下载后完全离线。
诚实现状：API 目前只出 dense；GPU 与 TEI 未实测，不宣称「最快」。
```

### SEGMENT 7 — 4:30 → 5:00 (30 s) : outro

| Temps | Écran | Action/voix |
|---|---|---|
| 4:30 | Carton final : repo URL `github.com/thomas-jing-embed/jing-embed` + « AGPL-3.0 · 欢迎 issues / PR · 数据不出本机 » | « 仓库地址在这里。AGPL-3.0 开源，欢迎提 issue、交 PR，尤其是中国大陆网络环境下的实测反馈。 » |
| 4:50 | Fondu noir | — *(AUCUNE demande d'étoiles, jamais — règle star-farming)* |

**Sous-titres ZH segment 7** :
```
AGPL-3.0 开源。欢迎 issue、PR，欢迎中国大陆网络环境下的实测反馈。
```

---

## 2. Commandes exactes (récapitulatif à coller dans un fichier de tournage)

```powershell
# SEGMENT 2 — installation
Expand-Archive -Path .\jing-embed-windows-x64.zip -DestinationPath .\jing-embed

# SEGMENT 3 — démarrage
.\jing-embed\jing-embed.exe

# SEGMENT 4 — REST
curl -s http://127.0.0.1:8848/v1/health
curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"你好，世界"}'

# SEGMENT 5 — config MCP Cline (collée dans l'extension)
{"mcpServers":{"jing-embed":{"transportType":"streamable-http","url":"http://127.0.0.1:8848/mcp"}}}

# SEGMENT 6 — config Chine (ModelScope, fp32) — à montrer, exécution optionnelle
$env:JINGEMBED_MODEL_BASE_URL='https://modelscope.cn'
$env:JINGEMBED_MODEL_REPO='BAAI/bge-m3'
$env:JINGEMBED_MODEL_REVISION='e44369c5'
$env:JINGEMBED_MODEL_FILE='onnx/model.onnx'
$env:JINGEMBED_MODEL_EXTRA_FILES='onnx/model.onnx_data,tokenizer.json,sentencepiece.bpe.model'
$env:JINGEMBED_MODEL_ALLOW_UNPINNED='true'   # 快速上手专用，生产环境要固定 SHA-256
```

---

## 3. Liste de contrôle finale avant publication de la vidéo

1. Aucun secret/identité personnelle à l'écran (identité publique : « Thomas
   Jing » si crédité, jamais le nom réel).
2. Tous les chiffres affichés à l'écran sont ceux du README (datés + machine) ;
   aucun chiffre inventé, aucun « plus rapide ».
3. Le score `similarity` montré est celui réellement obtenu au tournage.
4. La version du binaire montrée = release Latest du jour (vérifiée 12/12
   assets le matin même).
5. Aucune demande d'étoiles nulle part (cartons, voix, description vidéo).
6. Description vidéo (B站/YouTube) : repo + README_ZH + « 数字全部可复现 »
   + pas de lien d'affiliation.
7. Déposer le lien final dans `soumission-hellogithub.md` (champ vidéo,
   placeholder A-REMPLACER-LIEN-BILIBILI-OU-YOUTUBE) et le communiquer au
   lead pour les posts.
