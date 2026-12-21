# Jing-Embed (鲸维) — positionnement

*Validé par rapport terrain du 2026-11-23 (recherche écosystème chinois, mandarin + anglais).*
*Compléments concurrents vérifiés le 2026-11-30 (recherche web multi-sources : TEI / Ollama / Xinference — voir section Concurrents) ; Vespa ajouté le 2026-12-10.*
*Stratégie révisée 2026-11-30 : voir docs/STRATEGIE.md — lu systématiquement à chaque discussion produit/stratégie.*

## Le pitch (une phrase)

Le serveur d'embeddings local en un seul binaire que la stack DeepSeek installe depuis Gitee
en une commande — zéro Python, zéro Docker, MCP + OpenAI-compatible, modèles miroirs sur ModelScope.

## L'argument honnête (pas celui de Gemini)

- ❌ « DeepSeek n'a pas d'API embeddings donc il manque une brique » → à moitié faux :
  SiliconFlow et Gitee AI servent bge-m3 gratuitement (re-vérifié 2026-12-07 : conditions durcies, voir STRATEGIE §1), new-api relaye déjà les embeddings.
- ✅ Le vrai marché : les devs qui veulent **offline / privé / sans quota / sans Docker**,
  sur la stack DeepSeek/MCP.
- ✅ La preuve que la brique manque côté MCP léger : mcpproxy-go (430★) route encore en
  **BM25 pur** — le vector search est dans sa roadmap. C'est notre partenaire/pivot potentiel.

## Concurrents (pourquoi on a une place)

| Concurrent | Statut |
|---|---|
| Ollama | leader par défaut (installé partout), généraliste ; sert bge-m3 en **dense seulement** (demande sparse ouverte depuis août 2024, ~46 votes, sans mouvement — vérifié 2026-11-30) ; pas Chine-first, pas MCP |
| TEI (Rust) | mono-binaire de référence ; sert bge-m3 en **dense seulement** — sparse/ColBERT passent par vLLM ou FlagEmbedding (Python) ; 100 % occidental, pas de MCP (vérifié 2026-11-30) |
| Xinference | le standard local chinois, lourd (PyTorch) ; pas de serveur MCP natif officiel constaté — l'accès MCP passe par des tiers (vérifié 2026-11-30) |
| local-embed | jumeau Python 0★, même pitch, install douloureuse — on le bat sur la distribution et l'UX |
| Vespa | plateforme de recherche/ranking (ex-Yahoo) : stocke et classe les 3 sorties M3 (fusion officielle `0,4·dense + 0,2·lexicale + 0,4·max_sim` + BM25) mais encode en **Python** dans son exemple officiel ; Docker + JVM (4-6 Go min) ; MCP = observabilité Cloud ; aucune offre Chine (ajouté 2026-12-10) |

**Notre delta vérifié (2026-12-08, ré-édité 2026-12-21)** : personne ne livre aujourd'hui un seul exécutable sans Python qui sert les **trois sorties** de bge-m3 **et** parle MCP nativement **et** s'authentifie. CrispEmbed (v0.17.21) copie les 3 sorties mais sans MCP ni authentification ; TEI/Ollama/Xinference = dense seul ou MCP absent ; les API cloud = dense seul et les données partent. Depuis v0.2.2 (2026-12-13), Jing-Embed sert dense + sparse + ColBERT via `encoding_format` et fournit la recette RRF k=60 + rerank MaxSim ([docs/recette-hybride.md](docs/recette-hybride.md), [scripts/hybrid.mjs](scripts/hybrid.mjs)) — le rerank est documenté **expérimental** (22/26 vs 26/26, banc-zh 2026-12-19). Vespa (ajouté 2026-12-10) livre bien l'hybride M3 — en plateforme lourde (Docker + JVM, inférence en Python) : le delta reste donc « un seul binaire + MCP + auth » ; ne jamais reformuler en « premier à auto-héberger l'hybride M3 » (faux — Vespa le fait depuis 2024).

## Stack & livraison

- Java 21+ (JDK 25 en dev), Quarkus 3.40.1.2, quarkus-mcp-server-http 2.1.0
- **v1 : fat-jar + jlink/jpackage (JRE embarqué, « un fichier à installer »)** — pas de GraalVM
  natif : ONNX + native image est une douleur documentée (langchain4j#1313, oracle/graal#8431/#8752)
- v2 : GraalVM natif avec risque assumé, ou réévaluation Rust/Go si le mono-binaire vrai devient central

## Modèles

- Défaut : **bge-m3 ONNX int8** (MIT, ONNX officiel fourni dans le repo HF, 1024 dims,
  compatible avec ce que SiliconFlow/Gitee servent — migration sans recalculer les collections)
- Option : **Qwen3-Embedding-0.6B ONNX int8** (Apache-2.0, 32K contexte, conversion communautaire)
- Alternative légère : gte-multilingual-base (Apache-2.0, 768d, fr solide, 305M)
- Pendant le dev : pointer bge-small-zh (95 Mo) pour itérer vite ; le modèle est paramétrable
- Moteur Java : **DJL + ONNX Runtime** (mature, adopté en production par DataHub) — à valider contre inference4j

## État livré — v0.2.3 publiée le 2026-12-15 (dense + sparse + ColBERT en API)

1. Moteur ONNX bge-m3 (DJL/ORT) derrière l'interface `EmbeddingEngine` — livré (int8 par
   défaut, fp32 officiel en option, `hash` pour les smoke tests)
2. Téléchargement du modèle à la demande (HuggingFace par défaut ; miroir ModelScope
   configurable pour le fp32 en Chine, chemin prouvé 2026-12-12)
3. Tests : 125/125 dans v0.2.3, 131/131 sur main (2026-12-20) ; endpoints `/v1/embeddings`,
   `/mcp` (5 outils), benchmark CPU reproductible (`scripts/bench.js`)
4. README_ZH, LICENSE AGPL-3.0-only, releases fat-jar + jpackage (12 assets avec `.sha256`) — livrés

## Lancement Chine

Checklist dans [docs/LANCEMENT-CHINE.md](docs/LANCEMENT-CHINE.md) — en attente de la
vérification « 6 axes » (décision 2026-12-20 : aucune communication avant GO).

Gitee + GitCode en miroir, poids des modèles sur ModelScope → soumission **HelloGitHub** →
article **OSCHINA** + post **V2EX** → 掘金 / Zhihu / CSDN / B站, groupe WeChat/QQ de seed users.
Jamais de star-farming.

## Risques consignés

- GraalVM natif + ONNX : documenté, reporté en v2
- Gratuité durable de SiliconFlow/Gitee AI qui érode l'argument « local »
- Douves fines : le combo « un fichier + MCP natif + trois sorties » est copiable par Ollama/TEI en quelques semaines — la fenêtre technique est limitée, le beachhead Chine doit se prendre vite (consigné 2026-11-30)
- Gitee/GitCode non vérifiables exhaustivement par API (des clones peuvent exister)
- Marque 鲸维 portée par des sociétés chinoises hors logiciel ; « Jing » phonétiquement proche de Jina
- Pivots si ça ne prend pas : brique embeddings de mcpproxy-go ; « Ollama-embeddings Chine-first
  10× plus léger » ; intégrations one-click Dify/FastGPT
