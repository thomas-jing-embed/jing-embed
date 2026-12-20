# 04-rejeu-variantes.md — Rejeu du binaire gelé + A/B des variantes de scoring client

> **Auteur :** agent « rejeu » (mission Champion), 2026-12-19, heures de Paris (UTC+1).
> **Objet :** reproduction de la dégradation du rerank sur le binaire v0.2.3 **gelé** (tag `53b3d9c`,
> HEAD `ced14e3cc7595750c25319df4c17e1be0ae383d3`), sonde des vecteurs colbert servis, puis rejeu
> A/B de 8 variantes de scoring **côté client** (mêmes vecteurs du binaire gelé, aucun changement
> au binaire). **Aucun code du dépôt modifié, aucun build, aucun commit, aucun push.** Ce rapport
> rapporte des faits mesurés ; il ne prend aucune décision finale.

---

## 1. Phase 0 — preuves d'environnement (2026-12-19T13:44:14+01:00)

| Contrôle | Attendu | Mesuré | Verdict |
|---|---|---|---|
| Verrou `.bench-lock` | absent | absent (13:44:14) | ✔ |
| Port 8858 | libre | libre | ✔ |
| Processus java | 0 | 0 | ✔ |
| `git rev-parse HEAD` | `ced14e3cc7595750c25319df4c17e1be0ae383d3` | `ced14e3cc7595750c25319df4c17e1be0ae383d3` | ✔ |
| `git diff --stat 53b3d9c HEAD -- src/ pom.xml` | vide | vide (exit 0, 13:44:16) | ✔ |
| SHA-256 `target\quarkus-app\quarkus-run.jar` | `f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8` | identique (13:44:18) | ✔ |
| SHA-256 `target\quarkus-app\app\jing-embed-0.2.0-SNAPSHOT.jar` | `05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8` | identique | ✔ |
| SHA-256 `model_quantized.onnx` | `16de7ea1146ca427e14938ec3e9abfdcaff0e6ac76434cd693ac35d761250bcb` | identique | ✔ |
| SHA-256 `tokenizer.json` | `249df0778f236f6ece390de0de746838ef25b9d6954b68c2ee71249e0a9d8fd4` | identique | ✔ |
| SHA-256 `sentencepiece.bpe.model` | `cfc8146abe2a0488e9e2a0c56de7952f7c11ab059eca145a0a727afce0db2865` | identique | ✔ |

**Aucun écart → phase 1 lancée.**

## 2. Phase 1 — reproduction (campagne.ps1, lancée 13:44:34, méta 13:46:39+01:00)

Fichiers produits : `data/2026-12-19T134434-banc-zh.json`, `data/2026-12-19T134434-v9-rag.json`,
`data/2026-12-19T134434-meta.json` (+ logs serveur/health/éval).

| Mesure | Attendu (01-resultats.md) | Mesuré | Verdict |
|---|---|---|---|
| banc-zh dense | 23/26 | **23/26** | ✔ |
| banc-zh hybride RRF | 26/26 | **26/26** | ✔ |
| banc-zh rerank | 22/26 | **22/26** (échecs 10, 14, 16, 24) | ✔ |
| v9-rag (3 modes) | 5/5 partout | **5/5 partout** | ✔ |
| Serveur prêt | 7-12 s | 9,7 s | ✔ |

**Déterminisme vs baseline `2026-12-19T131050-*`** (comparaison structurée, 13:47:14) :
- banc-zh : **0 différence** sur les 26×3 ordres, sur tous les scores (dense, sparse, rrf, colbert),
  sur l'intégrité et sur les agrégats — ordres et scores strictement identiques. ✔
- v9-rag : **0 différence** sur les 5×3 ordres. ✔

**Hygiène post-campagne (13:46:54)** : verrou absent, port 8858 libre, 0 processus java. ✔

## 3. Phase 2 — sonde multivector (`2026-12-19T134730-sonde.json`, 13:47:50+01:00, HTTP 200)

Health : `{"status":"ok","model":"gpahal/bge-m3-onnx-int8/model_quantized.onnx","dimension":1024}`.
Sortie `encoding_format=multivector` sur 3 textes :

| # | Texte | tokens | colbertLen | dim | norme min | norme max | norme moy. | 1er vect. | dernier vect. | vecteurs zéro | paddingLeak | truncation512 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | `测试` (2 car.) | 4 | 4 | 1024 | **0** | 1 | 0,75 (=3/4) | 1 | **0** | 1 (dernière position) | false | false |
| 1 | requête 改签 (14 tok.) | 14 | 14 | 1024 | **0** | 1 | 0,928571 (=13/14) | 1 | **0** | 1 (dernière position) | false | false |
| 2 | texte long : 4 500 car. (15 × 300) | **511** | 511 | 1024 | 1 | 1 | 1 | 1 | 1 | **0** | false | **false (511 ≠ 512)** |

Constats factuels :
1. **Normalisation L2 confirmée** : tout vecteur non nul a une norme exactement `1,000000`
   (arrondi 6 décimales). L'hypothèse « normes colbert déviantes » est réfutée sur ce point :
   la seule norme ≠ 1 est un vecteur **nul**.
2. **Un vecteur nul en dernière position** sur les textes courts (4 et 14 tokens) ; aucun vecteur
   de padding intercalaire — `colbertLen` ≡ `tokens` partout (paddingLeak false).
