# 03 — Revue de littérature sourcée : scoring MaxSim, biais de longueur, int8, exports fp32

> Agent « litterature » — mission Champion, passe qualité hybride, 2026-12-19.
> Toutes les URLs ci-dessous ont été consultées le **2026-12-19**. Chaque source est typée : **papier primaire** (publication scientifique, ou code/documentation officielle du projet concerné), **source secondaire** (benchmark tiers, blog, model card tierce, réimplémentation), ou **introuvable** (non trouvé à cette date). Liste détaillée des sources : `data/03-sources.json`.

---

## 1. Scoring exact de ColBERT v1 (Khattab & Zaharia, SIGIR 2020)

Papier primaire : [arXiv:2004.12832v2 (HTML intégral)](https://arxiv.org/html/2004.12832v2), consulté 2026-12-19 ; DOI [10.1145/3397271.3401075](https://doi.org/10.1145/3397271.3401075).

**1.1 La somme porte sur les tokens de la requête — confirmé.** §3.3 « Late Interaction », Eq. (3) :

```
S(q,d) = Σ_{i ∈ [|Eq|]}  max_{j ∈ [|Ed|]}  E_qi · E_dj^T
```

Le texte est explicite : « it then estimates the document relevance by **summing the matching evidence across all query terms** ». Somme sur *i* (tokens de requête), max sur *j* (tokens de document). La formule implémentée dans `scripts/hybrid.mjs` (somme brute sans normalisation de longueur) est donc **exactement la formule du papier**.

**1.2 Filtrage de la ponctuation — oui, mais côté document uniquement.** §3.2 : « the document encoder **filters out the embeddings corresponding to punctuation symbols**, determined via a pre-defined list ». Aucun filtrage de ponctuation n'est décrit côté requête ; la requête est au contraire complétée par *query augmentation* (padding par tokens `[mask]` jusqu'à N_q, les embeddings de ces positions participant à E_q).

**1.3 Normalisation : uniquement L2 par token ; aucune normalisation de longueur.** §3.2 : « the output embeddings are normalized so each has L2 norm equal to one » (le produit scalaire devient alors un cosinus, dans [−1, 1]). L'Eq. (3) ne divise ni par |q| ni par |d|. Remarque de contexte : dans le dispositif du papier, toutes les requêtes sont padées à la même longueur N_q — **32 par défaut dans l'implémentation officielle** (cf. 1.5) — donc la somme porte sur un nombre *constant* de termes à l'entraînement ; le besoin de normaliser par |q| ne s'y pose pas.

**1.4 Biais de verbosité des documents longs — aucune mention trouvée.** Les sections 1 à 3.5 (lues intégralement, dont toute la définition du score) ne mentionnent ni biais de verbosité ni effet de la longueur des documents ; la littérature 2026 confirme que le sujet était resté « understudied » (cf. §4.1).

