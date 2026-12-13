# Patch README EN v0.2.2 — blocs exacts à appliquer (brouillon, session Pro 2026-12-13)

> **Statut : brouillon.** Le README.md EN est COMMITTÉ et modifiable par le lead au moment du
> tag v0.2.2 (après build+tests AVANT/APRÈS — règle de la nuit). Ne PAS l'appliquer avant que
> la release v0.2.2 soit publiée : les blocs ci-dessous annoncent des faits qui ne deviennent
> vrais qu'au tag. Ce fichier est la preuve que `usage.truncated` et `encoding_format` SONT
> préparés pour le README EN (question du plan, axe design).
>
> **Vérification demandée par le plan (état au 2026-12-13 00h20) :** `usage.truncated` et
> `encoding_format` ne sont PAS documentés au README EN ; la liste des outils MCP (§ Endpoints)
> dit encore « tools: embed, similarity » (faux avec v0.3) ; la section Roadmap dit encore
> « no REST or MCP endpoint exposes sparse or ColBERT vectors today » (faux avec v0.3) ;
> la section China launch ne mentionne pas le test local daté du 2026-12-12. La section
> Performance contient déjà la ligne TEI datée 2026-12-11 (OK, rien à faire).
> → Les 4 blocs ci-dessous comblent exactement ces écarts.

---

## Bloc 1 — § Endpoints : remplacer la ligne MCP et ajouter le paragraphe encoding_format

**Remplacer** la ligne actuelle :

> `- MCP Streamable HTTP: \`/mcp\` (tools: \`embed\`, \`similarity\`)`

**par** :

> `- MCP Streamable HTTP: \`/mcp\` (tools: \`embed\`, \`similarity\`, \`embed_sparse\`, \`similarity_sparse\`, \`rerank\`)`

**Ajouter** après le paragraphe « Batches: all inputs of one request… » :

> `encoding_format` (v0.3): `float` (default — v0.2-identical), `sparse` (lexical weights as
> ascending index→value pairs, non-negative; ≤ `jingembed.sparse.max-entries` per text, in
> practice ≤ 512 with the default `max-tokens`), `multivector` (one L2-normalized
> 1024-dim vector per real token, `tokens` field = token count; batch capped at
> `jingembed.colbert.max-batch`, default 16). The heads actually present depend on the
> loaded model: the default int8 export serves all three; the official fp32
> (`BAAI/bge-m3`, the ModelScope path) serves dense only — a missing head is an explicit
> HTTP 400, never a silent fallback.
>
> Truncation is explicit: inputs longer than `jingembed.max-tokens` (default 512) are
> truncated and `usage.truncated` is `true` (false otherwise — never silent).

---

## Bloc 2 — § Roadmap : remplacer le bloc « Sparse & Colbert — internal only » (lignes 406-413)

**Remplacer** le bloc actuel (406-413) **par** :

> - **v0.2.2 — shipped.** Dense (unchanged), plus `sparse` and `multivector` served on
>   demand via `encoding_format`, three extra MCP tools (`embed_sparse`,
>   `similarity_sparse`, `rerank`) and the RRF hybrid recipe `scripts/hybrid.mjs`.
>   **Honest status of the new heads**: the outputs are served and their shapes were
>   smoke-verified, but their **latency has never been measured** and the **hybrid quality
>   benchmark has not run** (26-group ZH protocol ready, verdicts pending) — no speed or
>   quality claim until measured. The reference recipe: RRF k=60 (dense+sparse) → top-K →
>   ColBERT MaxSim rerank.

---

## Bloc 3 — § China launch : ajouter le résultat local daté + la réserve réseau

**Ajouter** après la ligne « Model weights are already on ModelScope… » :

> - **ModelScope path proven locally, dated 2026-12-12** (report
>   `docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md`): pinned
>   revision + 4 pinned SHA-256, fail-closed, ~2.3 GB download, serves 1024-dim
>   embeddings. **Not yet tested from a mainland network** — feedback welcome. On the
>   reference machine fp32 ≈ 1.9 s per embedding and warmup ≈ 191 s (documented, not a
>   bug); the official fp32 export serves **dense only** (sparse/ColBERT = int8 3-head
>   export, HuggingFace-only for now).

---

## Bloc 4 — § Security, sous-section « Hardened HTTP » : mentionner les nouveaux plafonds

**Ajouter** dans la liste « Hardened HTTP » (après « batch and length limits ») :

> per-head batch caps (`jingembed.colbert.max-batch` default 16 → ≈ 32 MiB output arena per
> chunk; sparse entries capped per text), MCP rerank capped at 20 documents
> (seconds-scale worst case — see the tool description),

---

## Notes d'application

1. Appliquer après le tag v0.2.2 (release publiée, 12/12 assets) — jamais avant.
2. Le README_ZH est la propriété de l'autre session : ce patch ne le touche PAS ; la
   version ZH correspondante doit être coordonnée par elle.
3. La mention « Gitee/GitCode mirrors » de la section China launch reste vraie tant que les
   miroirs n'existent pas ? **Non** — la ligne actuelle dit « Checklist (FR) : … Gitee/GitCode
   mirrors … », ce qui décrit la checklist, pas une affirmation d'existence. Si les miroirs ne
   sont pas créés au lancement, le lead de l'autre session ajustera la checklist ; rien à
   changer dans cette ligne pour v0.2.2.
4. Section Performance : déjà à jour (TEI 2026-12-11 inclus). Rien à faire.

*Brouillon lead (session Pro), 2026-12-13. Lecture seule du README respectée — aucun fichier
hors pro/ modifié.*
