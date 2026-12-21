# 10-mise-a-jour-post-decision-2026-12-21.md — Textes de remplacement EXACTS à appliquer (phase B)

> **Auteur :** banc-decision (passe ciblée), 2026-12-21 (~19:00 Europe/Paris).
> **Objet :** les textes ci-dessous sont PRÊTS À APPLIQUER mais **ne sont PAS appliqués ici** —
> le lead les appliquera après la contre-revue V4 Pro en cours, pour éviter des écritures
> concurrentes. Chaque nouveau chiffre porte la date 2026-12-21, la mention « banc soldé
> (décision Thomas) » et la réserve « signal, pas preuve ».
>
> **Décisions de Thomas (2026-12-21 ~18:45, consignées dans `09-rejugement-paires-2026-12-21.md` §9) :**
> paire 24 RETIRÉE (« Je maintiens 71 ») · paire 16 CONSERVÉE, label 46 confirmé · paire 14
> NON tranchée → RETRAIT PAR DÉFAUT, révocable jusqu'à la remise finale. La décision par paire
> **prime** sur `data/banc-zh-23-groupes.json` (qui retirait 14/16/24 d'un bloc).

---

## 1. Chiffres de référence (recalculés par arithmétique seule depuis les JSON bruts du 19/12 — aucune re-mesure)

**Variante PAR DÉFAUT — 24 groupes = 26 − {14, 24}** (celle qui s'applique sauf réintégration de la paire 14) :

| Mode | int8 | fp32 |
|---|---|---|
| dense | **22/24** (échecs : groupes 10, 16) | 22/24 |
| RRF k=60 | **24/24** | 24/24 |
| rerank MaxSim | **22/24** (échecs : groupes 10, 16) | 22/24 |
| bloc FR (5 groupes) | 5/5 | 5/5 |
| Total jugé | **29 groupes** (24 ZH + 5 FR) | 29 groupes |

**Variante ALTERNATIVE — 25 groupes = 26 − {24}** (si Thomas réintègre la paire 14 avec « le doc 40 répond ») :

| Mode | int8 | fp32 |
|---|---|---|
| dense | **22/25** (échecs : groupes 10, 14, 16) | 22/25 |
| RRF k=60 | **25/25** | 25/25 |
| rerank MaxSim | **22/25** (échecs : groupes 10, 14, 16) | 22/25 |
| bloc FR (5 groupes) | 5/5 | 5/5 |
| Total jugé | **30 groupes** (25 ZH + 5 FR) | 30 groupes |

Source machine : `data/2026-12-21-banc-solde.json` (décisions verbatim + groupes soldés + agrégats).

---

## 2. `README.md` — bloc roadmap hybride (actuellement lignes 550-556)

**Texte ACTUEL (à remplacer, depuis « **Measured 2026-12-19** » jusqu'à « → top-K → optional MaxSim rerank. ») :**

> **Measured 2026-12-19** (26 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md`):
> success@1 dense 23/26, RRF k=60 26/26, RRF+rerank 22/26 — **the ColBERT MaxSim rerank
> degrades ranking on this bench** (int8; 23/26 with a third-party fp32 3-head export) and is
> therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal,
> not proof (31-group bench, 3 pairs unjudged/contested). Reference recipe: RRF k=60
> (dense+sparse) → top-K → optional MaxSim rerank.

**REMPLACEMENT — variante PAR DÉFAUT (24 groupes) :**

> **Measured 2026-12-19, bench settled by Thomas on 2026-12-21** (24 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md` and `09-rejugement-paires-2026-12-21.md`):
> success@1 dense 22/24, RRF k=60 24/24, RRF+rerank 22/24 — **the ColBERT MaxSim rerank
> degrades ranking on this bench** (int8; 22/24 with a third-party fp32 3-head export) and is
> therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal,
> not proof (29-group bench); pairs 14 (left unjudged) and 24 (Thomas maintains that doc 71
> answers) were withdrawn on 2026-12-21. Reference recipe: RRF k=60
> (dense+sparse) → top-K → optional MaxSim rerank.

**REMPLACEMENT — variante ALTERNATIVE (25 groupes, si la paire 14 est réintégrée) :**

> **Measured 2026-12-19, bench settled by Thomas on 2026-12-21** (25 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md` and `09-rejugement-paires-2026-12-21.md`):
> success@1 dense 22/25, RRF k=60 25/25, RRF+rerank 22/25 — **the ColBERT MaxSim rerank
> degrades ranking on this bench** (int8; 22/25 with a third-party fp32 3-head export) and is
> therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal,
> not proof (30-group bench); pair 24 (Thomas maintains that doc 71 answers) was withdrawn on
> 2026-12-21, pair 14 re-judged (doc 40 answers). Reference recipe: RRF k=60
> (dense+sparse) → top-K → optional MaxSim rerank.

---

## 3. `docs/recette-hybride.md` §7 — les deux puces de tête (actuellement lignes 90-96)

**Texte ACTUEL (à remplacer) :**

> - La qualité de l'hybride est mesurée (2026-12-19, banc-zh 26 groupes ZH + 5 FR, binaire
>   v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md`) : dense 23/26, RRF k=60
>   26/26, RRF+rerank 22/26. C'est un SIGNAL (31 groupes), pas une preuve.
> - Le rerank ColBERT MaxSim est **expérimental** : mesuré 22/26 (export int8) et 23/26
>   (export fp32 3-têtes tiers), contre 26/26 pour le RRF seul — le rerank DÉGRADE le classement
>   sur ce banc dans les deux précisions ; ne l'activer (`--rerank`) qu'en connaissance de cause,
>   jamais le présenter comme un gain de qualité garanti.

**REMPLACEMENT — variante PAR DÉFAUT (24 groupes) :**

> - La qualité de l'hybride est mesurée (2026-12-19, banc-zh soldé par décision de Thomas le
>   2026-12-21 : 24 groupes ZH + 5 FR, binaire v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md`
>   et `09-rejugement-paires-2026-12-21.md`) : dense 22/24, RRF k=60 24/24, RRF+rerank 22/24.
>   C'est un SIGNAL (29 groupes), pas une preuve ; les paires 14 (non tranchée) et 24 (Thomas
>   maintient que le doc 71 répond) ont été retirées le 2026-12-21.
> - Le rerank ColBERT MaxSim est **expérimental** : mesuré 22/24 (export int8) et 22/24
>   (export fp32 3-têtes tiers), contre 24/24 pour le RRF seul — le rerank DÉGRADE le classement
>   sur ce banc dans les deux précisions ; ne l'activer (`--rerank`) qu'en connaissance de cause,
>   jamais le présenter comme un gain de qualité garanti.

**REMPLACEMENT — variante ALTERNATIVE (25 groupes, si la paire 14 est réintégrée) :**

> - La qualité de l'hybride est mesurée (2026-12-19, banc-zh soldé par décision de Thomas le
>   2026-12-21 : 25 groupes ZH + 5 FR, binaire v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md`
>   et `09-rejugement-paires-2026-12-21.md`) : dense 22/25, RRF k=60 25/25, RRF+rerank 22/25.
>   C'est un SIGNAL (30 groupes), pas une preuve ; la paire 24 (Thomas maintient que le doc 71
>   répond) a été retirée le 2026-12-21 ; la paire 14 a été re-jugée (le doc 40 répond).
> - Le rerank ColBERT MaxSim est **expérimental** : mesuré 22/25 (export int8) et 22/25
>   (export fp32 3-têtes tiers), contre 25/25 pour le RRF seul — le rerank DÉGRADE le classement
>   sur ce banc dans les deux précisions ; ne l'activer (`--rerank`) qu'en connaissance de cause,
>   jamais le présenter comme un gain de qualité garanti.

---

## 4. `docs/preparation-communication-2026-12-21/01-synthese-communication.md`

### 4.1 EN §2 « Hybrid quality » + « Rerank » (actuellement lignes 52-54)

**Texte ACTUEL :**

> - **Hybrid quality, 2026-12-19** (31 judged groups: 26 ZH + 5 FR): dense 23/26, RRF k=60 **26/26**.
>   This is a **signal, not a proof** (small bench): the 3 RRF gains are perfect ties broken by id (zero margin), and 3 pairs remain unsettled (14 and 16 unjudged, 24 contested).
> - **Rerank is EXPERIMENTAL, 2026-12-19** (frozen v0.2.3): 22/26 int8, 23/26 fp32, vs 26/26 for RRF alone — the MaxSim rerank **degrades** on this bench; it is never presented as a strength.

**REMPLACEMENT — variante PAR DÉFAUT (24 groupes) :**

> - **Hybrid quality, 2026-12-19, bench settled by Thomas on 2026-12-21** (29 judged groups: 24 ZH + 5 FR): dense 22/24, RRF k=60 **24/24**.
>   This is a **signal, not a proof** (small bench): pairs 14 (left unjudged) and 24 (Thomas maintains that doc 71 answers) were withdrawn on 2026-12-21; the 2 RRF gains are perfect ties broken by id (zero margin).
> - **Rerank is EXPERIMENTAL, 2026-12-19** (frozen v0.2.3, bench settled 2026-12-21): 22/24 int8, 22/24 fp32, vs 24/24 for RRF alone — the MaxSim rerank **degrades** on this bench; it is never presented as a strength.

**REMPLACEMENT — variante ALTERNATIVE (25 groupes) :**

> - **Hybrid quality, 2026-12-19, bench settled by Thomas on 2026-12-21** (30 judged groups: 25 ZH + 5 FR): dense 22/25, RRF k=60 **25/25**.
>   This is a **signal, not a proof** (small bench): pair 24 (Thomas maintains that doc 71 answers) was withdrawn on 2026-12-21, pair 14 re-judged (doc 40 answers); the 3 RRF gains are perfect ties broken by id (zero margin).
> - **Rerank is EXPERIMENTAL, 2026-12-19** (frozen v0.2.3, bench settled 2026-12-21): 22/25 int8, 22/25 fp32, vs 25/25 for RRF alone — the MaxSim rerank **degrades** on this bench; it is never presented as a strength.

### 4.2 EN RESERVES n°2 (actuellement ligne 72)

**Texte ACTUEL :**

> 2. **31 groups = a small bench** → "signal, not proof"; 3 pairs unsettled (14/16 unjudged, 24 contested); the 3 RRF gains are ties broken by id (zero margin).

**REMPLACEMENT — variante PAR DÉFAUT :**

> 2. **29 groups = a small bench** → "signal, not proof"; pairs 14 and 24 withdrawn on 2026-12-21 (14 left unjudged; 24: Thomas maintains doc 71 answers); the 2 RRF gains are ties broken by id (zero margin).

**REMPLACEMENT — variante ALTERNATIVE :**

> 2. **30 groups = a small bench** → "signal, not proof"; pair 24 withdrawn on 2026-12-21 (Thomas maintains doc 71 answers); the 3 RRF gains are ties broken by id (zero margin).

### 4.3 ZH §2 (actuellement lignes 131-133)

**Texte ACTUEL :**

> - **混合检索质量，2026-12-19**（31 组人工判定：26 中文 + 5 法文）：稠密 23/26，RRF k=60 **26/26**。
>   这是**信号，不是证明**（小规模测试集）：RRF 的 3 个增益是满分平局按 id 裁定（零优势），且 3 组悬而未决（14、16 未判定，24 有争议）。
> - **Rerank 为实验性功能，2026-12-19**（冻结的 v0.2.3）：int8 22/26，fp32 23/26，对比 RRF 单独 26/26——MaxSim rerank 在此测试集上**降低**质量；绝不作为卖点呈现。

**REMPLACEMENT — variante PAR DÉFAUT (24 组) :**

> - **混合检索质量，2026-12-19，测试集经 Thomas 于 2026-12-21 定案**（29 组人工判定：24 中文 + 5 法文）：稠密 22/24，RRF k=60 **24/24**。
>   这是**信号，不是证明**（小规模测试集）：第 14 组（未判定）与第 24 组（Thomas 坚持第 71 号文档回答该问题）于 2026-12-21 撤回；RRF 的 2 个增益是满分平局按 id 裁定（零优势）。
> - **Rerank 为实验性功能，2026-12-19**（冻结的 v0.2.3，测试集 2026-12-21 定案）：int8 22/24，fp32 22/24，对比 RRF 单独 24/24——MaxSim rerank 在此测试集上**降低**质量；绝不作为卖点呈现。

**REMPLACEMENT — variante ALTERNATIVE (25 组) :**

> - **混合检索质量，2026-12-19，测试集经 Thomas 于 2026-12-21 定案**（30 组人工判定：25 中文 + 5 法文）：稠密 22/25，RRF k=60 **25/25**。
>   这是**信号，不是证明**（小规模测试集）：第 24 组（Thomas 坚持第 71 号文档回答该问题）于 2026-12-21 撤回；第 14 组经重新判定（第 40 号文档回答该问题）；RRF 的 3 个增益是满分平局按 id 裁定（零优势）。
> - **Rerank 为实验性功能，2026-12-19**（冻结的 v0.2.3，测试集 2026-12-21 定案）：int8 22/25，fp32 22/25，对比 RRF 单独 25/25——MaxSim rerank 在此测试集上**降低**质量；绝不作为卖点呈现。

### 4.4 ZH 保留意见 n°2 (actuellement ligne 151)

**Texte ACTUEL :**

> 2. **31 组 = 小规模测试集** → 「信号，不是证明」；3 组悬而未决（14/16 未判定，24 有争议）；RRF 的 3 个增益是平局按 id 裁定（零优势）。

**REMPLACEMENT — variante PAR DÉFAUT :**

> 2. **29 组 = 小规模测试集** → 「信号，不是证明」；第 14 组与第 24 组于 2026-12-21 撤回（14 未判定；24：Thomas 坚持第 71 号文档回答）；RRF 的 2 个增益是平局按 id 裁定（零优势）。

**REMPLACEMENT — variante ALTERNATIVE :**

> 2. **30 组 = 小规模测试集** → 「信号，不是证明」；第 24 组于 2026-12-21 撤回（Thomas 坚持第 71 号文档回答）；RRF 的 3 个增益是平局按 id 裁定（零优势）。

### 4.5 Traçabilité « tableau 10 → document » (actuellement ligne 183)

**Texte ACTUEL :**

> | 4 — 3 têtes + hybride RRF sans Python | EN §1 « Structural delta » + §2 « Hybrid quality », ZH §1 「结构性差距」 + §2 「混合检索质量」 |

**REMPLACEMENT (unique, valable pour les deux variantes — les chiffres à citer sont ceux de la variante appliquée) :**

> | 4 — 3 têtes + hybride RRF sans Python | EN §1 « Structural delta » + §2 « Hybrid quality » (chiffres banc soldé 2026-12-21 — décision Thomas, voir `09-rejugement-paires-2026-12-21.md` : 22/24 · 24/24 · 22/24 par défaut ; 22/25 · 25/25 · 22/25 si la paire 14 est réintégrée), ZH §1 「结构性差距」 + §2 「混合检索质量」 |

---

## 5. Consignes d'application (pour le lead)

1. **Variante à appliquer par défaut : 24 groupes** (26 − {14, 24}). Si Thomas réintègre la
   paire 14 (« le doc 40 répond ») avant la remise finale, appliquer la variante 25 groupes.
2. **Ne PAS réécrire les JSON du 19/12** (`2026-12-19T131050-*`, `2026-12-19T200900-*`) :
   ils restent l'enregistrement daté des mesures. Le re-datage vit dans
   `data/2026-12-21-banc-solde.json` (créé par cette passe, aucun serveur lancé).
3. **`docs/passe-perfection-2026-12-08/data/banc-zh.json`** (banc d'origine, 26 groupes) :
   inchangé. **`data/banc-zh-23-groupes.json`** : reste committé tel quel mais est **supplanté
   par la décision par paire** (24 groupes par défaut, 16 conservée) — énoncé noir sur blanc
   dans `09-rejugement-paires-2026-12-21.md` §9 et dans le champ `regle` du JSON banc soldé.
4. **DO NOT SAY n°3 (EN l. 84) / 禁止说法 n°3 (ZH l. 163)** : inchangés dans tous les cas
   (« signal, pas preuve » + départage par id restent vrais).
5. Aucun commit, aucun push dans ce dossier — l'application des remplacements se fait par le
   lead après la contre-revue V4 Pro en cours.