**1.5 Implémentation de référence Stanford (v1/v2).** Code officiel [colbert/modeling/colbert.py](https://raw.githubusercontent.com/stanford-futuredata/ColBERT/main/colbert/modeling/colbert.py), consulté 2026-12-19 : `colbert_score_reduce` = `scores.max(1).values.sum(-1)` — max sur les tokens document puis **somme sans aucune normalisation de longueur**. Le masque de ponctuation (`skiplist`) n'est appliqué que dans `doc()` ; `query()` utilise `skiplist=[]`. Paramètres par défaut ([colbert/infra/config/settings.py](https://raw.githubusercontent.com/stanford-futuredata/ColBERT/main/colbert/infra/config/settings.py)) : `query_maxlen=32`, `doc_maxlen=220`, `mask_punctuation=True`.

## 2. ColBERT v2 (Santhanam et al., NAACL 2022)

Papier primaire : [arXiv:2112.01488v3 (HTML)](https://arxiv.org/html/2112.01488v3), consulté 2026-12-19.

**La fonction de score ne change pas.** §3.1 « Modeling », Eq. (1) :

```
S(q,d) = Σ_{i=1..N} max_{j=1..M} Q_i · D_j^T
```

Identique à v1 : somme sur les N vecteurs de requête, max sur les M vecteurs de passage, **aucune division par N ni M**. Le papier le dit aussi en toutes lettres (§3.2) : « ColBERT produces scores (i.e., the **sum of cosine similarities**) with a restricted scale ». Ce que v2 change, c'est la **supervision** (distillation d'un cross-encoder MiniLM + hard negatives, §3.2) et la **représentation** (compression résiduelle, §3.3) — pas la formule MaxSim. → **Aucune normalisation par |q| ni |d| en v2.**

## 3. Implémentation de référence FlagEmbedding (bge-m3)

Code officiel consulté 2026-12-19 :
- Layout actuel du master : [FlagEmbedding/inference/embedder/encoder_only/m3.py](https://raw.githubusercontent.com/FlagOpen/FlagEmbedding/master/FlagEmbedding/inference/embedder/encoder_only/m3.py) — `M3Embedder.colbert_score` / `compute_score`.
- Layout de la release BGE-M3 : `FlagEmbedding/bge_m3.py` — `BGEM3FlagModel.colbert_score` (fichier déplacé sur le master actuel ; contenu vérifié via le miroir fidèle [helena-intel/FlagEmbedding](https://raw.githubusercontent.com/helena-intel/FlagEmbedding/master/FlagEmbedding/bge_m3.py)).
- Cœur du calcul : [FlagEmbedding/research/BGE_M3/modeling.py](https://raw.githubusercontent.com/FlagOpen/FlagEmbedding/master/research/BGE_M3/modeling.py) — `BGEM3Model.colbert_score`.

**3.1 `colbert_score(q_reps, p_reps)` (API publique) = somme MaxSim DIVISÉE par |q| — une moyenne par token de requête.** Code vérifié dans les deux layouts :

```python
token_scores = torch.einsum('in,jn->ij', q_reps, p_reps)
scores, _ = token_scores.max(-1)
scores = torch.sum(scores) / q_reps.size(0)     # division par le nombre de vecteurs de requête
```

→ moyenne par token de requête, dans [−1, 1] par token (vecteurs L2-normalisés par défaut). **Aucune normalisation par |d|.**

**3.2 `compute_score(...)` = même moyenne, via la méthode interne du modèle.** `compute_score` n'appelle pas la fonction ci-dessus : il délègue à `self.model.compute_colbert_score(q_reps, p_reps, q_mask=attention_mask)` (layout actuel) / `BGEM3Model.colbert_score` (ancien layout). Code vérifié dans `research/BGE_M3/modeling.py` :

```python
token_scores = torch.einsum('qin,pjn->qipj', q_reps, p_reps)
scores, _ = token_scores.max(-1)
scores = scores.sum(1) / q_mask[:, 1:].sum(-1, keepdim=True)   # somme ÷ |q| effectif (hors CLS et padding)
scores = scores / self.temperature                              # température = 1.0 par défaut → sans effet
```

→ somme MaxSim ÷ nombre de tokens réels de la requête (hors CLS). Toujours **aucune normalisation par |d|**. Le score agrégé `colbert+sparse+dense` est une somme pondérée (poids [1, 1, 1] par défaut).

**3.3 Corroborations externes.** Le README officiel ([BAAI/bge-m3](https://huggingface.co/BAAI/bge-m3/raw/main/README.md), consulté 2026-12-19) affiche `colbert_score` ≈ 0,7797 pour une requête de ~7 tokens réels : cohérent avec une **moyenne** par token (une somme brute vaudrait ≈ 5,5). Le re-implémenteur [superlinked/sie](https://github.com/superlinked/sie/blob/main/packages/sie_server/src/sie_server/adapters/bge_m3_score_mixin.py) décrit son mode `colbert` comme « ColBERT-style MaxSim …, **normalized by query length (matches FlagEmbedding's colbert_score)** ».

**3.4 Conséquence directe pour notre écart.** Notre `scripts/hybrid.mjs` implémente la somme brute (fidèle au papier ColBERT v1/v2), alors que l'implémentation de référence de bge-m3 normalise par |q|. **MAIS**, pour une requête donnée, ÷|q| est une constante multiplicative : elle ne change pas le classement des documents de cette requête. La doc de [sentence-transformers](https://raw.githubusercontent.com/huggingface/sentence-transformers/refs/heads/main/sentence_transformers/util/similarity.py) le formule explicitement : « MeanMaxSim … **Rankings within a query are unchanged** ». L'écart de normalisation par |q| **ne peut donc pas expliquer, à lui seul, la dégradation de success@1 du rerank sur le banc-zh** (chaque groupe ZH est évalué requête par requête). Les leviers restants : biais de longueur des **documents** (§4) et précision **int8** (§5).

## 4. Biais de longueur / verbosité : preuves publiées et remèdes

**4.1 Papier primaire 2026 sur le biais de longueur en late-interaction.** Edy, Conti, Macé (Illuin Technology), « Working Notes on Late Interaction Dynamics: Analyzing Targeted Behaviors of Late Interaction Models », LIR Workshop @ ECIR 2026 — [arXiv:2603.26259](https://ar5iv.labs.arxiv.org/html/2603.26259) (aussi [arxiv.org/abs/2603.26259](https://arxiv.org/abs/2603.26259)), consulté 2026-12-19. Résultats :
- **Encodeurs causaux multi-vecteurs** (ex. jina-embeddings-v4) : biais de longueur **monotone strict** en faveur des chunks plus longs — théoriquement (ajouter des tokens ne peut qu'élever chaque max) et empiriquement (faux positifs nettement plus longs que les documents pertinents, sur NanoBEIR).
- **Encodeurs bidirectionnels** (GTE-ModernColBERT-v1, ColBERT-Zero — la même famille que bge-m3, XLM-R bidirectionnel) : le biais strict est atténué, **mais ils restent sensibles aux extrêmes de longueur** : l'ajout de chunks exceptionnellement longs au corpus dégrade nDCG@10 de façon statistiquement significative (test de permutation, intervalle de confiance 90 %).
- **Aucun remède prescrit** ; pistes futures listées : interventions à l'entraînement, à l'indexation, ou modification de l'opérateur de similarité.

**4.2 Papier primaire 2024 sur la verbosité des REQUÊTES.** Podder, Paik & Mitra, « Learning Query Token Importance for Effective Document Retrieval with Verbose Queries », FIRE 2024 — [ACM 10.1145/3734947.3734954](https://dl.acm.org/doi/10.1145/3734947.3734954), consulté 2026-12-19 : « multi-vector approaches such as ColBERT embed each query token separately and **treat all tokens with equal importance** while estimating the relevance scores. Thus, the retrieval effectiveness of ColBERT **degrades when the query contains extraneous terms** ». Remède proposé : pondération **apprise** de l'importance des tokens de requête, injectée dans la fonction de rang de ColBERT.

**4.3 Mécanisme du « noise floor » (documents longs).** Billet Hugging Face « MaxSim, Explained: Why One Line of Text Can Hijack ColPali » — [huggingface.co/blog/k21993/spike-hijacking](https://huggingface.co/blog/k21993/spike-hijacking), consulté 2026-12-19 (source secondaire) : chaque token de requête gagne contre un document non pertinent une similarité parasite de l'ordre de 0 ± 0,09 (vecteurs 128-d non corrélés) ; « the noise floor: the score a document collects on every query token before any real match counts, and **it's higher for longer documents** ». C'est le mécanisme exact qui peut favoriser nos distracteurs longs (« fausse définition », « règle fausse ») : plus de tokens candidats pour chaque max.

**4.4 Ancrage IR classique (biais de longueur des documents).** Singhal, Buckley & Mitra, « Pivoted Document Length Normalization », SIGIR 1996 — [ACM 10.1145/243199.243206](https://dl.acm.org/doi/10.1145/243199.243206), consulté 2026-12-19 (papier primaire, hors late-interaction) : le biais de longueur des documents est un problème fondateur de la RI ; le remède historique est la normalisation de longueur pivotée (devenue la base de BM25).

**4.5 Remèdes rencontrés dans la littérature et les implémentations :**
- **÷ |q| (MeanMaxSim)** : défaut de FlagEmbedding pour bge-m3 (§3) ; option `length_normalize=True` dans [sentence-transformers](https://github.com/huggingface/sentence-transformers/blob/main/sentence_transformers/multi_vector_encoder/scoring/colbert.py) (code, consulté 2026-12-19 ; défaut = False, somme brute). Ne change pas le classement intra-requête → ne corrige pas un biais lié aux documents.
- **÷ |d| ou ÷ sqrt(|d|)** : **aucune implémentation majeure ni papier validé trouvé.** Un repo tiers ([mathamr-plus, GitLab](https://gitlab.com/jy9726/mathamr-plus/-/commit/5816bbcabf0aca6a9f3c2618cf5daba7c85ffba7), source secondaire faible, consulté 2026-12-19) argumente via la théorie des valeurs extrêmes qu'un max sur |d| similarités croît comme sqrt(2·ln|d|) et qu'une correction linéaire ou sqrt « sur-corrige » — piste analytique à traiter comme telle, pas comme preuve.
- **Pondération / calibrage** : Podder et al. (tokens de requête appris, 4.2) ; Singhal et al. (pivot document, IR classique, 4.4).

**4.6 Synthèse pour notre cas.** « Les documents plus longs gagnent sous MaxSim » est établi pour les modèles bidirectionnels aux extrêmes de longueur (4.1) avec un mécanisme clair (4.3). En revanche **aucun remède de normalisation par la longueur du document n'est validé par la littérature late-interaction** : si l'hypothèse « distracteurs longs » se confirme sur le banc-zh, la littérature ne fournit pas de formule toute faite — c'est un espace d'expérimentation à mesurer sur le banc (sqrt(|d|), log(|d|), score moyen par token, plafonnement du nombre de candidats…).

## 5. Quantification int8 : gpahal/bge-m3-onnx-int8 et preuves publiées

**5.1 Model card gpahal : aucune mesure de qualité documentée.** [gpahal/bge-m3-onnx-int8](https://huggingface.co/gpahal/bge-m3-onnx-int8), consulté 2026-12-19 : la documentation couvre l'usage et le script d'export (`export_onnx_int8.py`, Optimum, optimisations O2). **Aucune parité int8/fp32, aucun chiffre de qualité.** → « Documentation de qualité/parité int8 vs fp32 : introuvable dans la model card (2026-12-19) ».

**5.2 Seule évaluation publique repérée — tête dense uniquement.** Benchmark tiers [zilliztech/memsearch](https://zilliztech.github.io/memsearch/home/embedding-evaluation/), consulté 2026-12-19 (source secondaire) : 955 chunks / 2172 requêtes bilingues EN/ZH. `gpahal/bge-m3-onnx-int8` : zh R@5 = 0,776 vs 0,783 pour le PyTorch fp32 (**−1,1 %**), 558 Mo vs 2,2 Go. **Ce benchmark ne mesure que la tête dense (embedding provider) — aucune mesure de la tête ColBERT ni sparse.**

**5.3 Un témoignage tierce de dégradation de la tête de reranking en int8.** [a-ivanovitch/bge-m3-onnx](https://huggingface.co/a-ivanovitch/bge-m3-onnx), consulté 2026-12-19 (model card tierce, méthodologie non détaillée) : leur export int8 dynamique « degraded quality past our bar: dense cosine dropped to 0.985 and **reranker top-1 overlap fell to 0.625** » → ils ne livrent que du fp32. C'est le signal le plus direct (mais non revu par les pairs) d'une dégradation int8 de la tête ColBERT de bge-m3.

**5.4 Preuves publiées spécifiques « PTQ int8 dégrade les têtes ColBERT/late-interaction » : introuvable (2026-12-19).** La littérature de quantification late-interaction porte sur la compression de **stockage des vecteurs de sortie**, pas sur la PTQ int8 des poids de l'encodeur :
- ColBERTv2 (§2) : compression résiduelle 1-2 bits/coordonnée, « largely preserves model quality » ;
- PQ pour ColBERT ([ACL 2022 long.51](https://aclanthology.org/2022.acl-long.51.pdf), papier primaire) : pertes modérées selon le schéma, corrélation Kendall τ quantifiée vs scores originaux ;
- CrossQ ([ICML 2026, PMLR v306](https://proceedings.mlr.press/v306/salla26a.html), papier primaire) : « ranking depends critically on preserving scores of sparse **"winner" tokens** » — MaxSim est piloté par un petit nombre de tokens gagnants, donc potentiellement fragile aux petites erreurs de quantification (argument de mécanisme, pas une mesure PTQ int8) ;
- Témoignages tiers favorables à l'int8 **par-vecteur** (quantification des sorties, ≠ PTQ des poids de l'export ONNX) : [pg_maxsim (PGXN)](https://pgxn.org/dist/pg_maxsim/0.2.0/) : int8 à échelle fixe = −0,0002 nDCG@10 sur ColBERTv2/BEIR SciFact, 98,2 % de top-10 conservés ; [colsearch (blog)](https://github.com/ddickmann/colsearch/blob/916cb12ad06431f25b97fb4350e75cd0dd80f556/docs/posts/sub-2-bit-late-interaction.md) : int8 = −0,0 à −0,3 pt NDCG@10 vs FP16 ; [Vespa (via doc tierce)](https://github.com/justsearch-app/justsearch/blob/a07eb770d626ed707748b9ce0d42ddda29816290/docs/tempdocs/249-open-source-investigation.md) : « compressed int8 ColBERT at parity or better than full-precision on trec-covid ».

**5.5 Conclusion.** La littérature **ne tranche pas** la question « la tête ColBERT de bge-m3 est-elle dégradée par l'export int8 gpahal ? ». Le seul indice de dégradation de la tête de reranking (5.3) est tierce et non détaillé ; le seul benchmark public (5.2) ne couvre pas la tête ColBERT. **La mesure fp32 vs int8 sur le banc du projet reste indispensable pour trancher** — la branche « mesurer fp32 » de la décision est donc nécessaire et prioritaire.

## 6. Exports ONNX fp32 de bge-m3 avec les trois têtes

**Réponse courte : oui, plusieurs exports fp32 3-têtes existent — mais aucun n'est un export « BAAI officiel » documenté.** Détail (toutes URLs consultées 2026-12-19) :

| Export | Têtes | Précision | Preuve / statut |
|---|---|---|---|
| [a-ivanovitch/bge-m3-onnx](https://huggingface.co/a-ivanovitch/bge-m3-onnx) (Hugging Face) | dense + sparse + colbert en **une passe** | fp32 | README détaillé avec validation vs FlagEmbedding fp32 : dense cosine 1,000000 (mean & min) ; **ColBERT MaxSim Δrel 0,0000 %** avec le « CLS fix » (exclure le premier token du vecteur ColBERT, sinon dérive ≈1,5 % jusqu'à 7,7 %) ; sparse Jaccard 0,963. CPU / ONNX Runtime. **Candidat le mieux documenté.** |
| [aapot/bge-m3-onnx](https://huggingface.co/aapot/bge-m3-onnx) (Hugging Face) | dense + sparse + colbert en une passe | fp32 (model.onnx + model.onnx.data ≈ 2,29 Go, external data) | README : « This ONNX model outputs dense, sparse and ColBERT embedding representations all at once », Optimum O2, vecteurs normalisés comme FlagEmbedding. Sortie sparse per-token ([analyse tierce](https://mdproctor.github.io/notes/mdp02-baking-three-heads-into-one-graph/)). Créé 2024-02-16. |
| [BAAI/bge-m3](https://huggingface.co/BAAI/bge-m3) — dossier `onnx/` du repo officiel | **non documenté** | fp32 (model.onnx_data = 2 266 820 608 B ≈ 2,27 Go) | Vérifié via l'[API tree HF](https://huggingface.co/api/models/BAAI/bge-m3/tree/main/onnx) : model.onnx (724 923 B, graphe seul, external-data) + model.onnx_data + tokenizer. **Absent du README officiel** ; le nombre de têtes exposées n'est pas documenté (config.json = XLMRobertaModel standard, pas de description des sorties) → à valider en ouvrant le graphe. |
| [bge-m3-lite](https://pypi.org/project/bge-m3-lite/) (PyPI) | 3 sorties | fp32 | Package CPU onnxruntime : « All three BGE-M3 outputs are supported and match the official PyTorch implementation (FlagEmbedding) to fp32 precision ». |
| [onnx-community/bge-m3-ONNX](https://huggingface.co/onnx-community/bge-m3-ONNX) (Hugging Face) | **dense uniquement** | fp32 | Conversion automatique transformers.js (pipeline sentence-similarity) — **ne convient pas** pour mesurer la tête ColBERT. |
| gpahal/bge-m3-onnx (sans int8) | — | — | **N'existe pas** (404 le 2026-12-19) ; seul l'int8 existe. |
| ModelScope (BAAI/bge-m3) | — | — | Aucun export ONNX documenté trouvé (poids PyTorch) — introuvable (2026-12-19). |

**Conclusion décisive : la branche « mesurer fp32 » est réalisable sans conversion maison**, via a-ivanovitch (préféré : validation publiée, fix CLS documenté) ou aapot. Attention : les exports ONNX n'incluent pas la logique `colbert_score`/`compute_score` de FlagEmbedding — le scoring MaxSim reste à faire côté client (ce que fait déjà `scripts/hybrid.mjs`), en **retirant le premier token du vecteur ColBERT** pour la parité avec FlagEmbedding.

## 7. RRF (Cormack, Clarke & Büttcher, SIGIR 2009)

- Papier primaire : « Reciprocal Rank Fusion outperforms Condorcet and individual Rank Learning Methods », SIGIR 2009, pp. 758-759 — [ACM 10.1145/1571941.1572114](https://dl.acm.org/doi/10.1145/1571941.1572114) ; PDF auteur : [plg.uwaterloo.ca/~gvcormac/cormacksigir09-rrf.pdf](https://plg.uwaterloo.ca/~gvcormac/cormacksigir09-rrf.pdf) (PDF non analysable par notre outil de fetch ; l'existence de l'URL est confirmée par de multiples citations).
- **k=60 : confirmé comme la valeur utilisée dans le papier original**, devenue le défaut industriel — sources secondaires convergentes (consultées 2026-12-19) : [atomic-rag-lib](https://inspector.pypi.io/project/atomic-rag-lib/0.1.1/packages/cd/38/5a7f1e805c834564c96fe61b21b5c76a8dde613dbc8173059b3dcc7a6eee/atomic_rag_lib-0.1.1-py3-none-any.whl/atomic_rag/retrieval/fusion.py) (« The k=60 default comes from the original paper »), [rag-engineer-learning](https://raw.githubusercontent.com/ai-engineering-curriculum/rag-engineer-learning/refs/heads/main/lessons/mod-106-hybrid-retrieval-fusion-query-rewriting/02-reciprocal-rank-fusion.md) (« The Cormack paper used k=60 and demonstrated that value works across many collections »), [go.kenn.io/kit](https://pkg.go.dev/go.kenn.io/kit@v0.29.0/search/rrf).
- **RRF à 3 listes** : aucun travail dédié trouvé — introuvable (2026-12-19). La formule s'étend par sommation sur les listes (3 listes = 3 termes) ; pas d'analyse publiée spécifique repérée.
- **Égalités** : aucun traitement théorique trouvé — introuvable (2026-12-19). Les implémentations départagent par ordre de liste puis position ([go.kenn.io/kit](https://pkg.go.dev/go.kenn.io/kit@v0.29.0/search/rrf)) ou arbitrairement par id — exactement ce que fait notre implémentation (id ascendant) et ce qui s'est produit sur les 3 égalités RRF parfaites du banc-zh (groupes 10/14/16).

---

## 8. Tableau récapitulatif : hypothèse ← ce que la littérature permet d'affirmer

| Hypothèse (mission Champion) | Ce que la littérature permet d'affirmer (2026-12-19) | Force de la preuve |
|---|---|---|
| « MaxSim somme brute sans normalisation = la formule du papier » | **VRAI pour ColBERT v1 (Eq. 3) et v2 (Eq. 1)** : somme sur les tokens de requête, aucune normalisation de longueur. | Papier primaire + code officiel Stanford |
| « La référence bge-m3 (FlagEmbedding) fait pareil » | **FAUX** : FlagEmbedding divise par \|q\| (MeanMaxSim) dans `colbert_score` ET `compute_score`. | Code officiel FlagEmbedding |
| « L'écart de normalisation \|q\| explique la dégradation du rerank » | **NON** : ÷\|q\| est une constante par requête → classement intra-requête inchangé (« Rankings within a query are unchanged », sentence-transformers). Peut impacter la comparabilité inter-requêtes, pas le success@1 par groupe. | Code + doc d'implémentation |
| « Le filtre de ponctuation s'applique des deux côtés » | **FAUX dans ColBERT v1/v2** : filtre document uniquement. | Papier primaire + code Stanford |
| « Les documents plus longs sont favorisés sous MaxSim » | **CORROBORÉ** : biais monotone (encodeurs causaux) ; pour les **bidirectionnels** (cas bge-m3), sensibilité statistiquement significative aux documents exceptionnellement longs ; mécanisme « noise floor » documenté. | Papier primaire 2026 (Edy et al.) + blog HF |
| « Un remède de normalisation par la longueur du document est validé » | **NON** : ÷\|q\| ne touche pas le biais document ; aucun papier late-interaction ne valide ÷\|d\| ou ÷sqrt(\|d\|) ; l'ancrage IR classique (Singhal 1996) est hors late-interaction. | Absence documentée + piste tierce faible |
| « L'int8 dégrade la tête ColBERT de bge-m3 » | **NON TRANCHÉ** : model card gpahal sans aucune mesure ; seul benchmark public = tête dense (−1,1 %) ; un témoignage tierce de dégradation du reranker top-1 (0,625) en int8 dynamique ; aucun papier primaire PTQ-int8 × ColBERT trouvé. | Vide documenté + signaux secondaires |
| « Un export fp32 3-têtes existe » | **OUI** : a-ivanovitch (validé, ColBERT Δrel 0 %), aapot, dossier `onnx/` du repo BAAI (non documenté), bge-m3-lite. La mesure fp32 est faisable **sans conversion maison**. | Model cards + API HF vérifiées |
| « RRF k=60 est la valeur du papier » | **CONFIRMÉ** (papier original ; sources secondaires convergentes). | Papier primaire + réimplémentations |
| « Les égalités RRF ont un traitement documenté » | **INTROUVABLE** : les implémentations cassent les égalités arbitrairement (ordre de liste / id). | Absence documentée |

---

### Points de méthode
- Toutes les URLs ont été consultées le 2026-12-19 via recherche web puis fetch direct du contenu complet des résultats précis (arXiv HTML, raw GitHub, model cards et API Hugging Face).
- Le PDF original RRF (uwaterloo) n'a pas pu être analysé directement (contenu PDF non supporté par l'outil de fetch) : les affirmations qui en dépendent sont étayées par des sources secondaires convergentes et signalées comme telles.
- « Introuvable (2026-12-19) » signifie qu'aucune source n'a été trouvée à cette date — pas que la chose n'existe pas.
