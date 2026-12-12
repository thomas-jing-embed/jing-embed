# Marche 4 — crochets d'écosystème : rapport de synthèse

*Rédigé le 2026-12-12 (passe Excellence, session relancée — le premier essai du 12/12 avait
été interrompu sans rien livrer). Agent : crochets-agent. Livrables de la marche :
[guides-dify-fastgpt-langchain.md](guides-dify-fastgpt-langchain.md),
[demo-rag-5min.md](demo-rag-5min.md), [rag-demo.mjs](rag-demo.mjs).*

---

## 1. Verdict (10 lignes)

1. Les trois crochets (Dify, FastGPT, LangChain) sont **réellement réalisables aujourd'hui**
   via l'interface OpenAI-compatible `POST /v1/embeddings` — aucun n'exige de code Jing-Embed
   supplémentaire.
2. **Dify est le chemin le plus propre** : un type de provider « OpenAI-API-compatible »
   existe nativement (vérifié contre la v1.21.0, sortie le 2026-12-11) — 3 champs, 8 étapes.
3. **FastGPT a changé de méthode** : l'ancien tutoriel « one-api séparé » est périmé ; depuis
   v4.8, le gateway **AI Proxy intégré** fait le travail (v4.18.1 vérifiée 2026-12-12) — mais
   la documentation ZH courante reste pleine d'exemples legacy, c'est une vraie friction
   utilisateur.
4. **LangChain fonctionne mais casse ses API en continu** : `openai_api_base` → `base_url`
   (Python), `configuration.baseURL` (JS), Node ≥ 22 exigé par @langchain/openai 1.8.8 —
   les guides **épinglent les versions** (1.8.9 / 1.8.8) pour rester vrais dans 6 mois.
5. **Le piège n°1 n'est pas dans nos mains** : c'est le réseau Docker — `127.0.0.1` vu depuis
   un conteneur Dify/FastGPT n'est pas votre machine. Les guides le traitent explicitement
   (`host.docker.internal` / IP LAN + jeton + nginx).
6. **Dify Cloud (SaaS) ne peut physiquement pas joindre un serveur local** — dit franchement
   dans le guide, au lieu de laisser l'utilisateur échouer.
7. **Aucune des trois intégrations n'apporte sparse/ColBERT/RRF** : tout est dense v0.2.1,
   et chaque guide le répète — la roadmap v0.3 (cible fin janvier 2027) n'est jamais présentée
   comme livrée.
8. **La démo RAG de 5 min est scriptée seconde par seconde** (démarre serveur déjà lancé,
   cohérente avec demo-5min.md) et son script `rag-demo.mjs` est validé : `node --check` OK +
   selftest 10/10 PASS (zéro réseau).
9. **Rien n'a été promis sans mesure** : aucun chiffre de performance dans les guides ; les
   scores de la démo sont ceux du run réel, jamais truqués.
10. **Limite assumée** : les pas-à-pas n'ont PAS été exécutés sur des instances réelles de
    Dify/FastGPT (aucune installée dans le périmètre) — chaque menu porte sa source datée et
    la liste « à vérifier » du §5. Honnête, mais à tester avant d'annoncer « testé ».

## 2. Les trois intégrations en un tableau

| Intégration | Prérequis côté utilisateur | Effort utilisateur | Points de friction |
|---|---|---|---|
| **Dify** (v1.21.0) | Dify **auto-hébergé** (Docker) ; Jing-Embed lancé ; jeton seulement si `allow-remote` | **Faible** : 8 clics + 3 champs (`endpoint`, `key`, `model`) + choix du modèle d'embedding par défaut | SaaS Cloud inutilisable avec un serveur local ; réseau Docker (`host.docker.internal`) ; menus qui changent à chaque release ; permission `configure-models` (admins seulement) |
| **FastGPT** (v4.18.1) | FastGPT ≥ v4.8 (AI Proxy intégré) ; Jing-Embed lancé | **Moyen** : canal OpenAI + modèle custom `bge-m3` + test + activation | Tutoriels legacy (one-api séparé, config.json) qui égarent ; réseau Docker idem ; config par fichier qui écrase toute la configuration |
| **LangChain** (Python 1.8.9 / JS 1.8.8) | Python ≥ 3.11 ou Node ≥ 22 ; un package pip/npm | **Faible pour le snippet** (5 lignes), **moyen pour un RAG complet** (le stockage/recherche vous revient) | API en mouvement permanent (noms de params, Node ≥ 22) ; piège `base_url` (Python) vs `configuration.baseURL` (JS) ; aucun vector store inclus — cosinus manuel (cf. `rag-demo.mjs`) |

## 3. Vérifications web datées (toutes consultées le 2026-12-12)