3. **Troncature silencieuse confirmée** : 4 500 caractères en entrée → **511 tokens** servis,
   HTTP 200, aucune erreur, aucun avertissement visible. Le drapeau `truncation512` du script est
   **false** car la sortie vaut 511 (le test porte sur l'égalité à 512) : à lire comme
   « troncature à 511 tokens », et non « pas de troncature ». Sur ce texte tronqué, aucun vecteur
   nul (511/511 à norme 1).

## 4. Phase 3 — rejeu A/B des 8 variantes (campagne-variantes.ps1, 13:47:30 → 13:49:25)

Protocole : serveur relancé avec la même discipline de verrou (acquis en try/finally, kill de son
PID uniquement, libération même en échec) ; `eval-zh-variants.mjs` recompute **côté client** les
8 scorings sur les mêmes vecteurs servis par le binaire gelé. Variantes : `raw` = MaxSim brut
(recette actuelle `scripts/hybrid.mjs`) ; `meanq` = raw/|requête| (contrôle anti-bug, doit être
identique à raw) ; `sqrtd` = raw/√|doc| ; `divd` = raw/|doc| ; `rrf3` = RRF k=60 sur dense+sparse+
colbert ; `guard-θ` = ordre colbert si marge normalisée colbert > θ, sinon ordre RRF.

### 4.1 banc-zh — 26 groupes ZH

| Variante | success@1 | rang moyen | marge normalisée moy. | Échecs | Désaccords top1 vs RRF |
|---|---|---|---|---|---|
| **raw** | **22/26** | 1,153846 | 0,473511 | 10, 14, 16, 24 | 10, 14, 16, 24 |
| **meanq** | **22/26** | 1,153846 | 0,473511 | 10, 14, 16, 24 | 10, 14, 16, 24 |
| sqrtd | 7/26 | 2,153846 | −0,458811 | 1, 2, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 23, 24, 25 | idem échecs |
| divd | 3/26 | 2,615385 | −0,813519 | 1, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25 | idem échecs |
| rrf3 | 23/26 | 1,115385 | 0,470146 | 10, 14, 16 | 10, 14, 16 |
| guard-0.1 | 23/26 | 1,115385 | 0,531729 | 10, 14, 16 | 10, 14, 16 |
| guard-0.2 | 24/26 | 1,076923 | 0,538374 | 10, 14 | 10, 14 |
| **guard-0.5** | **25/26** | 1,038462 | 0,580072 | **14** | 14 |

Référence : **RRF k=60 seul = 26/26** (phase 1). **Aucune des 8 variantes n'atteint 26/26.**

Contrôles anti-bug :
- **raw ≡ rerank de phase 1** : 0 différence sur les 26 ordres (comparaison structurée
  `variantes-zh.json` vs `131050-banc-zh.json`, 13:50:49) — le rejeu utilise exactement le même
  scoring que la campagne d'origine. ✔
- **meanq ≡ raw** : `CONTROLE meanq≡raw: OK` imprimé par le script. ✔
- La mécanique du guard est recoupée groupe à groupe avec les marges colbert mesurées (§4.2). ✔

### 4.2 Les 4 groupes litigieux — top1 par variante, et marge colbert mesurée

| g | marge norm. colbert (top1−top2)/(max−min) | raw | meanq | sqrtd | divd | rrf3 | guard-0.1 | guard-0.2 | guard-0.5 | RRF seul |
|---|---|---|---|---|---|---|---|---|---|---|
| 10 | 0,236307 | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | **28 ✔** | 28 ✔ |
| 14 | **0,545101** | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | **41 ✗** | 40 ✔ |
| 16 | 0,172780 | 48 ✗ | 48 ✗ | 48 ✗ | 48 ✗ | 48 ✗ | 48 ✗ | **46 ✔** | 46 ✔ | 46 ✔ |
| 24 | 0,066828 | 72 ✗ | 72 ✗ | 72 ✗ | 72 ✗ | **70 ✔** | 70 ✔ | 70 ✔ | 70 ✔ | 70 ✔ |

Constat mécanique (vérifié sur les marges mesurées, cohérent à 100 % avec les bascules observées) :
- **g10** (0,236) : colbert suivi par θ ∈ {0,1 ; 0,2} → échec ; bascule RRF à θ=0,5 → corrigé.
- **g16** (0,173) : corrigé dès θ=0,2.
- **g24** (0,067) : colbert **peu confiant** (marge 0,067) mais raw le suit quand même vers 72 ;
  rrf3 et tous les guards le corrigent vers 70. Rappel : sur cette paire, le verdict de Thomas
  (doc 71) met de toute façon les 3 modes en échec.
- **g14** (0,545) : colbert **confiant et faux** — seul échec résiduel de guard-0.5 (0,545 > 0,5).
- **rrf3** casse exactement les 3 égalités RRF gagnées par id (10, 14, 16 — l'ajout du rang colbert
  fait basculer ces égalités du mauvais côté) et corrige 24.
- **sqrtd et divd s'effondrent** sur ZH (7/26 et 3/26) : le biais de longueur du MaxSim brut n'est
  pas corrigé par ces deux rescaling simples sur ce banc — au contraire.

Longueurs mesurées sur les litiges : g10 q=21, docs=63/33/28 ; g14 q=17, docs=45/34/38 ;
g16 q=18, docs=38/30/24 ; g24 q=15, docs=59/30/30.

### 4.3 v9-rag — 5 groupes FR

| Variante | success@1 | rang moyen | marge norm. moy. | Échecs |
|---|---|---|---|---|
| raw | 5/5 | 1 | 1 | — |
| meanq | 5/5 | 1 | 1 | — |
| sqrtd | 5/5 | 1 | 1 | — |
| divd | **4/5** | 1,2 | 0,6 | **FR-1** |
| rrf3 | 5/5 | 1 | 1 | — |
| guard-0.1 / 0.2 / 0.5 | 5/5 | 1 | 1 | — |

`divd` casse FR-1 (ids 19 pertinent / 20 distracteur) : le doc pertinent fait **22 tokens**, le
distracteur 17 — `raw/|doc|` renverse l'ordre au profit du doc le plus court. (q=19, marge colbert
normée = 1 sur ce groupe.)

## 5. Hygiène finale et consignation (2026-12-19T13:49:38+01:00)

- Après la campagne variantes : verrou absent, port 8858 libre, **0 processus java**. ✔
- `data/2026-12-19T134730-meta.json` : les 5 SHA-256 = valeurs de la phase 0 ✔ ; gitCommit
  `ced14e3cc7595750c25319df4c17e1be0ae383d3` ; tagCommit `53b3d9c5f4d31c15fabb77e78c02202406b3901f` ;
  `srcDiffTagToHead` vide ; java OpenJDK 25.0.3 ; 3 JSON de résultats consignés.
- Fichiers produits par ce rejeu : `data/2026-12-19T134434-*` (phase 1) et
  `data/2026-12-19T134730-*` (sonde + variantes + méta). Aucun autre fichier du dépôt touché.

## 6. Faits bruts livrés au lead (aucune décision prise ici)

1. Repro **identique** : raw rejoue 22/26 avec les mêmes 4 échecs (10, 14, 16, 24), ordres et
   scores strictement identiques à la campagne de 13:10.
2. Vecteurs colbert servis **L2-normalisés par token** (norme exactement 1,000000 hors un vecteur
   nul terminal sur les textes courts) ; pas de fuite de padding ; **troncature silencieuse à
   511 tokens** (4 500 caractères → 511 tokens, HTTP 200 sans erreur).
3. **Aucune des 8 variantes client ne bat RRF seul (26/26)**. Meilleure : guard-0.5 → 25/26
   (échec résiduel : groupe 14), puis guard-0.2 → 24/26, rrf3 → 23/26.
