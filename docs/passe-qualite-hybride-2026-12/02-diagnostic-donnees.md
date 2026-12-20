# 02-diagnostic-donnees.md — Diagnostic données : la dégradation du rerank (banc-zh, 2026-12-19)

> **Mission :** départager par les données les hypothèses H1 (recette MaxSim = somme non
> normalisée → biais de longueur de document), H2 (têtes ColBERT int8 dégradées — hors
> périmètre de cette analyse) et H3 (MaxSim inadapté à ce banc).
> **Auteur :** agent « diagnostic » (fil Champion), 2026-12-19 (heure de Paris).
> **Méthode :** travail hors serveur, uniquement sur les JSON déjà mesurés
> (`data/2026-12-19T131050-banc-zh.json` 26 groupes ZH, `data/2026-12-19T131050-v9-rag.json`
> 5 groupes FR). Chaque chiffre de ce rapport provient du script
> `campagne/analysis/diagnostic.mjs` (réimplémentation stricte de `rankBy` / RRF k=60 de
> `eval-zh.mjs` l.126-161 : score décroissant, égalités départagées par id croissant).
> Tout nombre calculé est consigné dans `data/02-diagnostic-tables.json` (horodatage
> ISO 8601 : 2026-12-19T12:50:53Z = 13:50:53 Europe/Paris).
> **Arrondis :** 4 décimales sauf mention contraire. Aucune source externe, aucun serveur, aucun réseau.

---

## 1. Recalcul d'intégrité depuis le JSON 131050

