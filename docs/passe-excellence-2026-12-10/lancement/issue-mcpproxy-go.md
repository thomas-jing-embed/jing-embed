# Issue mcpproxy-go — texte FINAL prêt à poster (corrigé 2026-12-10)

**À poster par : Thomas, depuis le navigateur, connecté au compte `thomas-jing-embed`**
(2 minutes — ne PAS poster depuis un autre compte : règle d'identité, aucun lien nom réel ↔ projet).
**Repo cible** : https://github.com/smart-mcp-proxy/mcpproxy-go/issues/new/choose → template *Feature request*.

## Champs

| Champ | Valeur |
|---|---|
| Title | `[Feature]: Optional local embedding backend — Jing-Embed (upstream MCP server today, zero code)` |
| Which edition? (dropdown) | `Both / not sure` |
| Pre-submission checklist | cocher `I searched existing issues and discussions for a similar request` |

## Corps (à coller tel quel)

```text
### Problem / motivation

I read the hybrid-search roadmap post (2026-03-19) and the decision to keep
tool search on BM25 for now (issue #31, closed 2026-11-24). This request
respects that decision: it does not propose replacing BM25, embedding a model
into MCPProxy, or sending tool descriptions to a hosted API.

For MCPProxy users who do want local embeddings, Jing-Embed is a single-binary
local embedding server (Java 21+/Quarkus, no Python, no Docker, AGPL-3.0-only,
no telemetry) that serves BAAI/bge-m3 (dense, 1024 dims) over OpenAI-compatible
REST (/v1/embeddings) and exposes a native MCP server (/mcp, tools: embed,
similarity). Today it serves the dense output; sparse/ColBERT outputs and a
hybrid RRF recipe are the next items on its public roadmap.
Repo: https://github.com/thomas-jing-embed/jing-embed
(weights on ModelScope; China mirrors planned for the 2026-12-14 launch).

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

Measured on a modest CPU (AMD Ryzen 5 7520U, 16 GB RAM, bge-m3 int8, dated
figures published in the repo README): p50 174-179 ms per short text solo vs
Ollama 273-280 ms (same machine, 2026-12-09, 3 scenarios × 3 reps); ~9.3 texts/s
closed-loop ceiling (2026-11-30); 85/85 tests green (v0.2.1, 2026-12-09).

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

## Avant de poster

- [ ] Le lien du repo répond 200 (vérifié 2026-12-10 : releases v0.2.0 ET v0.2.1 en ligne, 12/12 assets).
- [ ] Poster depuis le compte `thomas-jing-embed` (jamais le compte personnel).

## Après

- Sans réponse ≥ 7 jours → UNE relance polie unique (garde-fou strategie-veille §5), puis bascule sur docs/ + PR.
- Répondre à toute réaction en anglais, ton humain, sous 24-48 h.

*Corrections vs brouillon du 08/12 (toutes justifiées) : Apache-2.0 → AGPL-3.0-only (licence changée
le 09/12) ; 48/48 → 85/85 tests ; ajout de la comparative datée 2026-12-09 ; « miroirs Gitee/GitCode »
→ « planned for the 2026-12-14 launch » (ils n'existent pas encore — ne jamais les annoncer comme faits).*