| Fait vérifié | Résultat | Source + date du contenu |
|---|---|---|
| Dernière release Dify | **v1.21.0**, publiée 2026-12-11 | https://github.com/langgenius/dify/releases (API GitHub, 2026-12-12) |
| Menus Dify (provider OpenAI-API-compatible, champs endpoint/key, types LLM+Embedding) | cohérents sur 3 sources ; docs officielles réorganisées en « Integrations → Model Providers » | https://docs.dify.ai/en/cloud/use-dify/workspace/model-providers ; https://github.com/18534516725/llm-api-setup-guides/blob/main/guides/self-hosted/dify.md ; https://cloud.tencent.cn/developer/article/2771454 |
| Dernière release FastGPT | **v4.18.1**, publiée 2026-12-10 (doc officielle annonce aussi 4.19.x) | https://github.com/labring/FastGPT/releases/tag/v4.18.1 (API GitHub, 2026-12-12) |
| Méthode FastGPT actuelle | AI Proxy intégré ; Admin → System Resources → System Models → Model Channels → Add Channel → Protocol « OpenAI » → Proxy URL (BaseUrl) → API Key ; le chemin one-api séparé reste documenté (legacy) | https://doc.fastgpt.io/en/docs/self-host/config/model/intro (2026-12-12) ; https://doc.fastgpt.io/zh-CN/docs/self-host/custom-models/m3e (legacy) |
| LangChain Python : classe + param d'adresse | `OpenAIEmbeddings(model, api_key, base_url)` ; `openai_api_base` = ancien nom accepté ; ordre de résolution : kwarg → `OPENAI_API_BASE` → `OPENAI_BASE_URL` | https://docs.langchain.com/oss/python/integrations/embeddings/openai ; https://reference.langchain.com/python/langchain-openai/embeddings/base/OpenAIEmbeddings |
| langchain-openai (PyPI) | **1.8.9**, release le 2026-12-12, Python ≥ 3.11 | https://pypi.org/project/langchain-openai/ |
| LangChain JS : classe + param d'adresse | `new OpenAIEmbeddings({ model, apiKey, configuration: { baseURL } })` | https://docs.langchain.com/oss/javascript/integrations/embeddings/openai |
| @langchain/openai (npm) | **1.8.8**, **Node ≥ 22** | https://registry.npmjs.org/@langchain/openai/latest |
| API DeepSeek (pour la démo RAG) | base URL `https://api.deepseek.com`, modèles `deepseek-flash` / `deepseek-v4-pro`, format OpenAI-compatible | https://api-docs.deepseek.com/ (2026-12-12) |
| Faits internes réutilisés (non re-vérifiés ici) | endpoints, jeton `allow-remote`, nginx.conf, dense-only v0.2.1, roadmap v0.3 | README.md / README_ZH.md / docs/deploy/nginx.conf du repo (lus le 2026-12-12) |

## 4. Risques (à surveiller, datés)

1. **Dify change ses menus à chaque release** (1.21.0 est sortie le 2026-12-11 — la veille
   de ce rapport). Le guide épinglant les noms de menus + la date, prévoir une re-vérification
   avant toute annonce publique « compatible Dify ».
2. **FastGPT dépend de son gateway AI Proxy** (successeur embarqué de one-api). Si une future
   version durcit la config par fichier ou modifie l'admin, le chemin §2.2 bouge ; les
   tutoriels ZH legacy continueront d'induire en erreur (one-api séparé). Surveiller les
   release notes FastGPT à chaque sortie.
3. **LangChain casse ses API régulièrement** : la fenêtre de validité des snippets est la
   version épinglée (langchain-openai 1.8.9, @langchain/openai 1.8.8). Ne jamais publier
   « compatible LangChain » sans version. À noter : Node ≥ 22 exigé côté JS — un utilisateur
   sur Node 18 échouera à l'installation.
4. **Réseau Docker** : c'est le motif d'échec le plus probable côté utilisateur, et il ne
   dépend pas de nous. Les guides le traitent, mais tout test réel devra le valider sur
   Windows ET Linux.
5. **L'argument « local » face aux API cloud gratuites** (SiliconFlow/Gitee AI) : Dify et
   FastGPT proposent des providers cloud d'embeddings en 2 clics — notre différenciateur
   reste « zéro Python/Docker + données locales + MCP natif », pas la simplicité du branchement.
6. **Ollama est déjà présent dans Dify/FastGPT comme provider local** : un utilisateur qui a
   Ollama n'a aucune raison de nous brancher aujourd'hui (dense seulement, Ollama le fait
   aussi). Le crochet devient décisif quand la v0.3 (sparse/ColBERT/RRF) arrive — les guides
   posent le socle maintenant pour que la v0.3 s'y branche en une ligne.

## 5. Hors périmètre (consigné, pas oublié)

- Issue/PR **mcpproxy-go** (canal n°1 selon STRATEGIE §2.4) — marche distincte.
- Recette **Vespa** (remplacer FlagEmbedding/Python par Jing-Embed dans leur exemple M3) —
  candidat naturel de la v0.4, non traité ici.
- Benchmarks, comparaisons de vitesse, qualité int8/fp32 — déjà couverts par le README.
- Documentation v0.3/v0.4 (sparse, ColBERT, RRF) : mentionnée comme roadmap, jamais décrite.
- Traductions ZH des guides (les vidéos ont leurs sous-titres ZH, les guides sont en FR) —
  à faire si le lancement Chine confirme la demande.

## 6. À vérifier (avant toute annonce publique « intégrations testées »)

1. Exécuter le guide Dify pas-à-pas sur une instance Dify Community Edition réelle
   (Docker Desktop suffit) et photographier chaque écran — valider les intitulés exacts
   (OpenAI-API-compatible, System Model Settings) sur la v1.21.0.
2. Idem FastGPT v4.18.1 (docker-compose officiel) : valider « Admin → System Resources →
   System Models → Model Channels → Add Channel » et le batch test sur `bge-m3`.
3. Tester le chemin Docker réel : `host.docker.internal` depuis un conteneur vers un
   Jing-Embed lancé sur l'hôte (Windows) ; Linux : `extra_hosts` + `allow-remote` + jeton.
4. Valider les deux snippets LangChain sur Python 3.11+ et Node 22 avec un vrai serveur
   (vérifier que `len(v) == 1024`).
5. Tourner la démo RAG une fois (répétition sèche) : vérifier les scores réels des 4 requêtes
   et la réponse DeepSeek avec le corpus intégré ; ajuster le commentaire §4 de la vidéo si
   le classement réel diffère.
6. Re-vérifier le jour de toute publication : dernière release Dify et FastGPT, dernières
   versions langchain-openai/@langchain/openai, modèles DeepSeek sur api-docs.deepseek.com.