Les trois modes ont été recalculés depuis les scores **stockés** du JSON 131050
(arrondis à 1e-6 par l'outil de campagne), puis comparés au rapport
`01-resultats.md` §3 et aux classements stockés dans le JSON lui-même.

| Mode | success@1 recalculé | Rang moyen du pertinent | Marge brute moyenne | Marge normalisée moyenne | Échecs | Conforme §3 |
|---|---|---|---|---|---|---|
| dense | **23/26** | 1,1154 | 0,0894 (6 déc. : 0,089356) | 0,5233 | 10, 14, 16 | ✔ |
| hybride RRF k=60 | **26/26** | 1,0000 | 0,0005 (6 déc. : 0,000476) | 0,5233 | — | ✔ |
| rerank MaxSim | **22/26** | 1,1538 | 1,7589 | 0,4735 | 10, 14, 16, 24 | ✔ |

- **FR (v9-rag, 5 groupes) :** dense 5/5, hybride 5/5, rerank 5/5 — identique au §7 du rapport.
- **0 écart d'ordre** sur les 93 classements stockés (26 ZH × 3 modes + 5 FR × 3 modes) :
  le recalcul reproduit exactement chaque ordre du JSON.
- **0 écart** entre le RRF recalculé et le RRF stocké au-delà de l'arrondi 1e-6 (78 scores ZH).
- La seule différence d'affichage avec §3 est un arrondi : la marge brute moyenne hybride exacte
  vaut 0,0004757 → 0,000476 à 6 décimales (valeur du rapport) et 0,0005 à 4 décimales. **Même nombre.**
- **Désaccords de top-1 :** dense↔hybride = [10, 14, 16] · hybride↔rerank = [10, 14, 16, 24] ·
  dense↔rerank = [24]. **Litiges** (échec d'un mode ou top-1 divergent) = **[10, 14, 16, 24]** —
  identique au §6 du rapport.
- **Déterminisme revérifié par mes soins** : comparaison ligne à ligne des deux exécutions
  (130816 vs 131050) sur ordres et 4 scores par candidat → **0 différence** (confirme le §1 du rapport).

**Conclusion §1 : aucun écart entre les données brutes et le rapport publié.**
Les agrégats 23/26 · 26/26 · 22/26 et la liste des litiges sont confirmés.

---

## 2. H1 — biais de longueur de document

**Méthode.** Pour chacune des 78 lignes du banc-zh : longueur en caractères (points de code)
totaux et en caractères CJK (U+4E00–U+9FFF). Corrélation **Pearson** et **Spearman**
(rangs moyens en cas d'égalité) entre le score et la longueur sur les 78 lignes, pour le
score colbert (accusé) et le score dense (témoin). Puis tableau des 4 groupes en échec.

### 2.1 Corrélations score ↔ longueur (78 lignes)

| Paire | Pearson | Spearman |
|---|---|---|
| colbert × longueur totale | 0,4636 | 0,3647 |
| colbert × longueur CJK | 0,4579 | 0,3559 |
| dense (témoin) × longueur totale | **0,5382** | **0,5398** |
| dense (témoin) × longueur CJK | **0,5530** | **0,5614** |

**Le témoin dense est PLUS corrélé à la longueur que le colbert** (0,54 vs 0,46 en Pearson ;
0,54 vs 0,36 en Spearman). Si MaxSim souffrait d'un biais de longueur propre à sa recette
(somme non normalisée), on attendrait l'inverse.

### 2.2 Structure du banc (confondant à connaître)

| Sous-ensemble | Longueur totale moyenne | Longueur CJK moyenne |
|---|---|---|
| 78 lignes | 48,8974 | 43,9359 |
| 26 pertinents | **67,3462** | **60,3462** |
| 52 distracteurs | 39,6731 | 35,7308 |

**Le document le plus long est le pertinent dans 26 groupes sur 26** (longueur totale ET CJK).
Le banc est construit de sorte que la bonne réponse est toujours la plus longue.
Sur ce banc, « choisir le plus long » et « réussir » sont presque synonymes.

### 2.3 Qui choisit le document le plus long ?

| Mode | Top-1 = doc le plus long (total) | Top-1 = doc le plus long (CJK) |
|---|---|---|
| rerank | 22/26 | 22/26 |
| dense | 23/26 | 23/26 |

Les 4 groupes où le rerank ne choisit pas le plus long sont **exactement ses 4 échecs**
(10, 14, 16, 24). Le dense fait de même : ses 3 échecs sont ses 3 seuls groupes « non-plus-long ».

### 2.4 Les 4 échecs rerank : doc choisi vs pertinent (longueurs, scores, marges)

Marge = score(pertinent) − score(meilleur distracteur) dans l'échelle du mode.
« Plus long du groupe » est indiqué en gras.

**Groupe 10** (requête 31/27 car. : 数据库里说的「事务」是什么意思？…)

| Doc | Rôle | Longueur total/CJK | Colbert | Dense | Rang colbert | Rang dense | Marge colbert | Marge dense |
|---|---|---|---|---|---|---|---|---|
| 28 | pertinent | **96 / 85** | 13,3320 | 0,6955 | 2 | 2 | −0,8566 | −0,0724 |
| 29 | choisi par rerank | 44 / 38 | 14,1885 | 0,7679 | 1 | 1 | — | — |
| 30 | distracteur | 43 / 40 | 10,5638 | 0,5736 | 3 | 3 | — | — |

**Groupe 14** (requête 21/19 : 我已经工作三年了，今年应该有几天带薪年假？)

| Doc | Rôle | Longueur total/CJK | Colbert | Dense | Rang colbert | Rang dense | Marge colbert | Marge dense |
|---|---|---|---|---|---|---|---|---|
| 40 | pertinent | **56 / 50** | 9,3567 | 0,6533 | 2 | 2 | −0,4119 | −0,0298 |
| 41 | choisi par rerank | 38 / 34 | 9,7686 | 0,6831 | 1 | 1 | — | — |
| 42 | distracteur | 47 / 45 | 9,0129 | 0,6321 | 3 | 3 | — | — |

**Groupe 16** (requête 24/22 : 公司说试用期工资只有正式工资的一半，这样合法吗？)

| Doc | Rôle | Longueur total/CJK | Colbert | Dense | Rang colbert | Rang dense | Marge colbert | Marge dense |
|---|---|---|---|---|---|---|---|---|
| 46 | pertinent | **64 / 62** | 11,4814 | 0,7033 | 2 | 2 | −0,4864 | −0,0261 |
| 47 | distracteur | 39 / 36 | 9,1528 | 0,6008 | 3 | 3 | — | — |
| 48 | choisi par rerank | 36 / 34 | 11,9678 | 0,7294 | 1 | 1 | — | — |

**Groupe 24** (requête 20/18 : 这次竞标失败，对我们来说是不是只有坏事？)

| Doc | Rôle | Longueur total/CJK | Colbert | Dense | Rang colbert | Rang dense | Marge colbert | Marge dense |
|---|---|---|---|---|---|---|---|---|
| 70 | pertinent | **72 / 64** | 5,8425 | 0,4404 | 2 | 1 | −0,0780 | +0,0277 |
| 71 | distracteur | 31 / 25 | 4,7536 | 0,3920 | 3 | 3 | — | — |
| 72 | choisi par rerank | 38 / 34 | 5,9205 | 0,4127 | 1 | 2 | — | — |

### 2.5 Verdict factuel H1

**Le rerank choisit-il systématiquement le document le plus long ? NON — et c'est même
l'inverse sur ses échecs :**
- dans **4 groupes sur 4** en échec, le rerank choisit un document **plus court que le
  pertinent** (44 vs 96 · 38 vs 56 · 36 vs 64 · 38 vs 72 caractères) — jamais le plus long ;
- sa corrélation score↔longueur est **inférieure** à celle du témoin dense ;
- il choisit le plus long dans 22/26 groupes — mais sur ce banc le plus long est TOUJOURS le
  pertinent, donc ces 22 choix réussis n'établissent aucun biais de longueur.

**Verdict H1 : RÉFUTÉE** par les données de ce banc. Les 4 échecs ne sont pas des cas où une
somme non normalisée « gonfle » un long document : ce sont des cas où un document **court**
bat le pertinent. Corriger la recette par une normalisation de longueur irait contre la
vérité terrain de ce banc (voir §4).

---

## 3. Variantes simulables sans serveur (scores stockés)

Réimplémentations strictes (égalités départagées par id croissant), contrôlées par le
§1 (0 écart sur les 3 modes de référence) et par le contrôle meanq (§3.3).

### 3.1 `rrf3` — RRF k=60 sur TROIS listes de rangs (dense + sparse + colbert)

| Banc | success@1 | Échecs | Rang moyen |
|---|---|---|---|
| ZH | **23/26** | 10, 14, 16 | 1,1154 |
| FR | **5/5** | — | 1,0000 |

Mécanisme : rrf3 **corrige le groupe 24** (le colbert y classe 72 en 1er mais seulement d'un
rang ; 70 repasse devant : 0,048916 vs 0,048395) mais **casse les 3 égalités RRF que
l'hybride gagnait par id** sur 10/14/16 (le colbert y classe le distracteur 1er et le
pertinent 2e → 0,048916 vs 0,048652 sur le groupe 10). Résultat : 23/26 > 22/26 (rerank brut)
mais < 26/26 (hybride). La tête colbert apporte plus de bruit que de signal dans la fusion.

### 3.2 `guard θ` — marge colbert normalisée (top1−top2)/(max−min) > θ → colbert, sinon RRF

| θ | success@1 ZH | Échecs ZH | Rang moyen ZH | Marge norm. moy. ZH | success@1 FR |
|---|---|---|---|---|---|
| 0,1 | 23/26 | 10, 14, 16 | 1,1154 | 0,5317 | 5/5 |
| 0,2 | **24/26** | 10, 14 | 1,0769 | 0,5384 | 5/5 |
| 0,5 | **25/26** | 14 | 1,0385 | 0,5801 | 5/5 |

Marges colbert normalisées et branche prise sur les 4 groupes litigieux :

| Groupe | Marge norm. colbert | θ=0,2 | θ=0,5 |
|---|---|---|---|
| 10 | 0,2363 | colbert → ✗ (29) | RRF → ✔ (28) |
| 14 | 0,5451 | colbert → ✗ (41) | colbert → ✗ (41) |
| 16 | 0,1728 | RRF → ✔ (46) | RRF → ✔ (46) |
| 24 | 0,0668 | RRF → ✔ (70) | RRF → ✔ (70) |

Lecture : le guard filtre 3 échecs sur 4 (16 et 24 dès θ=0,2 ; 10 à θ=0,5). **Mais le
groupe 14 est celui où le colbert est le PLUS confiant (marge 0,5451, la plus haute des
quatre) — et c'est précisément là qu'il a tort.** Aucun θ ne le corrige sans casser d'autres
groupes. FR : garde sans effet (2 candidats → marge normalisée toujours 1 → toujours colbert),
5/5 partout.

### 3.3 `meanq` — colbert / |requête| (contrôle anti-bug)

| Banc | success@1 | Ordres identiques au brut |
|---|---|---|
| ZH | 22/26 | **26/26** |
| FR | 5/5 | **5/5** |

Diviser par une constante par groupe est une transformation monotone : l'ordre intra-groupe
doit être inchangé. C'est exactement ce qu'on observe (31/31 groupes, 22/26 inchangé).
**Contrôle anti-bug réussi** : l'implémentation rankBy/évaluation de cette analyse est fiable,
les variantes §3.1-3.2 peuvent être lues telles quelles.

**Synthèse §3 :** la meilleure variante simulée est `guard θ=0,5` à 25/26, toujours sous
l'hybride RRF (26/26), et aucune variante ne corrige le groupe 14.

---

## 4. Aperçu des normalisations par longueur — PROXY « nombre de caractères » (PAS les tokens)

> **Étiquette obligatoire : PROXY, à confirmer par le rejeu live.** Le vrai comptage de tokens
> ColBERT exige de rejouer l'encodage multivectoriel ; ici la longueur est approchée par le
> nombre de caractères (total, et CJK U+4E00–U+9FFF). Les directions des effets sont
> néanmoins si massives que la conclusion qualitative est solide.

| Variante (proxy) | success@1 ZH | top-1 basculés vs RRF (ZH) | success@1 FR | top-1 basculés vs RRF (FR) |
|---|---|---|---|---|
| colbert / √chars(total) | **5/26** | 21/26 (tous sauf 3, 4, 7, 22, 26) | 4/5 | FR-4 |
| colbert / chars(total) | **2/26** | 24/26 (tous sauf 3, 26) | 3/5 | FR-1, FR-4 |
| colbert / √chars(CJK) | **6/26** | 21/26 (tous sauf 4, 5, 21, 22, 26) | indéfinissable | — |
| colbert / chars(CJK) | **2/26** | 26/26 | indéfinissable | — |

- **ZH : effondrement complet.** Aucune des 4 variantes ne corrige les 4 échecs rerank ;
  elles créent 19 à 24 nouveaux échecs. Raison mécanique : le pertinent est le plus long dans
  26/26 groupes (§2.2) — diviser par la longueur pénalise la vérité terrain elle-même.
- **FR :** la division par chars(total) dégrade aussi (4/5 puis 3/5). Les variantes CJK sont
  **indéfinissables** sur les textes français (0 caractère CJK → division par zéro), signalé
  comme invalide dans le JSON, pas compté comme 5/5.
- **Conclusion §4 :** sur ce banc, normaliser MaxSim par la longueur est contre-productif —
  attendu au vu du §2, et cohérent avec la réfutation de H1. À confirmer par rejeu live
  (tokens réels) avant toute décision de code.

---

## 5. Anatomie des 4 échecs rerank (10, 14, 16, 24)

Textes tronqués à 80 caractères ; scores dense / sparse / rrf / colbert ; chevauchement
lexical de surface avec la requête : `charOv` = part des caractères CJK distincts de la
requête présents dans le doc, `bigramOv` = part des bigrammes CJK de la requête présents
dans le doc. Constats = uniquement des faits visibles dans les données.

### Groupe 10 — requête (31/27) : `数据库里说的「事务」是什么意思？它和普通的一组操作有什么区别？`

| id | label | rôle | len | dense | sparse | rrf | colbert | charOv | bigramOv |
|---|---|---|---|---|---|---|---|---|---|
| 28 | 1 | pertinent | 96/85 | 0,6955 | 0,3737 | 0,0325 | 13,3320 | **0,6667** | **0,4000** |
| 29 | 0 | **top1 rerank** | 44/38 | 0,7679 | 0,2196 | 0,0325 | **14,1885** | 0,2917 | 0,1200 |
| 30 | 0 | distracteur | 43/40 | 0,5736 | 0,0866 | 0,0317 | 10,5638 | 0,2083 | 0,0800 |

- 28 : `数据库事务是一组操作的集合，具有ACID四个特性：原子性保证全部成功或全部回滚，一致性、隔离性和持久性保证数据在并发和故障下仍然可靠；普通的一组操作没有这种要么…`
- 29 : `把多条SQL语句写进一个脚本一次发送给数据库执行，也叫事务，主要好处是减少网络往返次数。`
- 30 : `数据库备份就是把数据复制到另一个存储位置，发生灾难时可以用备份文件恢复数据，减少损失。`

**Constats :** le gagnant 29 est une **fausse définition** (le « script SQL » n'est pas la
transaction) de style définition courte (44 car.), avec le chevauchement lexical le plus
**faible** du groupe (0,2917 / 0,12 vs 0,6667 / 0,40 pour le pertinent). L'alignement souple
de MaxSim l'emporte sur l'évidence lexicale.

### Groupe 14 — requête (21/19) : `我已经工作三年了，今年应该有几天带薪年假？`

| id | label | rôle | len | dense | sparse | rrf | colbert | charOv | bigramOv |
|---|---|---|---|---|---|---|---|---|---|
| 40 | 1 | pertinent | 56/50 | 0,6533 | 0,3673 | 0,0325 | 9,3567 | 0,3529 | 0,0556 |
| 41 | 0 | **top1 rerank** | 38/34 | 0,6831 | 0,1992 | 0,0325 | **9,7686** | 0,2353 | **0,0000** |
| 42 | 0 | distracteur | 47/45 | 0,6321 | 0,1492 | 0,0317 | 9,0129 | 0,3529 | 0,0000 |

- 40 : `职工累计工作已满一年不满十年的，年休假为五天；已满十年不满二十年的，年休假为十天；已满二十年的，年休假为十五天。`
- 41 : `元旦、春节、清明节等法定节假日不计入年休假天数，年休假应当连续或者分段安排。`
- 42 : `员工离职时如果还有未休完的年休假，公司应当按照其日工资收入的百分之三百支付未休年休假工资报酬。`

**Constats :** le gagnant 41 n'a **aucun bigramme de requête en commun** (0 vs 0,0556 pour
le pertinent) mais contient deux fois le mot 年休假 ; c'est une règle annexe (jours fériés
non comptés) qui ne répond pas au barème demandé. Le pertinent 40 est la règle chiffrée
(3 ans → 5 jours). Marge colbert normalisée 0,5451 : l'erreur la plus « confiante » des quatre.