4. sqrtd (7/26) et divd (3/26) sont contre-productifs sur ZH ; divd casse aussi FR-1.
5. Groupe 14 : colbert confiant (marge normalisée 0,545) et **faux** — c'est le verrou. Le guard
   ne le corrigerait qu'avec θ > 0,545 ; constat calculatoire (pas une recommandation) : sur CE
   banc, θ = 0,55 donnerait 26/26, car aucun groupe actuellement routé sur colbert dans la bande
   (0,5 ; 0,55] n'est en échec (g25, marge 0,506, reste correct). θ calibré sur le même banc =
   aucun pouvoir de généralisation démontré — c'est au lead d'en juger.
6. Aucun écart de phase 0 ni de repro : rien n'a nécessité l'arrêt anticipé du protocole.

---

## 7. Phase 4 — variantes CLS (2026-12-19T16:58:02 → 17:00:01+01:00)

Hypothèse testée (lead) : la sonde (§3) a montré que le binaire sert le CLS (4 vecteurs pour
2 caractères) + un vecteur nul terminal sur les textes courts ; la littérature
(`03-litterature.md` §3.2/§6) indique que la référence FlagEmbedding exclut le CLS du scoring
ColBERT et que la validation de l'export fp32 a-ivanovitch exige ce « CLS fix » pour atteindre
Δrel 0 %. Script étendu par le lead : `eval-zh-variants.mjs` rejoue 4 variantes supplémentaires
**côté client** sur les mêmes vecteurs du binaire gelé : `clsQ` (exclut le token 0/CLS de la
requête), `clsQD` (CLS requête ET doc), `clsQDz` (clsQD + suppression des vecteurs tous-zéros),
`dropZ` (brut sans vecteurs zéro).

Environnement re-vérifié avant lancement (16:57:52) : verrou absent, port 8858 libre, 0 java,
HEAD `ced14e3`, diff `src/ pom.xml` vide, 5 SHA-256 identiques à la phase 0. ✔

Fichiers produits : `data/2026-12-19T165802-{sonde,variantes-zh,variantes-fr,meta}.json` (+ logs).

Contrôles de santé du run :
- **raw reproduit 22/26** (échecs 10, 14, 16, 24) et **meanq ≡ raw** (`CONTROLE meanq≡raw: OK`). ✔
- Déterminisme 13:47 vs 16:58 : **0 différence** sur les 26 ordres × 8 variantes communes. ✔
- Sonde 16:58 strictement identique à celle de 13:47 (3 items, mêmes normes/zeros/511 tokens). ✔
- Méta 16:58 : SHA-256 = phase 0, gitCommit `ced14e3`, tagCommit `53b3d9c5…`, srcDiff vide. ✔
- Hygiène post-campagne (16:59:17) : verrou absent, port libre, 0 java. ✔

### 7.1 banc-zh — nouvelles variantes (réf. RRF seul = 26/26 ; raw = 22/26)

| Variante | success@1 | rang moyen | marge normalisée moy. | Échecs | Désaccords top1 vs RRF |
|---|---|---|---|---|---|
| **clsQ** | 22/26 | 1,153846 | 0,480718 | 10, 14, 16, 24 | 10, 14, 16, 24 |
| **clsQD** | 22/26 | 1,153846 | 0,482678 | 10, 14, 16, 24 | 10, 14, 16, 24 |
| **clsQDz** | 22/26 | 1,153846 | 0,482678 | 10, 14, 16, 24 | 10, 14, 16, 24 |
| **dropZ** | 22/26 | 1,153846 | 0,473511 | 10, 14, 16, 24 | 10, 14, 16, 24 |

Faits mesurés :
- **Aucune des 4 variantes CLS ne change un seul top-1 sur banc-zh** : mêmes 22/26, mêmes 4 échecs
  que raw. Exclure le CLS (requête et/ou doc) modifie les marges (0,480718 / 0,482678 vs 0,473511)
  mais pas les classements.
- **Suppression des vecteurs zéro sans effet de classement** : `dropZ` ≡ `raw` et `clsQDz` ≡
  `clsQD` sur les 26 ordres (0 différence). Sur ce banc, le vecteur nul terminal (sonde §3) ne
  départage jamais.
- Sur FR : clsQ/clsQD/clsQDz/dropZ = **5/5** (comme raw) ; divd reste 4/5 (FR-1), inchangé.

### 7.2 Les 4 groupes litigieux — top-1 des nouvelles variantes et marges clsQDz

| g | marge norm. colbert brute | raw | clsQ | clsQD | clsQDz | dropZ | RRF seul | clsQDz : ordre / marge / marge norm. |
|---|---|---|---|---|---|---|---|---|
| 10 | 0,236307 | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | 29 ✗ | 28 ✔ | 29,28,30 / −0,73311 / −0,215642 |
| 14 | 0,545101 | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | 41 ✗ | 40 ✔ | 41,40,42 / −0,275017 / −0,449093 |
| 16 | 0,172780 | 48 ✗ | 48 ✗ | 48 ✗ | 48 ✗ | 48 ✗ | 46 ✔ | 48,46,47 / −0,360146 / −0,139874 |
| 24 | 0,066828 | 72 ✗ | 72 ✗ | 72 ✗ | 72 ✗ | 72 ✗ | 70 ✔ | 72,70,71 / −0,060154 / −0,052586 |

Scores colbert bruts (baseScores, pour référence) : g10 id28=13,332 · id29=14,189 · id30=10,564 ;
g14 id40=9,357 · id41=9,769 · id42=9,013 ; g16 id46=11,481 · id47=9,153 · id48=11,968 ;
g24 id70=5,843 · id71=4,754 · id72=5,921.

### 7.3 Réponse à la question décisive du lead

**NON — aucune variante n'atteint 26/26 sur banc-zh.** Les 4 variantes CLS restent à 22/26 avec
exactement les mêmes échecs que raw (10, 14, 16, 24) ; le maximum mesuré reste **guard-0.5 =
25/26** (seul échec : groupe 14, §4.1). L'hypothèse « CLS fix » (exclusion du CLS et/ou du vecteur
nul) ne corrige aucun des 4 échecs du rerank sur ce banc — fait mesuré, pas une décision.

---

## 8. Phase 5 — campagne fp32 (2026-12-19T19:29:30 → 19:59:34+01:00)

