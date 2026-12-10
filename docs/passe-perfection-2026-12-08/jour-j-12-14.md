# Jour J — 2026-12-14 : actions ordonnées + textes prêts (consolidation lead, 2026-12-09)

> Fichier unique : tout ce que le jour J exige est ici, dans l'ordre. Sources :
> `strategie-jourj.md` (veille datée + plan actualisé), `agent-30-acquisition.md`
> (textes finaux des plateformes), `LANCEMENT-CHINE.md` (checklist de référence).
> État vérifié le 2026-12-09 ~23:40 : **release v0.2.0 complète (12/12 assets), CI tag
> verte 6/6, notes de release collées, comparative publiée aux README.** Les prérequis
> techniques du lancement sont TOUS satisfaits.

## 0. Garde-fous (jamais violés, jamais)

1. Rien de publié sans : release v0.2.0 complète (12 fichiers) + CI du tag verte + notes collées. ✅ AUJOURD'HUI.
2. Aucun chiffre non mesuré ; chaque chiffre daté + machine (règle STRATEGIE §7).
3. Réponses aux issues/comments en mandarin < 24-48 h ; jamais de star-farming ; l'adoption se mesure en téléchargements/issues/WeChat.

## 0bis. Coordination LICENCE — RÉSOLUE le 2026-12-09/10

La séance licence a committé et publié : **AGPL-3.0-only** (commit 9f81c85) + CONTRIBUTING
(DCO) + THIRD-PARTY-NOTICES + contact double licence (thomas.jingembed@proton.me) ; tag
**v0.2.1** publié (Latest) ; les notes v0.2.0 corrigées en « AGPL-3.0-only (since v0.2.1) ».
Le texte d'issue ci-dessous porte déjà AGPL-3.0. Reste : les 4 assets macOS de v0.2.1
(jambe relancée par le lead le 2026-12-10 — surveiller, repli = assets v0.2.0 identiques).

## 1. Actions AVANT le 12-14 (dès le 12-10)

| # | Action | Qui | État au 2026-12-09 |
|---|---|---|---|
| 1 | **Créer le compte V2EX** (règle ~30 jours + 实名认证 pour poster des liens) | Thomas | ⏳ À FAIRE AU PLUS TÔT (chaque jour compte) |
| 2 | Poster l'issue mcpproxy-go (texte §3 ci-dessous) — compte thomas-jing-embed | Thomas (ou lead sur feu vert) | Prêt ; si miroirs pas encore créés → retirer la parenthèse « mirrors » |
| 3 | Importer le repo sur **Gitee** puis **GitCode** (miroir auto) | Thomas | ⏳ |
| 4 | Remplir la carte du repo GitHub : description + topics + About | Thomas | ⏳ (vide aujourd'hui) |
| 5 | Décider Q1 (docs internes publics : retirer ou garder) | Thomas | ⏳ |
| 6 | Juger le banc ZH (26 paires, `banc-zh.md`) — 10-15 min | Thomas | ⏳ |

## 2. Jour J — 2026-12-14 (dans l'ordre, chaque item = un post indépendant)

1. **HelloGitHub** (soumission) — texte EN+ZH dans `agent-30-acquisition.md` §3.
2. **OSCHINA** (article 开源中国) — plan dans `agent-30-acquisition.md` §5.
3. **掘金** (article) — plan dans `agent-30-acquisition.md` §5.
4. **V2EX** (分享创造) — SI le compte est éligible (~30 jours + 实名) ; sinon cet item passe en ~mi-janvier et l'ordre 1-3 reste inchangé (plan B agent-30 §4.3).
5. Surveiller : issues GitHub (répondre < 24-48 h, mandarin), téléchargements, étoiles — noter chaque signal daté.

**Avant chaque post :** vérifier que la release est toujours complète + CI verte + le lien cible répond.

## 3. Texte final de l'issue mcpproxy-go (prêt à coller)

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
local embedding server (Java 21+/Quarkus, no Python, no Docker, AGPL-3.0,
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
closed-loop ceiling, ≈5.3 texts/s open-loop single stream. 85/85 tests green.
A full same-machine comparative (2026-12-09, 3 scenarios × 3 reps) is
published in the README.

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

⚠ **Correction avant collage** : la parenthèse `(mirrors: Gitee, GitCode; weights on
ModelScope)` n'est vraie qu'une fois les miroirs créés (action 3). Si les miroirs ne
sont pas prêts au moment de poster : retirer `(mirrors: Gitee, GitCode; ` de la parenthèse.

**Après collage** : sans réponse ≥ 7 jours → UNE relance polie unique, puis bascule
docs/PR (garde-fou consigné, agent-30/strategie-jourj).
