# Strategie-jourj — Veille datée 2026-12-08/09, plan jour J actualisé, checklist LANCEMENT-CHINE vérifiée, issue mcpproxy-go finale

- **Agent** : strategie-jourj (passe perfection Jing-Embed, 2026-12-08, enfant du lead)
- **Rédigé le** : 2026-12-08, 23:40-23:55+01:00 (Paris) — toutes les vérifications API de ce rapport ont eu lieu entre 22:40 et 22:55 UTC
- **Méthode** : API GitHub publique sans token + pages officielles + recherche web datée. Aucune mesure locale, aucun serveur lancé, aucun fichier modifié hors `docs/passe-perfection-2026-12-08/`.
- **Base** : `docs/audit-nuit-2026-12-07/strategie-veille.md`, `docs/passe-jour-2026-12-08/agent-30-acquisition.md`, `docs/passe-jour-2026-12-08/marche-premiere-place.md`, `docs/LANCEMENT-CHINE.md`, `docs/STRATEGIE.md` §5/§7.
- **Fichiers compagnons** : `data/strategie-jourj-veille.json` (données brutes datées).

---

## 0. Synthèse (à lire en premier)

1. **La fenêtre concurrentielle TIENT, point par point, au 2026-12-08 ~22:50 UTC** : aucune nouvelle release TEI (v1.10.1 du 02/12), Ollama (v0.40.21 du 04/12), Xinference (v5.0.0 du 05/12), CrispEmbed (v0.17.21 du 24/11), FastEmbed (v0.9.1 du 24/10) ; issues TEI #141 / Ollama #6230 / #7865 inchangées ; CrispEmbed toujours **0 MCP et 0 auth**. mcpproxy-go : **v0.77.0 stable** publiée le 2026-12-07 19:54 UTC, push quotidien — porte d'entrée idéale.
2. **Le repo répond et est déjà bien avancé** : `github.com/thomas-jing-embed/jing-embed` = Public, créé ce soir 21:46 UTC, licence **Apache-2.0 posée**, README.md + README_ZH.md à la racine, branche `main`, CI **verte** sur main (run #5 success, 22:44 UTC). **Mais la release v0.2.0 publiée à 22:24 UTC est INCOMPLÈTE** : 4 assets (Linux seulement) — Windows/macOS manquants (run #4 rouge sur le smoke windows, fail-fast a annulé macos). Un fix est committé ; re-tag attendu → **rien ne doit être posté avant 6 assets + 6 SHA-256**.
3. **Découverte critique hors mission (M4)** : le repo public contient `docs/passe-jour-2026-12-08/` — dont **agent-30-acquisition.md** (les 5 textes du jour J et le plan B V2EX), la matrice concurrentielle et **securite-rescan.md** (rescan de sécurité interne). Les textes d'acquisition sont donc **lisibles publiquement AVANT le jour J**. Décision lead requise.
4. **V2EX = risque confirmé, plan B validé** : compte ~30 jours + 实名认证 → post du 12-14 quasi exclu. Ordre du jour J inversé : HelloGitHub → OSCHINA → 掘金 → V2EX dès éligibilité (~mi-janvier). Compte V2EX à créer **le 12-09 au matin**.
5. **XMCP (Xinference) précisé** : couche MCP **commerciale** annoncée sur xinference.cn, **0 repo OSS dans org:xorbitsai** (recherche API ce soir). À ne pas confondre avec le framework TypeScript sans rapport `basementstudio/xmcp` (xmcp.dev). Formulation publique correcte : « Xinference OSS (v5.0.0 incluse) sans serveur MCP natif ; couche MCP commerciale XMCP annoncée à part ».
6. **Placeholder résolu (M5)** : `<USERNAME>` = `thomas-jing-embed` (le repo répond, vérifié API 200). Texte final de l'issue prêt (M5), à poster **dès release complète + CI verte** — vraisemblablement le 12-09 si le re-tag passe, sinon 12-10 au plus tard.

---

## M1. Veille datée du jour (état AU 2026-12-08/09, vérifié 22:40-22:55 UTC)

| Projet | Dernière release (publiée UTC) | Activité repo | Issues clés (état, dernière activité) | Delta vs veille du 2026-12-08 | Verdict fenêtre |
|---|---|---|---|---|---|
| **TEI** | v1.10.1 (2026-12-02 18:04) | push 12-08 14:44 | #141 « bge-m3 » **ouverte**, 40 comm., 42 👍, activité 2026-07-18 — inchangée | aucune release ; push du jour ; #141 sans mouvement | **la fenêtre tient** au 2026-12-08 (v1.11 attendue ~fin décembre, à revérifier alors) |
| **Ollama** | v0.40.21 (2026-12-04 03:20) | push 12-08 22:45 | #6230 sparse **ouverte**, activité 2026-10-24 ; #7865 MCP **ouverte** (222 👍, ParthSareen), activité 2026-08-08 — inchangées | aucune release ; 189 635★ (+59/j) ; issues inchangées | **la fenêtre tient** au 2026-12-08 (sparse et MCP natif absents de v0.40.21) |
| **Xinference** | v5.0.0 (2026-12-05 19:32) | push 12-08 17:49 | 0 serveur MCP dans les notes v5.0.0 ; **XMCP = commercial** (xinference.cn), **0 repo OSS** (search org:xorbitsai+xmcp) ; #3253/#3266 not_planned (2025) | aucune release ; XMCP confirmé commercial | **la fenêtre tient** avec la formulation « OSS sans MCP natif ; XMCP commercial à part » |
| **CrispEmbed** | v0.17.21 (2026-11-24 12:43) | dernier push 12-04 00:41 (aucun depuis) | **0 résultat MCP** (search API ce soir) ; README main : « no authentication » écrit noir sur blanc | aucun changement ; cadence ralentie (4 j sans push) | **la fenêtre tient** au 2026-12-08 (MCP + auth toujours absents) |
| **FastEmbed** | v0.9.1 (2026-10-24 18:32) | push 12-08 11:46 | — (bibliothèque Python, hors créneau serveur) | aucune release | la fenêtre tient (à surveiller comme composant) |
| **mcpproxy-go** | **v0.77.0 stable** (2026-12-07 19:54) | push 12-08 16:56 | #31 hybrid **fermée not_planned** 2026-11-24 (inchangée) ; search « embedding » = 6 résultats, aucune issue jing-embed | v0.77.0 stable confirmée par l'API (précision : la veille du matin la datait du 12-08 via newreleases — l'API dit 2026-12-07T19:54:50Z) ; 446★ | **porte ouverte** — mainteneur actif quotidiennement, fenêtre idéale pour notre issue |

Notes M1 :
- **TEI** : v1.10.1 reste la dernière (compat Transformers v5, parsing ORT, CORS Authorization). bge-m3 toujours absent de la liste officielle (vérifié 12-08 par agent-29). Push du jour 14:44 UTC = activité, pas une release.
- **Ollama** : v0.40.21 (Qwen4-35B-A3B, bump llama.cpp) — rien sur sparse/MCP. Les deux issues d'attente restent les douves.
- **CrispEmbed** : le README main continue de se professionnaliser (typed decisions, `/systemone`, C2PA, mode offline) mais reste **sans auth et sans MCP** — notre delta « MCP natif + auth fail-closed + preuve mesurée + Chine » tient.
- **mcpproxy-go** : la v0.77.0 apporte tunnel OAuth distant, review des instructions upstream, stdio bridge — rien sur les embeddings ; #31 reste la seule demande d'embedding-search. Notre issue d'intégration n'est **pas encore postée** (aucune réponse attendue : elle n'existe pas encore).

---

## M2. Signaux de pivot (STRATEGIE §5) — statut au 2026-12-08 ~22:50 UTC

| Signal | Statut | Preuve datée |
|---|---|---|
| Ollama livre le sparse bge-m3 (ou MCP natif) | **ÉTEINT** | #6230 activité 2026-10-24, #7865 activité 2026-08-08, v0.40.21 (12-04) sans les deux — vérifié 2026-12-08 |
| TEI annonce le sparse dans un service | **ÉTEINT** | v1.10.1 (12-02) sans sparse bge-m3 ; #141 inchangée (activité 2026-07-18) — vérifié 2026-12-08 |
| Les API gratuites changent de conditions (quota, prix) | **ALLUMÉ** (allumé le 2026-12-07, inchangé) | SiliconFlow 实名认证 + rate limits fixes au compte ; Gitee AI ¥0,07/M gros lots — re-vérifié 2026-12-08 (agent-29, docs officielles) |
| Le banc d'évaluation révèle une qualité inférieure au fp32 sur certaines langues | **DOCUMENTÉ** (interne, inchangé) | bancs v1/v2 publiés : sel/dissociation 0.44, O(n²) 0.52, hexose 0.61 — les limites sont assumées dans les textes publics, conformément à la règle |

Aucun signal ne déclenche de pivot accéléré ce soir. Le signal ALLUMÉ (cloud) joue déjà dans le pitch (« privé, sans quota, données locales »).

---

## M3. Plan jour J actualisé — actions ordonnées 2026-12-09 → 2026-12-14

État de départ réel (ce soir) : repo **public** avec README/README_ZH/LICENSE/code poussés, licence Apache-2.0 posée, CI verte sur `main`, **release v0.2.0 incomplète (4 assets Linux, Windows/macOS manquants)**, issue mcpproxy-go non postée, miroirs Gitee/GitCode non créés, comptes plateformes non créés, zéro bêta-testeur chinois.

| Jour | Actions (dans l'ordre) | Critère de sortie |
|---|---|---|
| **12-09 (mer, J-5)** | 1. **Re-tag v0.2.0** dès que possible : vérifier la release = **6 assets (Windows, macOS, Linux ×2 formes) + 6 SHA-256** et CI verte. 2. **Créer le compte V2EX le matin** + 实名认证 téléphone + lire/contribuer honnêtement 2-3 fils (l'horloge des 30 jours démarre maintenant). 3. Créer les autres comptes : Gitee, GitCode, HelloGitHub, 掘金, WeChat/QQ (~1 h, Thomas). 4. Scan de secrets de l'historique déjà poussé (grep patterns) + décider de la question « identité Gmail personnelle dans l'historique public » (voir blocages). | Release v0.2.0 **complète** (6+6) ; CI verte ; comptes créés (V2EX 实名 validé) |
| **12-10 (jeu, J-4)** | 1. **Poster l'issue mcpproxy-go** (texte final M5) — seulement si le critère du 12-09 est tenu. 2. Importer sur **Gitee** puis **GitCode** (miroir auto). 3. Remplir la carte du repo : description + topics (vide aujourd'hui). | Issue postée (numéro noté) ; miroirs actifs ; repo card remplie |
| **12-11 (ven, J-3)** | 1. Vérifier README_ZH en tête (déjà fait — il est publié et complet) ; vérifier qu'aucun lien lent en Chine (ModelScope/Gitee/GitCode référencés ✔). 2. **Contacter 1 utilisateur chinois** (V2EX, OSCHINA, issues) et caler l'entretien du 12-12/13. | RDV d'entretien fixé |
| **12-12 (sam, J-2)** | **Entretien Mom Test** 30-45 min (10 questions agent-30 §6, verbatims, zéro pitch) ; intégrer ≤ 3 corrections factuelles aux textes. | 10 réponses verbatim + synthèse 1 page |
| **12-13 (dim, J-1)** | 1. **Test ModelScope depuis un réseau chinois** via l'interviewé/bêta-testeur — sinon marquer le risque et adopter la formulation de repli « 国内可用（尚未在境内网络实测，欢迎反馈） ». 2. Rédiger (sans publier) OSCHINA + 掘金 complets ; préparer la soumission HelloGitHub. | 3 textes finaux ; point ModelScope levé ou reformulé |
| **12-14 (lun, JOUR J)** | Publier **dans l'ordre inversé** : HelloGitHub → OSCHINA → 掘金 → **V2EX seulement si le compte est éligible** (sinon dès ~2026-01-08, sans jamais poster en 推广) ; QR WeChat/QQ seed users dans README_ZH ; répondre en mandarin à tout, < 24-48 h, pendant 2 semaines ; premier bilan chiffré le 2026-12-21 (téléchargements, issues, WeChat — jamais d'étoiles achetées). | Lancement effectif ; backlog de réponses tenu |

**Les 3 garde-fous (réaffirmés, avec l'état de ce soir)** :
1. **Rien de publié sans release v0.2.0 complète + CI verte.** État au 2026-12-08 22:50 UTC : CI main **verte** (run #5), release **incomplète** (4 assets Linux) → garde-fou **non satisfait**, re-tag attendu. Aucun texte (issue mcpproxy-go comprise) ne part avant 6 assets + 6 SHA-256.
2. **Aucun chiffre non mesuré.** Liste autorisée = agent-30 §1 fait n°11 + marche-premiere-place §4. « 免 VPN » n'est pas testé depuis la Chine → formulation de repli prête (agent-30 §4.3). « Le plus rapide du monde » et tout comparatif non mesuré restent interdits (le comparatif Jing-vs-CrispEmbed du README_ZH est daté 2026-12-08, même machine, même protocole — TEI/Ollama annoncés « à mesurer », ne pas extrapoler).
3. **Réponses aux issues en mandarin < 24-48 h** pendant 2 semaines (recette « Frère Baleine ») ; côté mcpproxy-go : une relance polie unique après 7 jours sans réponse, puis bascule docs/PR.

---

## M4. Checklist LANCEMENT-CHINE — vérifiée point par point (aucune modification du fichier)

Preuves datées = API GitHub ce soir (22:40-22:55 UTC) sauf mention.

### §0 Avant de publier

| Item | Verdict | Preuve datée |
|---|---|---|
| Repo public GitHub `jing-embed` | **OK** | Public, créé 2026-12-08 21:46:45 UTC, répond 200 ; 0★/0 fork (normal) ; branche `main` |
| `LICENSE` Apache-2.0 + README_ZH en tête | **OK** | LICENSE 11 357 B à la racine ; champ licence API = apache-2.0 ; README_ZH.md 22 139 B à la racine (avec README.md 22 886 B) |
| Release v0.2.0 : jar + app-image jpackage + SHA-256 | **À FAIRE (incomplète)** | publiée 2026-12-08 22:24:58 UTC : 4 assets = `jing-embed-jar-linux-x64.zip` (96,4 Mo) + `.sha256`, `jing-embed-linux-x64.zip` (156,5 Mo) + `.sha256`. **Windows/macOS absents** — run CI #4 rouge (smoke windows cherchait le launcher dans `bin/` au lieu de la racine app-image, fail-fast a annulé macos) ; fix poussé, run #5 vert, re-tag à faire |
| Config Chine documentée en tête de README_ZH | **OK** | README_ZH publié : table des moteurs avec la ligne ModelScope, section 配置 avec exemple Windows/Linux 免 VPN, note « int8 HF-only → la Chine part sur le fp32 ModelScope » |
| Variante nginx « exposition » (TLS + auth_basic + real_ip) livrée et testée en CI | **À FAIRE / RISQUE** | `docs/deploy/` publié contient : Dockerfile, jing-embed.service, nginx.conf (proximité, CI nginx-e2e), nginx.fleet.conf — **aucun fichier « exposition » visible** (listing API 2026-12-08). La gate STRATEGIE §6 reste ouverte avant toute vitrine publique |
| Révisions de modèles figées sur commit SHA | **OK** | README_ZH : `jingembed.model.revision` = commit SHA fixe par défaut ; `expected-sha256` obligatoire, `allow-unpinned=false` par défaut ; exemple ModelScope = révision `e44369c5` épinglée (avec note « production : retirer allow-unpinned et fixer SHA-256 ») |

### §1 Miroirs

| Item | Verdict | Preuve |
|---|---|---|
| Gitee (import + miroir auto) | **À FAIRE** | non créé (prévu 12-10) |
| GitCode | **À FAIRE** | non créé (prévu 12-10) |
| Poids sur ModelScope | **OK** | BAAI/bge-m3 présent (vérifié 2026-12-07) + documenté en tête de README_ZH |
| Aucun lien lent en Chine | **OK (sous réserve)** | README_ZH oriente la Chine vers ModelScope + miroirs Gitee/GitCode ; les exemples HF portent la note « Chine : utiliser ModelScope » |

### §2 HelloGitHub

| Item | Verdict | Preuve |
|---|---|---|
| Conditions (actif, README EN+ZH, licence, v0.2.0 utilisable) | **Presque OK** | actif ✔ (commits du jour), README EN+ZH ✔, licence ✔ ; « v0.2.0 utilisable » = **incomplet tant que la release n'a pas 6 assets** |
| Pitch une phrase | **OK** | agent-30 §3, prêt |
| Démo 5 min B站/YouTube | **À FAIRE** | jamais produite (optionnel, à ne pas bloquer la soumission dessus) |

### §3 Lancement jour J

| Item | Verdict | Preuve |
|---|---|---|
| Article OSCHINA 源计划 | **À FAIRE** | plan agent-30 §5.1 ; rédaction 12-13, publication 12-14 |
| Post V2EX 分享创造 | **RISQUE** | texte prêt (agent-30 §4) mais compte ≥ 30 jours + 实名 pour les liens → post du 12-14 quasi exclu ; ordre inversé validé |
| Article 掘金 | **À FAIRE** | plan agent-30 §5.2 ; rédaction 12-13 |
| Groupe WeChat/QQ seed users (QR dans README_ZH) | **À FAIRE** | comptes WeChat/QQ à créer (12-09) ; QR absent du README_ZH publié |
| Réponses mandarin < 24-48 h (2 semaines) | **ENGAGEMENT À TENIR** | garde-fou n°3, démarre au premier commentaire public |

### §4 Jamais

| Item | Verdict | Preuve |
|---|---|---|
| Jamais de star-farming | **OK (discipline)** | 0★, aucun achat ; adoption = téléchargements/issues/WeChat |
| Jamais de promesse non mesurée | **OK** | textes agent-30 conformes (chiffres datés + machine) ; README_ZH chiffres tous datés ; « le plus rapide » interdit |
| Jamais de sortie sans test ModelScope depuis la Chine (ou bêta-testeur) | **RISQUE OUVERT** | aucun test réseau chinois, aucun bêta-testeur recruté au 12-08 soir ; plan 12-13 (test via l'interviewé) ou formulation de repli |

### Constats additionnels de la vérification (hors checklist, à traiter par le lead)

1. **Docs internes publiés dans le repo public** : `docs/passe-jour-2026-12-08/` contient `agent-30-acquisition.md` (les 5 textes du jour J + le plan B V2EX + les risques), `marche-premiere-place.md`, `securite-rescan.md` (audit sécurité interne), `roadmap-h1-2026.md`, `agent-28-fleet.md`, etc. → **les textes d'acquisition sont lisibles avant le jour J** et l'audit sécurité interne est public. Recommandation : retirer ces fichiers du repo public avant le 12-14 (les garder en local) — décision lead.
2. **Docs stratégiques publics** : `docs/STRATEGIE.md`, `docs/LANCEMENT-CHINE.md`, `docs/PLAN-PRODUCTION.md`, `docs/POSITIONNEMENT.md`, `docs/EXIGENCES-PERFORMANCE.md` sont aussi publiés — à arbitrer (certains sont assumés, d'autres révèlent le plan interne).
3. **Carte du repo vide** : `description: null`, `topics: []` — à remplir avant le jour J (découverte organique).
4. **Identité git** : les commits antérieurs (~jusqu'à 22:08 UTC) portent l'adresse **Gmail personnelle** comme auteur — elle est désormais **visible dans l'historique public**. À partir du tag v0.2.0, l'identité noreply GitHub est utilisée. Décision : accepter (historique transparent) ou réécrire (déconseillé : le repo est déjà public et la réécriture casse la preuve d'antériorité).
5. **README_ZH honnête** : le comparatif Jing/CrispEmbed/ORT publié est daté 2026-12-08, même machine, même protocole, avec « TEI/Ollama : pas encore mesuré » — conforme aux règles ; rien à corriger.

---

## M5. Placeholder vérifié + texte final de l'issue mcpproxy-go

**Placeholder** : `<USERNAME>` = **`thomas-jing-embed`** — confirmé par l'API : `GET /repos/thomas-jing-embed/jing-embed` → HTTP 200, `full_name: thomas-jing-embed/jing-embed`, contenu racine visible (README, LICENSE, code). Le lien du texte de l'issue répond donc déjà.

**Date de posting recommandée** : **dès que la release v0.2.0 est complète (6 assets + 6 SHA-256) et la CI verte** — au 2026-12-08 22:50 UTC ce n'est pas encore le cas (4 assets Linux). Concrètement : le 2026-12-09 si le re-tag réussit, sinon jeudi 2026-12-10 au plus tard (plan initial). **Ne pas poster avant.**

**Texte final prêt à coller** (= agent-30 §2.2, substitution unique appliquée sur la ligne Repo) :

- **Title** : `[Feature]: Optional local embedding backend — Jing-Embed (upstream MCP server today, zero code)`
- **Which edition?** : `Both / not sure`
- **Checklist** : ☑ `I searched existing issues and discussions for a similar request`

```text
### Problem / motivation

I read the hybrid-search roadmap post (2026-03-19) and the decision to keep
tool search on BM25 for now (issue #31, closed 2026-11-24). This request
respects that decision: it does not propose replacing BM25, embedding a model
into MCPProxy, or sending tool descriptions to a hosted API.

For MCPProxy users who do want local embeddings, Jing-Embed is a single-binary
local embedding server (Java 21+/Quarkus, no Python, no Docker, Apache-2.0,
no telemetry) that serves BAAI/bge-m3 (dense, 1024 dims) over OpenAI-compatible
REST (/v1/embeddings) and exposes a native MCP server (/mcp, tools: embed,
similarity). Today it serves the dense output; sparse/ColBERT outputs and a
hybrid RRF recipe are the next items on its public roadmap.
Repo: https://github.com/thomas-jing-embed/jing-embed
(mirrors: Gitee, GitCode; weights on ModelScope).

### Proposed solution

Two integration levels, in order of effort:

1. Works today, zero code on your side. Jing-Embed is a standard MCP server
   (Streamable HTTP), so a user can add it as an upstream server in MCPProxy
   and get embed + similarity in any connected client, computed locally —
   nothing sent off the machine. Maybe a line in the docs is all it takes.
   (Exposed beyond loopback, Jing-Embed requires a bearer token on REST and
   MCP; MCPProxy's upstream header support covers that.)
2. Optional jingembed backend, only if/when hybrid search ships. Add
   embedding_model: jingembed (with base_url) next to the planned
   local|openai|ollama options. The REST side is OpenAI-compatible, so it may
   already work through an OpenAI-shaped backend with a custom base URL —
   happy to verify end to end.

Measured on a modest CPU (AMD Ryzen 5 7520U, 16 GB RAM, bge-m3 int8, figures
published in the repo): ~134 ms p50 per short text (solo), ~9.3 texts/s
closed-loop ceiling, ≈5.3 texts/s open-loop single stream. 48/48 tests green.

### Alternatives considered

- Hosted embedding API — rejected in #31 (tool descriptions leave the
  machine); Jing-Embed keeps everything local.
- Embedding a model into MCPProxy — rejected in #31 (disk, slower first
  start, re-indexing); Jing-Embed is an opt-in external process, so the
  MCPProxy binary stays lean and first start is unchanged.
- Doing nothing — fully valid; level 1 above already works without any
  change.

Happy to adapt this to whatever direction you prefer, including preparing a
PR (backend + docs + tests) following your spec-driven workflow.
Thanks for MCPProxy!
```

**Une correction recommandée avant collage** : la parenthèse « (mirrors: Gitee, GitCode; weights on ModelScope) » n'est vraie qu'une fois les miroirs créés. Deux options : créer Gitee/GitCode le 12-10 **avant** de poster, ou retirer la parenthèse. (Les poids ModelScope, eux, sont vérifiés.)

**Après collage** : sans réponse ≥ 7 jours → UNE relance polie unique, puis bascule docs/PR (garde-fou consigné).

---

## Blocages / questions (pour le lead)

1. **Release v0.2.0 incomplète** (4 assets Linux ; Windows/macOS en attente de re-tag). Bloquant pour l'issue mcpproxy-go et pour toute publication. À surveiller en priorité le 12-09 au matin.
2. **Docs internes exposés dans le repo public** — notamment `docs/passe-jour-2026-12-08/agent-30-acquisition.md` (textes jour J + plan B V2EX), `marche-premiere-place.md`, `securite-rescan.md`. À retirer du repo public avant le 12-14 ? (Fichier à décider : tout `docs/passe-jour-2026-12-08/`, voire `docs/STRATEGIE.md`/`PLAN-PRODUCTION.md`.)
3. **V2EX** : compte à créer immédiatement (12-09 matin) + 实名认证 + participation honnête ; le post du 12-14 est quasi exclu (30 jours) → ordre inversé confirmé, V2EX vers ~mi-janvier, jamais en 推广.
4. **Aucun bêta-testeur chinois** et config ModelScope jamais testée depuis la Chine → formulation « 免 VPN » à remplacer par la version conditionnelle si le test du 12-13 n'a pas lieu.
5. **XMCP** : formulation publique à verrouiller (« OSS sans MCP natif ; XMCP commercial annoncé, pas de repo OSS ») — et ne pas confondre avec le framework TypeScript `basementstudio/xmcp` (sans rapport).
6. **Identité Gmail personnelle** visible dans l'historique public (commits antérieurs à 22:08 UTC) — décision acceptation/rewrite (rewrite déconseillé, preuve d'antériorité en jeu).
7. **Carte du repo vide** (description/topics) — cosmétique à faire avant le jour J.
8. **Variante nginx « exposition »** (TLS + auth_basic + real_ip) : non trouvée dans `docs/deploy/` publié — gate STRATEGIE §6 à lever avant toute vitrine publique (à confirmer avec l'audit infra).

## Fichiers produits (cette mission)

- `docs/passe-perfection-2026-12-08/strategie-jourj.md` (ce rapport)
- `docs/passe-perfection-2026-12-08/data/strategie-jourj-veille.json` (données brutes datées)

Aucune autre écriture ; aucun serveur lancé ; aucune mesure locale ; aucun secret en clair.