Feu vert de Thomas obtenu ~19:30. Scripts du lead : `campagne/download-fp32.mjs` (téléchargement
streaming, révision épinglée `4a0a20c57a639a00cc7e548bfac9e72ecb71db35`, vérification taille +
SHA-256 contre les oids LFS de l'API HF) et `campagne/campagne-fp32.ps1` (binaire v0.2.3 **gelé**,
mêmes jar et flags mémoire, pointé sur le fp32 uniquement par `-Djingembed.model.*`, empreintes
calculées à la volée puis épinglées, 600 s max de readiness).

### 8.1 Téléchargement — durées, tailles, empreintes

| Fichier | Résultat | Taille (octets) | SHA-256 mesuré (vérifié = oid LFS) |
|---|---|---|---|
| `model_fp32.onnx` | OK en 4 s (essai 1) | 3 223 763 | `89b13c33b566603572de3a04cfe41bcbb7cc40cf4c14580793468a6f93ecbcfa` ✔ |
| `model_fp32.onnx.data` | essai 1 : **ECONNRESET à ~1400/2166 Mo** (~503 s), `.part` supprimé par le script ; **essai 2 : OK en 845 s** (~14 min, ≈2,7 Mo/s) | 2 271 158 272 | `a762ad876b8ce48e77e087a0de34ed0da964dc90a3880b74bd2c86169192e28d` ✔ |

`DOWNLOAD-FP32-OK` (19:44:35, second essai). API HF consultée (20:00) : la révision épinglée ne
contient **que** `model_fp32.onnx` + `model_fp32.onnx.data` (+ `tokenizer_hf/`) — alors que les
**tags du repo annoncent dense+sparse+colbert**.

### 8.2 Serveur, sonde, échec de la campagne — rapporté tel quel

- Serveur fp32 : **prêt en 10,5 s** (pas d'OOM, pas de crash, flags production inchangés) ;
  health `status ok` : `a-ivanovitch/bge-m3-onnx/model_fp32.onnx`, dimension 1024 ;
  `server.err.log` vide.
- **Sonde multivector : HTTP 400, `items: []`** — aucun vecteur colbert servi (le script de sonde
  est non-fatal et a bien consigné le 400, cf. `data/2026-12-19T195850-sonde.json`).
- `eval-zh.mjs` (banc-zh) : le format `float` (dense) s'encode, puis **HTTP 400 sur `sparse`** :
  `"encoding_format sparse is not available in this model — available heads: [DENSE] (the official
  fp32 BAAI/bge-m3 serves dense only)"` → la campagne s'arrête là (aucun JSON banc-zh/v9-rag/
  variantes écrit, pas de méta). Le processus node client crashe ensuite sur une assertion libuv
  (`exit -1073740791`, 0xC0000409) après le 400 — phénomène annexe côté client, sans effet sur le
  constat principal.

### 8.3 Constat factuel (pas de décision — revient au lead)

> **CORRIGÉ le jour même par le §9 :** l'export contient bien les 3 têtes — sous les noms de
> sorties `dense`/`sparse`/`colbert`, que le binaire gelé ne reconnaît pas (il cherche
> `dense_vecs`/`sparse_vecs`/`colbert_vecs`). Le « dense-only » de cette section était une
> mauvaise interprétation du 400, pas une propriété de l'export.

- **L'export fp32 épinglé (a-ivanovitch/bge-m3-onnx, révision `4a0a20c5`, chargé par le binaire
  v0.2.3 gelé sous flags production) n'expose que la tête DENSE.** L'hybride (sparse) et le
  rerank (colbert) sont **impossibles** avec ce modèle : la question décisive « le rerank fp32
  corrige-t-il les groupes 10/14/16/24 ? » est **sans objet sur cet export** ; H2 (tête colbert
  int8 dégradée) n'est pas testable en l'état.
- Écart à trancher par le lead : tags HF dense+sparse+colbert vs tête réellement servie `[DENSE]`
  (détection des têtes par le binaire gelé sur ce fichier ONNX).
- Aucun flag modifié, aucune relance avec flags modifiés (consigne du lead : l'échec sous flags
  production est un résultat honnête) ; le dense fp32 seul n'a **pas** été mesuré (le script
  s'arrête au premier échec et aucun script client n'a été réécrit).
- Tokenizer int8 épinglé copié dans le répertoire fp32 (tokenizer.json `249df077…`,
  sentencepiece `cfc8146a…`, identiques aux pins int8).
- **Hygiène post-campagne (19:59:34)** : verrou absent, port 8858 libre, 0 processus java ;
  kill de SON pid uniquement, verrou libéré même en échec.

### 8.4 Fichiers produits

- `.models/a-ivanovitch-bge-m3-onnx/` : `model_fp32.onnx`, `model_fp32.onnx.data`,
  `tokenizer.json`, `sentencepiece.bpe.model` (4 fichiers, SHA-256 consignés en 8.1 et dans le
  log de campagne).