### Groupe 16 — requête (24/22) : `公司说试用期工资只有正式工资的一半，这样合法吗？`

| id | label | rôle | len | dense | sparse | rrf | colbert | charOv | bigramOv |
|---|---|---|---|---|---|---|---|---|---|
| 46 | 1 | pertinent | 64/62 | 0,7033 | 0,4321 | 0,0325 | 11,4814 | 0,3500 | 0,2000 |
| 47 | 0 | distracteur | 39/36 | 0,6008 | 0,2736 | 0,0317 | 9,1528 | 0,2500 | 0,1000 |
| 48 | 0 | **top1 rerank** | 36/34 | 0,7294 | 0,3068 | 0,0325 | **11,9678** | **0,5500** | **0,3500** |

- 46 : `劳动者在试用期的工资不得低于本单位相同岗位最低档工资或者劳动合同约定工资的百分之八十，并且不得低于用人单位所在地的最低工资标准。`
- 47 : `试用期的长短由劳动合同期限决定：合同期限三年以上的，试用期最长不得超过六个月。`
- 48 : `只要员工本人书面同意，公司就可以与员工约定低于正式工资标准的试用期工资。`

**Constats :** le gagnant 48 est une **règle juridiquement fausse** (le consentement écrit ne
permet pas de passer sous le plancher légal) qui est le **miroir lexical** de la question :
chevauchement le plus élevé du groupe (0,55 / 0,35). Ici MaxSim suit le lexique… et aboutit
à la réponse factuellement fausse. Le pertinent 46 porte le chiffre exact (80 %).

