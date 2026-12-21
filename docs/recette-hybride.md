# Recette hybride Jing-Embed — dense + sparse + ColBERT (v0.2.2)

*Documentation de la brique de référence. C'est une RECETTE, pas un index : Jing-Embed
reste sans état — les ingrédients sortent de l'API, la fusion s'exécute chez l'utilisateur
(`scripts/hybrid.mjs`). Formules sourcées et datées ; exemple calculé à la main.*

## 1. Les trois ingrédients (un seul binaire)

| Ingrédient | `encoding_format` | Ce que c'est | Force |
|---|---|---|---|
| Dense | `float` (défaut) | 1 vecteur de 1024 nombres par texte (CLS + L2) | le SENS global, la paraphrase |
| Sparse | `sparse` | couples index de vocabulaire → poids lexicaux (ReLU ≥ 0, ordre croissant, ≤ 2048) | les TERMES exacts (codes, chiffres, jargon) |
| ColBERT | `multivector` | 1 vecteur de 1024 nombres PAR TOKEN RÉEL (normalisé L2) | la comparaison fine mot à mot (rerank) |

Les trois têtes sortent du MÊME modèle bge-m3 (un seul passage de backbone par lot) —
mais le serveur n'élague QUE la sortie demandée (jamais l'union : ~128 MiB d'arène
par lot de 64 économisés, mesuré 2026-12-07).

## 2. La fusion RRF (dense + sparse)

```
score_RRF(d) = Σ_{r ∈ {dense, sparse}} 1 / (k + rang_r(d))
```

- `rang_r(d)` = position 1-indexée de `d` dans la liste classée `r` ; `k = 60`.
- Source : Cormack, Clarke & Büttcher, *Reciprocal Rank Fusion outperforms Condorcet and
  individual Rank Learning Methods*, SIGIR 2009 — k=60 y est montré robuste.
- Pourquoi RRF mange des RANGS et pas des scores : le cosinus dense est borné [0,1], le
  produit scalaire sparse ne l'est pas — incomparables, les rangs le sont.
- Pas de normalisation nécessaire tant qu'on ne MÉLANGE pas RRF avec des scores bruts
  (la somme pondérée type Vespa `0,4·dense + 0,2·lexicale + 0,4·max_sim` n'est PAS du RRF).

### Exemple calculé à la main (selftest de `scripts/hybrid.mjs`)

3 documents A, B, C. Rangs denses : A=1, B=2, C=3. Rangs sparse : A=3, B=1, C=2. k=60 :

| Doc | dense | sparse | RRF |
|---|---|---|---|
| A | 1/61 = 0,016393 | 1/63 = 0,015873 | **0,032266** |
| B | 1/62 = 0,016129 | 1/61 = 0,016393 | **0,032522** ← 1er |
| C | 1/63 = 0,015873 | 1/62 = 0,016129 | **0,032002** |

Le dense seul classe A ; le sparse seul classe B ; la fusion classe **B** (rang 1 + rang 2
bat rang 1 seul). Vérification : `node scripts/hybrid.mjs --selftest` → `SELFTEST-OK`.

## 3. Le rerank ColBERT (MaxSim)

```
MaxSim(q, d) = Σ_{i=1..|q|}  max_{j=1..|d|}  ( q_i · d_j )
```

- Chaque token de la REQUÊTE choisit le token du document le plus proche (produit scalaire
  = cosinus, vecteurs normalisés par token), puis on somme. **Asymétrique** : la somme porte
  sur la requête. Source : Khattab & Zaharia, *ColBERT… Late Interaction over BERT*,
  SIGIR 2020 (arXiv:2004.12832).
- Coût par paire : |q| × |d| × 1024 multiplications-accumulations (bge-m3 garde 1024 floats
  par token — PAS les 128 du papier ColBERT ; mesuré 2026-12-07). Ordre de grandeur mesuré
  depuis (2026-12-14, T20) : un appel `rerank` pire cas (requête 512 + 20 docs × 512) =
  **55,8-59,6 s de bout en bout** (inférence 46,6-50,0 s) — voir README, section Performance.

## 4. Le pipeline complet

1. **Dense** : cosinus requête↔docs → rangs denses.
2. **Sparse** : produit scalaire des poids partagés → rangs sparse.
3. **RRF k=60** → top-K.
4. **Rerank** (option) : MaxSim ColBERT des K premiers candidats RRF → classement final.

## 5. Utilisation

```bash
# Corpus : [ {"id": "…", "text": "…"}, … ]
node scripts/hybrid.mjs --query "买错日期的高铁票能改签吗？" --docs corpus.json \
     --url http://127.0.0.1:8848 --top 10 --rerank
```

Sortie (JSON) : `id, rank, rrf, dense_rank, sparse_rank, dense_score, sparse_score,
colbert_score?` (`?` = seulement avec `--rerank`). Complexité : dense O(N·1024),
sparse O(N·m), RRF O(N log N), MaxSim O(R·|q|·|d|·1024) sur R candidats. Rien n'est
stocké : tout est recalculé à chaque appel (stateless de bout en bout).

## 6. Outils MCP ajoutés (v0.2.2)

- `embed_sparse(text)` → `{"model":…, "sparse":[{"index":0,"value":0.47},…]}`
- `similarity_sparse(a, b)` → produit scalaire des poids partagés — score **NON borné**
  (pas un cosinus) : utile en comparaison relative, jamais en seuil absolu.
- `rerank(query, documents, top_k)` → scores MaxSim triés (≤ 20 documents).

## 7. Limites honnêtes

- La qualité de l'hybride est mesurée (2026-12-19, banc-zh soldé par décision de Thomas le
  2026-12-21 : 25 groupes ZH + 5 FR, binaire v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md`
  et `09-rejugement-paires-2026-12-21.md`) : dense 22/25, RRF k=60 25/25, RRF+rerank 22/25.
  C'est un SIGNAL (30 groupes), pas une preuve ; la paire 24 (Thomas maintient que le doc 71
  répond) a été retirée le 2026-12-21 ; la paire 14 a été re-jugée (le doc 40 répond).
- Le rerank ColBERT MaxSim est **expérimental** : mesuré 22/25 (export int8) et 22/25
  (export fp32 3-têtes tiers), contre 25/25 pour le RRF seul — le rerank DÉGRADE le classement
  sur ce banc dans les deux précisions ; ne l'activer (`--rerank`) qu'en connaissance de cause,
  jamais le présenter comme un gain de qualité garanti.
- L'export fp32 officiel (BAAI/bge-m3, celui de ModelScope) ne sert QUE le dense :
  sparse/ColBERT exigent l'export 3 têtes (int8 gpahal, HF-only pour l'instant).
- Export int8 (mesuré 2026-12-20) : le graphe colbert sort 511 vecteurs pour 512 tokens (le
  512e n'existe pas dans le tenseur) et le vecteur du token EOS est nul — les vecteurs
  tout-zéro sont filtrés à la lecture (correctif post-v0.2.3).
- Vespa sert l'hybride M3 en plateforme lourde depuis 2024 (Python/Docker) — notre
  delta est la FORME : un seul binaire, zéro Python, MCP natif.

*Document écrit le 2026-12-10 (passe Excellence acte 2, marche 2), mis à jour le 2026-12-20
(C7 : rerank expérimental, faits d'export int8) et le 2026-12-21 (titre v0.2.2, coûts T20, banc soldé par décision de Thomas).*