- `data/2026-12-19T195850-*` : `server.out.log`, `server.err.log` (vide), `health.json`,
  `sonde.json` (HTTP 400, items vides), `sonde.stdout.log`, `sonde.stderr.log`,
  `fp32-banc-zh.stdout.log`, `fp32-banc-zh.stderr.log` (message d'erreur sparse ci-dessus).
  Aucun `-meta.json` (l'échec précède l'écriture de la méta), aucun JSON de résultats.

---

## 9. Phase 5bis — campagne fp32 (sorties renommées) (2026-12-19T20:08:53 → 20:14:30+01:00)

Correction du lead suite au constat §8 : l'export a-ivanovitch contient bien les 3 têtes, mais
sous les noms de sorties `dense`/`sparse`/`colbert`, que le binaire gelé ne reconnaît pas (il
cherche `dense_vecs`/`sparse_vecs`/`colbert_vecs`). Chirurgie de métadonnées du lead :
`model_fp32.renamed.onnx` (mêmes poids externes `model_fp32.onnx.data`, sorties renommées,
références externes intactes) ; `campagne-fp32.ps1` pointe sur ce fichier (épinglé à la volée).

- Fichier renommé : **3 223 793 octets**, SHA-256 `5c6bfddd89de03f7fdf8c3cc9cff8f755015f9cc73e439e3ed9b088e26191ab3`
  (épinglé au lancement) ; poids externes inchangés (`a762ad87…`) ; tokenizer int8 épinglé.
- Serveur fp32 : **prêt en 10,2 s**, health `status ok` (`model_fp32.renamed.onnx`, dimension
  1024). Binaire v0.2.3 gelé, flags production inchangés (méta 20:13:59 : artifact `f82be2a4…`,
  gitCommit `ced14e3`, tagCommit `53b3d9c5…`, srcDiff vide).

### 9.1 Sonde fp32 — HTTP 200 (à comparer à l'int8, §3)

| # | Texte | tokens | colbertLen | norme min/max/moy. | 1er / dernier | vecteurs zéro | paddingLeak | truncation512 |
|---|---|---|---|---|---|---|---|---|
| 0 | `测试` (2 car.) | 4 | 4 | 1 / 1 / 1 | 1 / **1** | **0** | false | false |
| 1 | requête 改签 | 14 | 14 | 1 / 1 / 1 | 1 / **1** | **0** | false | false |
| 2 | 4 500 car. (15 × 300) | **512** | 512 | 1 / 1 / 1 | 1 / 1 | 0 | false | **true** |

Différences factuelles int8 → fp32 : **aucun vecteur nul** en fp32 (l'int8 servait un vecteur nul
terminal sur les textes courts — le CLS est servi en fp32 avec norme 1, comme les autres) ;
**troncature silencieuse à 512 tokens** (4 500 caractères → 512 tokens, HTTP 200 sans erreur)
contre 511 en int8 ; toutes les normes L2 = `1,000000` exactement dans les deux cas.

### 9.2 Modes canoniques fp32 vs int8 (le chiffre décisif)

| Mode | int8 (gelé, §2) | **fp32 (sorties renommées)** |
|---|---|---|
| dense | 23/26 (échecs 10, 14, 16) | **23/26** (échecs 10, 14, 16) — identique |
| hybride RRF | 26/26 | **26/26** |
| rerank | 22/26 (échecs 10, 14, 16, 24) | **23/26** (échecs 10, 14, 16) — **corrige le groupe 24** |
| v9-rag FR (3 modes) | 5/5 | 5/5 |

- **Le rerank fp32 corrige le groupe 24** (top-1 70 au lieu de 72) mais **échoue toujours sur
  10, 14 et 16** — les mêmes 3 groupes que le dense. `denseVsRerank = []` en fp32 (vs `[24]` en
  int8) : en fp32, dense et rerank ne divergent plus nulle part.
- Le rerank fp32 (23/26) reste **en dessous du RRF (26/26)** — mais il atteint le niveau du dense
  seul, contre 22/26 en int8.

### 9.3 Les 4 groupes litigieux — ordres et marges, int8 vs fp32, par mode

| g | Mode | int8 : ordre / marge / marge norm. | fp32 : ordre / marge / marge norm. | Scores fp32 |
|---|---|---|---|---|
| 10 | dense | 29,28,30 / −0,0724 / −0,3724 | 29,28,30 / −0,0423 / −0,2319 | cos 28:0,727 · 29:0,769 · 30:0,587 |
| 10 | hybride | 28,29,30 ✔ | 28,29,30 ✔ | — |
| 10 | rerank | 29,28,30 ✗ / −0,8566 / −0,2363 | 29,28,30 ✗ / −0,1485 / −0,0463 | colbert 28:15,125 · 29:15,273 · 30:12,070 |
| 14 | dense | 41,40,42 / −0,0298 / −0,5852 | 41,40,42 / −0,0256 / −0,6430 | cos 40:0,657 · 41:0,683 · 42:0,643 |
| 14 | hybride | 40,41,42 ✔ | 40,41,42 ✔ | — |
| 14 | rerank | 41,40,42 ✗ / −0,4119 / −0,5451 | 41,40,42 ✗ / −0,3050 / −0,4018 | colbert 40:10,366 · 41:10,671 · 42:9,912 |
| 16 | dense | 48,46,47 / −0,0261 / −0,2029 | 48,46,47 / −0,0515 / −0,3666 | cos 46:0,707 · 47:0,618 · 48:0,758 |
| 16 | hybride | 46,48,47 ✔ | 46,48,47 ✔ | — |
| 16 | rerank | 48,46,47 ✗ / −0,4864 / −0,1728 | 48,46,47 ✗ / −1,0949 / −0,3217 | colbert 46:12,263 · 47:9,954 · 48:13,358 |
| 24 | dense | 70,72,71 ✔ | 70,72,71 ✔ | cos 70:0,444 · 71:0,395 · 72:0,432 |
| 24 | hybride | 70,71,72 ✔ | 70,71,72 ✔ | — |
| 24 | rerank | **72,70,71 ✗** / −0,0780 / −0,0668 | **70,72,71 ✔** / +0,0883 / +0,0578 | colbert 70:6,449 · 71:4,921 · 72:6,361 |

Lecture : sur 24, le colbert fp32 renverse le classement (70 > 72, +0,088) alors que l'int8
choisissait 72 (−0,078) ; sur 10/14/16, le fp32 conserve les mêmes top-1 faux, avec des marges
parfois resserrées (10 : −0,148 au lieu de −0,857) ou creusées (16 : −1,095 au lieu de −0,486).

### 9.4 Variantes fp32 (banc-zh, 26 groupes)

| Variante | success@1 | rang moyen | marge norm. moy. | Échecs | Désaccords vs RRF |
|---|---|---|---|---|---|
| raw | 23/26 | 1,115385 | 0,493708 | 10, 14, 16 | 10, 14, 16 |
| meanq | 23/26 | 1,115385 | 0,493708 | 10, 14, 16 | 10, 14, 16 |
| clsQ | 23/26 | 1,115385 | 0,492702 | 10, 14, 16 | 10, 14, 16 |
| clsQD | 23/26 | 1,115385 | 0,490517 | 10, 14, 16 | 10, 14, 16 |
| clsQDz | 23/26 | 1,115385 | 0,490517 | 10, 14, 16 | 10, 14, 16 |
| dropZ | 23/26 | 1,115385 | 0,493708 | 10, 14, 16 | 10, 14, 16 |
| rrf3 | 23/26 | 1,115385 | 0,482155 | 10, 14, 16 | 10, 14, 16 |
| sqrtd | 8/26 | 2,115385 | −0,462251 | 1, 2, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 24, 25 | idem |
| divd | 3/26 | 2,615385 | −0,829828 | 1, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25 | idem |
| guard-0.1 | 24/26 | 1,076923 | 0,531730 | 14, 16 | 14, 16 |
| guard-0.2 | 24/26 | 1,076923 | 0,544952 | 14, 16 | 14, 16 |
| **guard-0.5** | **26/26** | **1** | **0,635895** | **—** | **—** |

- Contrôles anti-bug : **raw ≡ rerank fp32** (0 différence sur les 26 ordres) ; **meanq ≡ raw**
  (OK, imprimé par le script) ; `dropZ` ≡ `raw` (attendu : aucun vecteur nul en fp32, §9.1).
- **Réponse à la question du lead : OUI — `guard-0.5` atteint 26/26 sur banc-zh en fp32 (= RRF) ;
  c'est la seule des 12 variantes.** Mécanique vérifiée : les marges colbert fp32 des 4 litiges
  sont 10 : 0,046 · 14 : 0,402 · 16 : 0,322 · 24 : 0,058 — **toutes ≤ 0,5** → le guard bascule
  sur RRF partout (désaccords vs RRF = []) et ne perd aucun groupe.
- Variantes FR fp32 : tout **5/5** sauf `divd` = **3/5** (échecs FR-1 et FR-4 : les deux fois le
  pertinent est le doc le plus long — FR-1 23 vs 17 tokens, FR-4 19 vs 16 — et `raw/|doc|` le
  renverse ; en int8, divd ne cassait que FR-1).
- Hygiène post-campagne (20:14:08) : verrou absent, port 8858 libre, 0 processus java ; kill de
  SON pid uniquement.
- Fichiers : `data/2026-12-19T200900-*` (health, sonde, `-fp32-banc-zh.json`,
  `-fp32-v9-rag.json`, `-fp32-variantes-zh.json`, `-fp32-variantes-fr.json`, `-meta.json`,
  logs).

---

## 10. Phase 6 — preuves C1/C2/C3 (branche fix/rerank-serve-propre, commit c825665)

Date : 2026-12-20T04:06:57 → 04:25:16+01:00. Jar de branche :
`.work-rerank\target\quarkus-app\quarkus-run.jar` (SHA-256 `82a43bfacbe92703fa43c72ca44fac8f4b3ab98d40dd499f458e2ae89db6dd80`).
Le jar gelé v0.2.3 du dépôt principal n'est jamais lancé par la branche et reste intact.

### 10.1 Étape A — campagne-branche.ps1 (jar de branche, int8, DEBUG demandé) — 04:07:37

- **frozenJarIntact = True** ✔ (méta 04:10:46 : SHA-256 gelé mesuré `f82be2a4…` = attendu) ;
  gitBranch `fix/rerank-serve-propre`, gitCommit `c82566541ccfe573e444224e25ca35eede6489ff` ;
  serveur prêt en 12,1 s.
- **Sonde** : httpStatus 200 ; **usage = `{"total_tokens":530,"truncated":true,"prompt_tokens":530}`,
  truncatedFlag = true** (C1 : `usage.truncated` bien servi par la branche) ; textes courts =
  4/14 tokens avec le vecteur nul terminal (normFirst 1, normLast 0) ; texte long =
  **511 tokens**, truncated=true, 0 vecteur nul — mêmes vecteurs servis que le binaire gelé (§3).
- **eval banc-zh : 23/26 · 26/26 · 22/26 INCHANGÉ** (litiges [10, 14, 16, 24]) — aucun effet de
  bord qualité ✔ ; v9-rag : 5/5 partout ✔.
- **banc-zh23 (C6, paires 14/16/24 retirées)** : dense **22/23**, hybride **23/23**,
  rerank **22/23** — seul litige restant : [10]. (INTEGRITE-OK : 23 groupes/69 lignes/23 positifs.)
- **Écart constaté — DEBUG non activé par le script du lead** : le serveur a rejeté la clé
  (`WARN Unrecognized configuration key "quarkus.log.category.io.jingembed.embedding.OnnxEmbeddingEngine.level"
  … it will be ignored`) : les guillemets du nom de catégorie sont **perdus au passage de la
  ligne de commande PowerShell** (prouvé : `java -XshowSettings:properties` montre la propriété
  reçue **sans** guillemets ; le rejet persiste même via `JAVA_TOOL_OPTIONS` verbatim). Aucune
  ligne DEBUG dans `2026-12-20T040737-server.out.log`.

### 10.2 Capture DEBUG complémentaire — campagne/analysis/sonde-debug-branche.ps1

Script d'analyse ajouté dans le périmètre autorisé (l'original du lead n'est pas modifié), mêmes
flags production, même jar de branche, verrou try/finally, kill de SON pid. Activation du niveau
racine DEBUG (`-Dquarkus.log.level=DEBUG`, clé reconnue sans guillemets) via `JAVA_TOOL_OPTIONS`.
Capture à 04:14:31 (fichiers `data/2026-12-20T041419-debug-*` ; l'essai 04:13:18 documente le rejet
de la clé de catégorie) :

```
colbert chunk: counts=[4, 14, 512] maxLen=512 (C1 2026-12-19)
colbert output: seq=511 inputMaxLen=512 (C1 2026-12-19 : 511 vs 512 selon l'export)
colbert zero vector served: row=0 t=3 maskLen=4
colbert zero vector served: row=1 t=13 maskLen=14
```

Lecture factuelle (pour la décision C2 du lead) :
- **511 vs 512 expliqué** : le graphe colbert **int8 sort seq=511 pour une entrée de 512 tokens** —
  la dernière position (indice 511) est perdue par l'export. Le texte long est donc tronqué à
  511 tokens ; l'export fp32 renommé (§9) sort, lui, 512.
- **Le vecteur nul est la dernière position masquée de chaque texte court** (t=3 pour 4 tokens,
  t=13 pour 14 tokens) = position terminale (EOS) servie à zéro par le graphe int8.
- Latence indicative du lot multivector de 3 textes : chunk 04:14:31,002 → output 04:14:38,595
  (≈ 7,6 s d'inférence colbert int8).

### 10.3 Étape B — campagne-c3.ps1 (jar de branche + fp32 NON renommé) — 04:15:37

- **Écart de forme** : le script du lead échoue au PARSE PowerShell 5.1 (UTF-8 sans BOM lu en
  ANSI : l'octet 0x94 du tiret cadratin « — » devient un guillemet → chaînes cassées). Original
  **non modifié** (SHA-256 `47D9D06647AB49E89A90FA4BA8F15361B2E938766F9F4832D8204984D738017C`) ;
  copie corrigée (UTF-8 avec BOM, 0 erreur de parse, logique inchangée) exécutée depuis
  `campagne/analysis/campagne-c3-utf8bom.ps1` → **exit 0, CAMPAGNE-C3-OK**.
- Résultats mesurés :
  - **dense fp32 non renommé : HTTP 200, embedding 1024d** (`c3-dense.json`, probe exit 0).
  - **sparse → HTTP 400** : `"encoding_format sparse is not available in this model — available
    heads: [DENSE] — model outputs: [] (a head is served only when the graph exposes dense_vecs /
    sparse_vecs / colbert_vecs)"`.
  - **multivector → HTTP 400** : même message.
  - Log serveur du même démarrage : `Model outputs: [dense, sparse, colbert] — dense output in
    use: dense` puis `Available heads: [DENSE]`.
- **Écart vs attendu du lead** : la structure du message C3 est là (le champ « model outputs »
  apparaît) mais il vaut **`[]`** et non `[dense, sparse, colbert]` — `getOutputNames()` ne remonte
  pas dans le chemin qui lève le 400, alors que le log INFO du démarrage liste bien les 3 sorties
  réelles. Fait mesuré, à trancher par le lead.

### 10.4 Étape C — A/B S1 dense (protocole 13/12 : 3 req/s × 120, 3 reps, préchauffe 16c×64)

| Jambe | p50 par rep (ms) | p50 range (ms) | artifact (SHA-256) |
|---|---|---|---|
| gelé `frozen-20261219` (04:17:47→04:20:45) | 306,41 · 241,51 · 258,15 | **241,51 – 306,41** | `f82be2a4…` |
| branche `branche-20261219` (04:20:56→04:25:04) | 308,14 · 265,47 · 224,54 | **224,54 – 308,14** | `82a43b…` |

- **Verdict de recouvrement : OUI** — la plage gelée [241,51 ; 306,41] est entièrement incluse
  dans la plage branche [224,54 ; 308,14] ; le minimum branche est même plus bas que le gelé
  (aucun ralentissement). **Le chemin dense est inchangé par la branche**, conforme à l'attendu.
  Rejets de drift (protocole) : gelé rep 3 (60,95 ms) puis repris ; branche rep 2 (66,54 ms) puis
  repris.
- **Réserve honnête** : les deux jambes mesurent ≈ 2× la référence du 13/12 (133,69–153,87 ms),
  machine chargée à 4 h du matin (préchauffe p50 ≈ 2,7–3,0 s) — l'A/B même heure contrôle
  l'écart branche vs gelé, pas le niveau absolu.

### 10.5 Hygiène et fichiers

- Après chaque étape : verrou absent, port 8858 libre, 0 processus java (dernière vérification
  04:25:16) ✔.
- `data/2026-12-20T040737-*` (A : sonde, evals, méta) ; `data/2026-12-20T041318-debug-*` et
  `data/2026-12-20T041419-debug-*` (captures DEBUG) ; `data/2026-12-20T041537-c3-*` (B) ;
  `docs/passe-code-2026-12-14/flash/data/T21-frozen-20261219/` et `T21-branche-20261219/` (C) ;
  `campagne/analysis/sonde-debug-branche.ps1` + `campagne/analysis/campagne-c3-utf8bom.ps1`
  (outils d'analyse ajoutés, originaux du lead intacts).

---

## 11. Phase 7 — re-preuve C2/C3 (branche commit c6f72ad)

Date : 2026-12-20T04:29:57 → 04:35:08+01:00. Jar de branche re-packagé (SHA-256
`87562fdccb8d972b45bc97a6a325c5e1ad2d380e60da149a4997c7a786cc3cd9`, mvn package 04:29:40) ;
les 4 PS1 réécrits en UTF-8 BOM (parse de `campagne-c3.ps1` réglé) ; `campagne-branche.ps1`
utilise `-Dquarkus.log.level=DEBUG` racine.

### 11.1 Étape A — campagne-branche.ps1 (04:30:06) — conforme à 100 %

- **frozenJarIntact = True** ✔ ; branchJarSha256 `87562fdc…` ; gitCommit
  `c6f72ade69c8f6773bd39521fd1f18d8d3f10899` ✔ ; serveur prêt en 12,9 s.
- **Sonde int8 branche** : **0 vecteur nul partout** ; « 测试 » = **3 vecteurs** (au lieu de 4) ;
  requête = 13 (au lieu de 14) ; toutes normes = 1,000000 ; texte long = **511 tokens**,
  **truncatedFlag = true** (usage `{"total_tokens":530,"truncated":true}`). → le vecteur EOS
  tout-zéro est bien **filtré** (C2 définitif vérifié).
- **DEBUG capturés par le script du lead lui-même** (04:30:21) :
  `colbert chunk: counts=[4, 14, 512] maxLen=512` ; `colbert output: seq=511 inputMaxLen=512` ;
  **0 ligne « zero vector served »** dans tout le log (le filtre est actif) ; lots suivants :
  `counts=[20,51,35,33] maxLen=51 → seq=50/51` ; `counts=[18,50,26,27] maxLen=50 → seq=49/50`
  (le graphe int8 sort toujours maxLen−1).
- **eval banc-zh : 23/26 · 26/26 · 22/26 INCHANGÉ** ✔ (le drop d'EOS ne change aucun
  classement — cohérent avec dropZ ≡ raw, §7) ; v9-rag : 5/5 ✔ ; **banc-zh23 : dense 22/23 ·
  hybride 23/23 · rerank 22/23** ✔ (seul litige : 10).

### 11.2 Étape B — campagne-c3.ps1 (04:34:36) — ÉCART → STOP (consigne du lead)

- dense fp32 non renommé : **HTTP 200, embedding 1024d** ✔ ; c3ProbeExit=0, CAMPAGNE-C3-OK.
- **ÉCART PERSISTANT** : les 400 sparse ET multivector listent **« model outputs: [] »** et non
  `[dense, sparse, colbert]`. Extrait exact :
  `{"error":{"code":"invalid_input","type":"invalid_request_error","message":"encoding_format
  sparse is not available in this model — available heads: [DENSE] — model outputs: [] (a head is
  served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs)"}}`
  (multivector : même message).
- Contexte mesuré : le log INFO du même démarrage liste bien
  `Model outputs: [dense, sparse, colbert] — dense output in use: dense` puis
  `Available heads: [DENSE]` → l'OnnxEmbeddingEngine connaît les 3 sorties réelles, mais la
  délégation `modelOutputNames()` ne remonte toujours pas dans le chemin qui construit le 400
  (jar `87562fdc…`, commit `c6f72ade…`, méta 04:34:56).
- **STOP conformément à la consigne** (« Tout écart → STOP et rapporte l'extrait exact ») :
  aucune autre campagne lancée après cet écart.
- Hygiène (04:35:08) : verrou absent, port 8858 libre, 0 processus java ✔.
- Fichiers : `data/2026-12-20T043006-*` (A) et `data/2026-12-20T043436-c3-*` (B).

---

## 12. Phase 8 — re-preuve C3 (commits d1668cb + 04a849a) — 2026-12-20T11:55:57 → 11:56:34+01:00

Cause du « model outputs: [] » corrigée par le lead : `DynamicBatchingEngine` (wrapper injecté
dans la ressource) ne déléguait pas `modelOutputNames()` → méthode rendue abstraite sur
l'interface + délégation ajoutée dans le wrapper (tests ciblés 37/37 verts). Jar de branche
re-packagé : SHA-256 `ae06470ef5d610b8e80e5a26e829ab86d095bf5aae989a1f01394db238e58714`
(BUILD SUCCESS, 11:55:41).

Relance de `campagne-c3.ps1` seule (11:56:04, serveur prêt en 20 s) — **conforme, aucun écart** :

- **dense fp32 non renommé : HTTP 200, embedding 1024d** ✔ (c3-dense.json, probe exit 0).
- **sparse → HTTP 400** :
  `{"error":{"message":"encoding_format sparse is not available in this model — available heads:
  [DENSE] — model outputs: [dense, sparse, colbert] (a head is served only when the graph exposes
  dense_vecs / sparse_vecs / colbert_vecs)","code":"invalid_input","type":"invalid_request_error"}}`
  ✔ liste complète des sorties réelles.
- **multivector → HTTP 400** : même message avec `model outputs: [dense, sparse, colbert]` ✔.
- Méta 11:56:26 : branchJarSha256 `ae06470e…`, gitCommit `04a849adb7d056de5699d5e4c21242a372297cbe`,
  c3ProbeExit=0, CAMPAGNE-C3-OK.
- Hygiène (11:56:34) : verrou absent, port 8858 libre, 0 processus java ✔.
- Fichiers : `data/2026-12-20T115604-c3-*`.

---

## 13. Phase 9 — validation finale pré-fusion (jar 04a849a + outils C5 refactorés)

Date : 2026-12-20T13:29:54 → 13:33:10+01:00. Jar de branche **inchangé** (SHA-256
`ae06470ef5d610b8e80e5a26e829ab86d095bf5aae989a1f01394db238e58714`, mtime 11:55:41) ; outils de
campagne refactorés C5 : `eval-zh.mjs` et `eval-zh-variants.mjs` importent
`scripts/eval/scoring.mjs` (présent) au lieu de leurs copies locales. HEAD du dépôt au moment de
la campagne : `05706571e5c64aa4581ea09fc0603364629b4c83` (méta).

Re-campagne complète `campagne-branche.ps1` (13:30:01, serveur prêt en 9,7 s) — **conforme,
aucun écart** :

- **frozenJarIntact = True** ✔ (SHA-256 gelé `f82be2a4…`).
- **Sonde** : 0 vecteur nul partout ; « 测试 » = **3 vecteurs**, requête = 13 ; texte long =
  **511 tokens, truncatedFlag = true** (usage `{"total_tokens":530,"truncated":true}`) ✔.
- **eval banc-zh (outil refactoré) : dense 23/26 · RRF 26/26 · rerank 22/26** — IDENTIQUE aux
  campagnes précédentes (litiges [10, 14, 16, 24]) ✔ ; **v9-rag : 5/5** ✔ ;
  **banc-zh23 : dense 22/23 · hybride 23/23 · rerank 22/23** (seul litige : 10) ✔.
- **Preuve différentielle en conditions réelles** : comparaison structurée des 26×3 ordres entre
  l'outil refactoré (13:30:01) et l'outil précédent (04:30:06, phase 7) → **0 différence** ;
  agrégats strictement identiques. Le refactor C5 ne change rien. ✔
- **DEBUG présents** dans `server.out.log` : `colbert chunk: counts=[4, 14, 512] maxLen=512`
  (13:30:12) ; `colbert output: seq=511 inputMaxLen=512` (13:30:19) ; 0 ligne
  « zero vector served ». ✔
- Hygiène post-campagne (13:33:10) : verrou absent, port 8858 libre, 0 processus java ✔.
- Fichiers : `data/2026-12-20T133001-*`.

---

## 14. Phase 10 — campagne finale pré-merge (commit définitif 8383716)

Date : 2026-12-20T14:39:26 → 14:42:26+01:00. Commit définitif `8383716` (réserves du vérificateur
adverse soldées : messages/javadocs + 4 nouveaux tests ; suite 131/131 verte). Jar re-packagé :
SHA-256 `1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0` (mtime 14:38:09).

Re-campagne complète `campagne-branche.ps1` (14:39:34, serveur prêt en 11,7 s) — **conforme,
aucun écart** :

- **frozenJarIntact = True** ✔ (SHA-256 gelé `f82be2a4…`).
- **Sonde** : 0 vecteur nul ; « 测试 » = **3 vecteurs**, requête = 13 ; texte long = **511 tokens,
  truncatedFlag = true** (usage `{"total_tokens":530,"truncated":true}`) ✔.
- **eval banc-zh : dense 23/26 · RRF 26/26 · rerank 22/26** (litiges [10, 14, 16, 24]) ✔ ;
  **v9-rag : 5/5** ✔ ; **banc-zh23 : dense 22/23 · hybride 23/23 · rerank 22/23** (seul litige :
  10) ✔.
- **DEBUG présents** : `colbert chunk: counts=[4, 14, 512] maxLen=512` (14:39:47) ;
  `colbert output: seq=511 inputMaxLen=512` (14:39:52) ; 0 ligne « zero vector served ».
  (Le libellé des messages DEBUG est passé de « (C1 2026-12-19) » à « (diagnostic 2026-12-19) » —
  nettoyage de messages du commit final ; le contenu diagnostique est inchangé.)
- Méta 14:42:18 : branchJarSha256 `1e7b1ee0…`, gitCommit
  `83837169db1f22bd8bc7c156d5369f24f2f5651c`.
- Hygiène post-campagne (14:42:26) : verrou absent, port 8858 libre, 0 processus java ✔.
- Fichiers : `data/2026-12-20T143934-*`.

**Bilan des preuves pré-fusion (phases 6→10, agent rejeu)** : C1 (usage.truncated servi) ✔ ;
C2 définitif (vecteur EOS tout-zéro filtré, 511 = seq de l'export int8, aucun effet de bord
qualité : banc-zh 23/26·26/26·22/26 et banc-zh23 22/23·23/23·22/23 inchangés sur tous les runs
de branche) ✔ ; C3 (400 listant « model outputs: [dense, sparse, colbert] ») ✔ ; C5 (outils
refactorés = 0 différence sur 26×3 ordres et agrégats) ✔ ; A/B S1 dense gelé vs branche :
recouvrement ✔. La décision de fusion revient au lead.