### Groupe 24 — requête (20/18) : `这次竞标失败，对我们来说是不是只有坏事？`

| id | label | rôle | len | dense | sparse | rrf | colbert | charOv | bigramOv |
|---|---|---|---|---|---|---|---|---|---|
| 70 | 1 | pertinent | 72/64 | 0,4404 | 0,0000 | 0,0328 | 5,8425 | 0,3529 | 0,0588 |
| 71 | 0 | distracteur | 31/25 | 0,3920 | 0,0000 | 0,0320 | 4,7536 | 0,1176 | 0,0000 |
| 72 | 0 | **top1 rerank** | 38/34 | 0,4127 | 0,0000 | 0,0320 | **5,9205** | 0,1765 | 0,0000 |

- 70 : `「塞翁失马，焉知非福」讲的是边塞老人丢了马，邻居来安慰他，他却说这未必不是福气，后来走失的马果然带回了一匹骏马；祸与福在一定条件下可以互相转化。`
- 71 : `「破釜沉舟」出自项羽的故事，比喻下定决心、不留退路、拼死一搏。`
- 72 : `「祸不单行」指不幸的事往往接二连三地发生，提醒人们在遭遇挫折时更要小心防范。`

**Constats :** le gagnant 72 (祸不单行, « les malheurs s'accumulent ») est le chengyu
**sémantiquement opposé** à la réponse attendue ; il « répond » littéralement oui à la
question. Marge colbert quasi nulle : −0,0780 brut, 0,0668 normalisée (dense, lui, sépare
70 avec +0,0277). Le sparse est nul partout : ce groupe n'a **aucun** signal lexical.
(Rappel du §6 du rapport 01 : Thomas juge que le doc 71 répond — dans sa lecture, les trois
modes sont en échec sur cette paire.)

**Constat transversal des 4 échecs :** 4/4 gagnants plus courts que le pertinent ;
3/4 style « définition / règle » courte ; 2/4 avec chevauchement lexical **inférieur** au
pertinent (10, 14) ; 1/4 miroir lexical factuellement faux (16) ; 1/4 opposé sémantique
sur marge quasi nulle (24).

---

## 6. Verdicts par hypothèse

| Hypothèse | Verdict | Faits mesurés à l'appui |
|---|---|---|
| **H1 — recette MaxSim (somme non normalisée) → biais de longueur de document** | **RÉFUTÉE** (sur ce banc) | Les 4 échecs choisissent un doc PLUS COURT que le pertinent (44 vs 96 · 38 vs 56 · 36 vs 64 · 38 vs 72 car.), jamais le plus long ; corrélation colbert↔longueur (Pearson 0,4636, Spearman 0,3647) INFÉRIEURE au témoin dense (0,5382 / 0,5398) ; la normalisation par longueur (proxy chars) s'effondre : 5/26 (√) et 2/26 (/), car le pertinent est le plus long dans 26/26 groupes. |
| **H2 — têtes ColBERT int8 dégradées** | **Hors périmètre** (pas de verdict) | Réservé aux mesures live (parité int8/fp32, rejeu des 4 groupes) + littérature. Les données déjà mesurées ne peuvent pas départager H2 de H3. |
| **H3 — MaxSim inadapté à ce banc** | **ÉTAYÉE** (signal, pas preuve) | Échecs structurés, pas aléatoires : MaxSim récompense des définitions/règles courtes (10, 14, 16) et un chengyu opposé sur marge quasi nulle (24) ; l'alignement souple bat l'évidence lexicale sur 10 et 14 ; le guard θ (23→24→25/26 avec θ) corrige 3 échecs mais JAMAIS le groupe 14 — où le colbert est le plus confiant (0,5451) ; rrf3 (23/26) reste sous l'hybride (26/26). |

**Réserves honnêtes :** (1) 26 + 5 groupes = petit banc — « signal, pas preuve » ; (2) H3
étayée n'innocente pas H2 : une tête int8 dégradée produirait des échecs de même forme ;
(3) le verdict H1 vaut pour ce banc (où le pertinent est toujours le plus long) ; un banc
sans ce confondant mériterait une contre-vérification. **La décision finale revient au lead.**

---

## Annexe — fichiers produits

- `data/02-diagnostic-tables.json` — toutes les tables de synthèse, tout nombre calculé
  (intégrité, longueurs/corrélations, 4 tableaux d'échecs, variantes rrf3/guard/meanq,
  proxy normalisations, anatomie des 4 échecs), horodatage ISO 8601
  (2026-12-19T12:50:53Z / 13:50:53 Europe/Paris).
- `campagne/analysis/diagnostic.mjs` — le script reproductible (réimplémentations strictes
  de rankBy/RRF, corrélations Pearson/Spearman avec rangs moyens, toutes les variantes).
- Aucune autre écriture dans le dépôt (contrainte de mission respectée).
