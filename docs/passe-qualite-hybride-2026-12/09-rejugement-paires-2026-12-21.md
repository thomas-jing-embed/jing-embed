# 09-rejugement-paires-2026-12-21.md — Dossier de décision : paires 14, 16, 24 du banc-zh (chantier n°3 « banc soldé », PHASE A)

> **Auteur :** banc-decision (sous-agent de la passe ciblée), 2026-12-21.
> **Objet :** préparer la décision de **Thomas** sur les 3 paires litigieuses du banc-zh
> (14, 16, 24). **Aucune décision n'est prise ici** — c'est Thomas qui tranche, le lead lui
> présente ce dossier. Aucune re-mesure : tout est recalculé depuis les JSON bruts du
> 2026-12-19. Aucun autre fichier modifié, aucun commit, aucun push.
>
> **Règle de lecture tenue :** « signal, pas preuve » — un banc de retrieval ne doit jamais
> porter de label non validé par le juge humain. Règle de jugement du banc :
> `docs/passe-perfection-2026-12-08/banc-zh.md` §6 (verdict binaire par document ; §6.3
> « partiel = non pertinent » ; §6.4 « jamais deux bonnes réponses par groupe » ; §6.5
> « une réponse FAUSSE = non pertinent, même si elle répond »).

---

## 1. Contrôles d'intégrité (faits moi-même, preuves ci-dessous)

| Contrôle | Attendu | Mesuré | Verdict |
|---|---|---|---|
| `banc-zh.json` (passe-perfection 2026-12-08) | 26 groupes / 78 lignes / 26 positifs | 26 / 78 / 26 (+ 52 négatifs) | ✔ |
| `banc-zh-23-groupes.json` (committé C6) | banc-zh.json − {14, 16, 24} | 23 groupes / 69 lignes / 23 positifs ; groupes manquants = **14, 16, 24** ; ids retirés = **40-42, 46-48, 70-72** ; 0 différence texte/label sur les 69 ids communs | ✔ |
| Agrégats 26 groupes (recalculés depuis `data/2026-12-19T131050-banc-zh.json`) | = agrégats annoncés 23/26 · 26/26 · 22/26 | dense **23/26** (échecs 10,14,16) · RRF **26/26** · rerank int8 **22/26** (échecs 10,14,16,24) | ✔ |
| Agrégats fp32 (recalculés depuis `data/2026-12-19T200900-fp32-banc-zh.json`) | dense 23/26 · RRF 26/26 · rerank 23/26 | dense **23/26** (10,14,16) · RRF **26/26** · rerank **23/26** (10,14,16 — corrige 24) | ✔ |
| Agrégats 23 groupes (recalculés, arithmétique seule) | à vérifier sans deviner | dense **22/23** (seul échec restant : 10) · RRF **23/23** · rerank int8 **22/23** (seul échec restant : 10) | ✔ **la conjecture « 21/23 » est RÉFUTÉE** |
| fp32 sur 23 groupes (recalculé) | — | dense **22/23** · RRF **23/23** · rerank **22/23** (seul échec restant : 10) | ✔ |
| `git status --porcelain` | seul 09 en ?? | les `M` (README_ZH.md, LANCEMENT-CHINE.md, STRATEGIE.md) et les autres `??` **préexistaient** (autres sessions, cf. 05-decision.md en-tête) ; ma seule écriture = ce fichier 09 | ✔ |

**Pourquoi « 21/23 » était faux :** sur les 23 groupes, les échecs rerank int8 retirés sont
exactement 14, 16 et 24 ; l'unique échec rerank restant est le **groupe 10** (confirmé par
Thomas, fausse définition « transaction = lot de SQL »). 23 − 1 = 22/23, pas 21/23. Même
logique pour le dense (échecs restants : 10 seul) et pour le fp32.

---

## 2. Rappel des faits mesurés (2026-12-19, binaire v0.2.3 gelé `53b3d9c`)

### 2.1 Les 3 gains RRF sont des égalités parfaites départagées par id

Le sparse inverse l'erreur du dense sur 10, 14, 16 — et la fusion RRF k=60 transforme son
avantage en **égalité exacte** (marge nulle), départagée par l'ordre des id (convention
déterministe du script de campagne) :

| Groupe | cos pertinent | cos distracteur | sparse pertinent | sparse distracteur | RRF pertinent | RRF distracteur |
|---|---|---|---|---|---|---|
| 10 (transaction, verdict CONFIRMÉ) | 0,695549 (28) | 0,767925 (29, fausse définition) | 0,373702 (28) | 0,219573 (29) | **0,032522** | **0,032522 — égalité** (28 gagne par id) |
| **14** (congés) | 0,653256 (40) | 0,683081 (41, jours fériés) | 0,367262 (40) | 0,199164 (41) | **0,032522** | **0,032522 — égalité** (40 gagne par id) |
| **16** (salaire d'essai) | 0,703310 (46) | 0,729412 (48, règle FAUSSE) | 0,432106 (46) | 0,306765 (48) | **0,032522** | **0,032522 — égalité** (46 gagne par id) |

**Lecture honnête :** la marge réelle de l'hybride sur ces 3 groupes est **zéro**. Le sparse
fait son travail (pertinent 1er en score sparse), mais la fusion transforme l'avantage en
égalité. Sur un groupe de 3 candidats, la marge RRF est quantifiée (0 ; 0,000529 ; 0,000785).

### 2.2 Ordres et marges par mode sur les 3 paires à trancher (int8, 2026-12-19 13:10)

| Paire | dense (ordre · marge brute · marge norm.) | RRF k=60 | rerank int8 (ordre · marge · marge norm.) | rerank fp32 (ordre · marge · marge norm.) |
|---|---|---|---|---|
| **14** | 41,40,42 ✗ · −0,029825 · −0,585174 | 40,41,42 ✔ · **0** (égalité 40=41 par id) | 41,40,42 ✗ · −0,411903 · −0,545101 | 41,40,42 ✗ · −0,304985 · −0,401818 |
| **16** | 48,46,47 ✗ · −0,026103 · −0,202884 | 46,48,47 ✔ · **0** (égalité 46=48 par id) | 48,46,47 ✗ · −0,486372 · −0,172780 | 48,46,47 ✗ · −1,094914 · −0,321705 |
| **24** | 70,72,71 ✔ · +0,027690 · +0,572077 | 70,71,72 ✔ · +0,000785 · +1 | 72,70,71 ✗ · −0,077979 · −0,066828 | 70,72,71 ✔ · +0,088310 · +0,057786 |

Scores bruts (JSON 13:10) — **14** : cos 40=0,653256 / 41=0,683081 / 42=0,632113 ; sparse
40=0,367262 / 41=0,199164 / 42=0,149174 ; colbert 40=9,356676 / 41=9,768579 / 42=9,012934.
**16** : cos 46=0,703310 / 47=0,600755 / 48=0,729412 ; sparse 46=0,432106 / 47=0,273553 /
48=0,306765 ; colbert 46=11,481413 / 47=9,152800 / 48=11,967785. **24** : cos
70=0,440401 / 71=0,391999 / 72=0,412711 ; sparse 0 pour les trois ; colbert
70=5,842523 / 71=4,753638 / 72=5,920503.

**Verdicts de Thomas du 2026-12-19 (rappel, consignés dans 01-resultats.md §6 et 05-decision.md §8) :**
- **14 : non tranchée** — « je ne sais pas » au 2e tour (1er choix non maintenu) ;
- **16 : non tranchée** — « je ne sais pas » ;
- **24 : contestée** — Thomas maintient que le doc 71 (破釜沉舟) répond → selon sa lecture,
  dense, RRF et rerank échouent tous les trois sur cette paire.

**Conséquence actuelle :** la supériorité mesurée du RRF (26/26 vs 23/26) repose pour 2 de
ses 3 gains (14, 16) sur des labels que le juge humain n'a pas validés, et pour les 3 sur
des égalités RRF. Le rerank échoue sur 14/16 dans les deux précisions (échecs communs int8
et fp32 — pas des artefacts int8) et sur 24 en int8 seulement.

---

## 3. Fiche paire 14 — « congés annuels » (juridique-travail, moyenne, paire lexicale spec §7.5)

### 3.1 Requête
- ZH : 我已经工作三年了，今年应该有几天带薪年假？
- FR (traduction du banc) : « Je travaille depuis trois ans : combien de jours de congés annuels payés cette année ? »

### 3.2 Les 3 candidats (id + texte intégral + label porté par le banc)

| id | label | Texte ZH intégral | FR (traduction du banc) |
|---|---|---|---|
| 40 | **1** (pertinent attendu) | 职工累计工作已满一年不满十年的，年休假为五天；已满十年不满二十年的，年休假为十天；已满二十年的，年休假为十五天。 | « 1 à 10 ans d'ancienneté cumulative : 5 jours ; 10 à 20 ans : 10 jours ; 20 ans et plus : 15 jours. » |
| 41 | 0 | 元旦、春节、清明节等法定节假日不计入年休假天数，年休假应当连续或者分段安排。 | « Les jours fériés (Nouvel An, Fête du Printemps, Qingming…) ne comptent pas dans les congés annuels, qui se prennent de façon continue ou fractionnée. » |
| 42 | 0 | 员工离职时如果还有未休完的年休假，公司应当按照其日工资收入的百分之三百支付未休年休假工资报酬。 | « Au départ du salarié, les congés annuels non pris sont indemnisés à 300 % du salaire journalier. » |

### 3.3 L'enjeu factuel (le point exact à trancher)

La requête demande **un nombre de jours** (« 几天 ») pour 3 ans d'ancienneté. Le doc 40 donne
le barème exact (3 ans → **5 jours**). Le doc 41 parle des jours fériés (ils ne comptent pas
dans les congés) mais **ne donne aucun nombre** : selon la règle du banc §6.3 (« un doc à
moitié utile — la bonne règle mais pas la valeur demandée — = non pertinent »), 41 est non
pertinent s'il ne répond pas au nombre. Le doc 42 porte sur le solde de congés au départ
(300 %), pas sur le droit annuel. La règle du banc demande **UN seul pertinent** par groupe
(§6.4) : si Thomas jugeait que 41 « répond aussi », la paire aurait deux bonnes réponses et
devrait être réécrite, pas simplement re-étiquetée.

### 3.4 Verdicts antérieurs de Thomas
- 2026-12-19 (2e tour) : **« je ne sais pas »** — 1er choix non maintenu → paire non
  tranchée, label 40 « attendu, non confirmé ».

### 3.5 Options (agrégats recalculés depuis le JSON 13:10 ; int8, fp32 entre parenthèses pour le rerank)

| Option | Contenu | Classements relus sur 14 | Nouveaux agrégats (26 groupes) |
|---|---|---|---|
| **A — Confirmer le label attendu** | 40 pertinent ; 41 et 42 non pertinents | dense ✗ · RRF ✔ (égalité par id) · rerank ✗ | **inchangés** : dense 23/26 · RRF 26/26 · rerank 22/26 (fp32 23/26) — l'échec dense et rerank sur 14 est alors **confirmé par Thomas** |
| **B — Trancher l'inverse** | 41 pertinent (et 40 non pertinent — sinon doublon → réécrire, §6.4) | dense ✔ (41 en tête) · RRF ✗ (40 en tête) · rerank ✔ (41 en tête) | dense **24/26** · RRF **25/26** · rerank **23/26** (fp32 **24/26**) — labels du banc à corriger (40→0, 41→1) |
| **C — Retirer la paire** | 14 sort du banc | — | 25 groupes : dense **23/25** (✗ 10,16) · RRF **25/25** · rerank **22/25** (✗ 10,16,24) (fp32 **23/25**) |

### 3.6 Recommandation (banc-decision, 2026-12-21)

**Option A**, si Thomas accepte de trancher sur le français seul — le point est décidable
sans expertise : la requête demande un nombre de jours, le doc 41 n'en donne aucun
(« partiel = non pertinent », règle §6.3). Le litige mesuré (dense et rerank choisissent 41)
n'est alors pas une ambiguïté du banc mais un **échec réel** des deux modes, exactement ce
que le banc est fait pour attraper. **Si Thomas ne veut pas trancher maintenant : option C
(retrait)** — un banc ne doit pas porter de label non validé (règle « signal, pas preuve »).
Jamais B « par défaut » : inverser un label sans conviction remplacerait un doute par un
autre doute.

---

## 4. Fiche paire 16 — « salaire d'essai à 50 % » (juridique-travail, facile, paire lexicale spec §7.5)

### 4.1 Requête
- ZH : 公司说试用期工资只有正式工资的一半，这样合法吗？
- FR (traduction du banc) : « L'entreprise annonce un salaire d'essai égal à la moitié du salaire normal : est-ce légal ? »

### 4.2 Les 3 candidats (id + texte intégral + label porté par le banc)

| id | label | Texte ZH intégral | FR (traduction du banc) |
|---|---|---|---|
| 46 | **1** (pertinent attendu) | 劳动者在试用期的工资不得低于本单位相同岗位最低档工资或者劳动合同约定工资的百分之八十，并且不得低于用人单位所在地的最低工资标准。 | « Le salaire d'essai ne peut être inférieur à 80 % du salaire le plus bas du même poste ou du salaire convenu au contrat, ni au salaire minimum local. » |
| 47 | 0 | 试用期的长短由劳动合同期限决定：合同期限三年以上的，试用期最长不得超过六个月。 | « La durée d'essai dépend de la durée du contrat : pour 3 ans et plus, maximum 6 mois. » |
| 48 | 0 (règle FAUSSE) | 只要员工本人书面同意，公司就可以与员工约定低于正式工资标准的试用期工资。 | « Dès lors que le salarié donne son accord écrit, l'entreprise peut convenir d'un salaire d'essai inférieur au salaire normal. » *(règle FAUSSE en droit : l'accord écrit ne déroge pas au plancher légal)* |

### 4.3 L'enjeu factuel (le point exact à trancher)

La requête demande si **50 % du salaire normal** est légal en période d'essai. Le doc 46 donne
le plancher exact (**≥ 80 %** du salaire convenu et ≥ salaire minimum local — la moitié est
illégale). Le doc 47 parle de la **durée** d'essai (autre paramètre) : il est classé 3e par
les trois modes et n'est pas le litige. Le doc 48 énonce une **règle fausse** (« l'accord
écrit permet de baisser le salaire ») — c'est le piège documenté du banc (banc-zh.md §6.5 et
§8.3 : distracteur « réponse fausse » volontaire). **La règle du banc tranche déjà ce cas :
faux = non pertinent, même si le doc « répond »** (§6.5). C'est précisément le point que
Thomas doit valider : dense et rerank mettent la règle fausse en tête.

### 4.4 Verdicts antérieurs de Thomas
- 2026-12-19 (2e tour) : **« je ne sais pas »** → paire non tranchée, label 46 non confirmé.

### 4.5 Options (agrégats recalculés depuis le JSON 13:10)

| Option | Contenu | Classements relus sur 16 | Nouveaux agrégats (26 groupes) |
|---|---|---|---|
| **A — Confirmer le label attendu** | 46 pertinent ; 48 (faux) non pertinent — application de la règle §6.5 | dense ✗ · RRF ✔ (égalité par id) · rerank ✗ | **inchangés** : dense 23/26 · RRF 26/26 · rerank 22/26 (fp32 23/26) — échec dense et rerank sur 16 **confirmé par Thomas** |
| **B — Trancher l'inverse** | 48 pertinent — exige d'abord de **changer la règle du banc** (§6.5 : faux = pertinent s'il « répond »), sinon le banc devient incohérent | dense ✔ (48 en tête) · RRF ✗ (46 en tête) · rerank ✔ (48 en tête) | dense **24/26** · RRF **25/26** · rerank **23/26** (fp32 **24/26**) — labels à corriger (46→0, 48→1) + règle §6.5 à retrancher |
| **C — Retirer la paire** | 16 sort du banc | — | 25 groupes : dense **23/25** (✗ 10,14) · RRF **25/25** · rerank **22/25** (✗ 10,14,24) (fp32 **23/25**) |

### 4.6 Recommandation (banc-decision, 2026-12-21)

**Option A.** La règle du banc §6.5 a été écrite exactement pour ce cas (16-dist2 est le
distracteur « réponse fausse » de référence, banc-zh.md §8.3) : « faux = non pertinent, même
si ça répond ». Valider A revient à confirmer la règle du banc elle-même ; l'inversion (B)
changerait la règle de notation, pas un simple label — à n'envisager que si Thomas décide
consciemment de retrancher §6.5. **Réserve honnête :** les textes juridiques 13-17 sont
rédigés de mémoire et « à faire relire par un expert avant tout usage public »
(banc-zh.md §8.2). Si Thomas doute du droit lui-même (le plancher de 80 % est-il exact ?),
ne pas trancher au feeling : **C (retrait)** en attendant la relecture expert.

---

## 5. Fiche paire 24 — « chengyu : échec d'appel d'offres » (littéraire, difficile)

### 5.1 Requête
- ZH : 这次竞标失败，对我们来说是不是只有坏事？
- FR (traduction du banc) : « Cet échec d'appel d'offres n'est-il pour nous que du négatif ? »

### 5.2 Les 3 candidats (id + texte intégral + label porté par le banc)

| id | label | Texte ZH intégral | FR (traduction du banc) |
|---|---|---|---|
| 70 | **1** (pertinent attendu) | 「塞翁失马，焉知非福」讲的是边塞老人丢了马，邻居来安慰他，他却说这未必不是福气，后来走失的马果然带回了一匹骏马；祸与福在一定条件下可以互相转化。 | « "Le vieil homme de la frontière perd son cheval : qui sait si ce n'est pas un bonheur ?" — le cheval revient accompagné d'un coursier de race ; malheur et bonheur peuvent se convertir l'un dans l'autre. » |
| **71** | 0 (**CONTESTÉ par Thomas**) | 「破釜沉舟」出自项羽的故事，比喻下定决心、不留退路、拼死一搏。 | « "Briser les marmites, couler les bateaux" (Xiang Yu) : se couper toute retraite et lutter jusqu'au bout. » |
| 72 | 0 | 「祸不单行」指不幸的事往往接二连三地发生，提醒人们在遭遇挫折时更要小心防范。 | « "Le malheur ne vient jamais seul" : les malheurs s'enchaînent — redoubler de prudence après un revers. » |

### 5.3 L'enjeu factuel

La requête : « cet échec n'est-il QUE du négatif ? » Le doc 70 (塞翁失马) dit qu'un malheur
peut se révéler bénéfique → il répond « non, pas que du négatif ». Le doc 72 (祸不单行) dit
que les malheurs s'enchaînent → morale opposée (c'est le hard negative d'opposition
documenté, 祸 commun). Le doc 71 (破釜沉舟) décrit la détermination « tout miser » — il ne
parle pas de la nature bonne ou mauvaise de l'échec. **Thomas, lui, maintient depuis le
2026-12-19 que le doc 71 répond à la requête.**

### 5.4 Verdicts antérieurs de Thomas et conséquence mesurée
- 2026-12-19 : **contesté** — « le doc 71 répond » (verdict opposé au label attendu 70).
- Si on applique son verdict (71 = pertinent), les ordres mesurés deviennent :
  - dense 70,72,71 → pertinent en 3e position → **✗**
  - RRF 70,71,72 → pertinent en 2e → **✗**
  - rerank int8 72,70,71 → pertinent en 3e → **✗**
  - rerank fp32 70,72,71 → pertinent en 3e → **✗**
  → **les 3 modes échouent sur la paire 24 dans les deux précisions** (le rerank fp32, qui
  « corrige » 24 en int8, échoue lui aussi selon ce verdict).

### 5.5 Options (agrégats recalculés depuis le JSON 13:10 / fp32 20:09)

| Option | Contenu | Classements relus sur 24 | Nouveaux agrégats (26 groupes) |
|---|---|---|---|
| **A — Maintenir le label attendu** | 70 pertinent ; 71 et 72 non pertinents (Thomas se range au label après relecture) | dense ✔ · RRF ✔ · rerank int8 ✗ (fp32 ✔) | **inchangés** : dense 23/26 · RRF 26/26 · rerank 22/26 (fp32 23/26) — l'échec rerank int8 sur 24 reste le seul échec int8 (fp32 le corrige) |
| **B — Suivre le verdict de Thomas (71 pertinent)** | labels à corriger : 71→1 ; 70→0 si inversion, sinon **doublon → réécrire** (§6.4) | dense ✗ · RRF ✗ · rerank ✗ (les deux précisions) | dense **22/26** · RRF **25/26** · rerank **22/26** (int8 **et** fp32 — le fp32 perd son seul gain) ; sous-options **B1** conserver comme « paire difficile » assumée (label corrigé, 1 seul pertinent), **B2** retirer |
| **C — Retirer la paire** | 24 sort du banc | — | 25 groupes : dense **22/25** (✗ 10,14,16) · RRF **25/25** · rerank **22/25** (✗ 10,14,16) (fp32 **22/25**) |

### 5.6 Recommandation (banc-decision, 2026-12-21)

Relecture ciblée (~1 minute, les 3 textes FR côte à côte, question unique : « lequel répond
à "cet échec n'est-il QUE du négatif ?" »). **Si Thomas se range au label 70 → A** (le banc
reste tel quel, l'échec rerank int8 sur 24 est un fait int8 documenté, corrigé en fp32).
**Si Thomas maintient 71 → le label du banc est FAUX et doit être corrigé** : la paire ne
peut pas rester avec un label contesté (règle « signal, pas preuve » — c'est la seule issue
interdite). Dans ce cas, la plus simple et la plus honnête est **C (retrait)** ; la garder en
« paire difficile » (B1) est défendable et même utile (une paire que les 3 modes ratent est
un vrai test) mais exige d'abord de corriger le label et de vérifier que 70 ne devient pas
un second pertinent (sinon réécriture complète du groupe, pas un simple échange de labels).

---

## 6. Scénario par défaut si Thomas ne tranche pas

**Adopter `docs/passe-qualite-hybride-2026-12/data/banc-zh-23-groupes.json`** (déjà committé,
C6 du 2026-12-20 ; l'original `banc-zh.json` reste inchangé). Agrégats **vérifiés par recalcul**
depuis le JSON 13:10 (aucune re-mesure) :

| Mode | 23 groupes (int8) | 23 groupes (fp32) |
|---|---|---|
| dense | **22/23** (seul échec : 10, confirmé par Thomas) | 22/23 |
| hybride RRF k=60 | **23/23** | 23/23 |
| rerank MaxSim | **22/23** (seul échec : 10) | 22/23 (seul échec : 10) |

Réserve à porter avec ces chiffres : RRF à 23/23 = banc **saturé** → test de non-régression,
pas une preuve de supériorité ; et 23 + 5 FR = 28 groupes, toujours « signal, pas preuve ».

---

## 7. Plan de mise à jour post-décision (PHASE B — à exécuter APRÈS la décision de Thomas, pas maintenant)

> Ce dossier ne modifie rien. Une fois Thomas tranché, le lead exécutera la phase B :
> re-datage des agrégats (nouveau JSON daté **2026-12-21** consignant la décision et les
> agrégats résultants, **sans re-mesure** — ne jamais réécrire les JSON du 19/12, qui restent
> l'enregistrement daté des mesures), puis mise à jour des textes ci-dessous.

### 7.1 Nouveau JSON de décision (à créer, sans re-mesure)
`data/2026-12-21-decision-banc.json` : `{ "date": "2026-12-21", "decision": "<A/B/C par
paire + verdicts de Thomas>", "sourceMesures": ["2026-12-19T131050-banc-zh.json",
"2026-12-19T200900-fp32-banc-zh.json"], "groupesActifs": 26 ou 23, "agregats": { "dense":
…, "rrf": …, "rerankInt8": …, "rerankFp32": … } }` — valeurs selon le tableau §7.5.

### 7.2 Tableau récapitulatif des agrégats par scénario (recalculé, int8 ; fp32 entre parenthèses)

| Scénario | Groupes | dense | RRF | rerank int8 | rerank fp32 |
|---|---|---|---|---|---|
| Tout confirmé (A/A/A) | 26 | 23/26 | 26/26 | 22/26 | 23/26 |
| B14 seul (41 pertinent) | 26 | 24/26 | 25/26 | 23/26 | 24/26 |
| B16 seul (48 pertinent) | 26 | 24/26 | 25/26 | 23/26 | 24/26 |
| B14 + B16 | 26 | 25/26 | 24/26 | 24/26 | 25/26 |
| B24 (71 pertinent, paire conservée ou retirée — mêmes classements) | 26 | 22/26 | 25/26 | 22/26 | 22/26 |
| C14 seul | 25 | 23/25 | 25/25 | 22/25 | 23/25 |
| C16 seul | 25 | 23/25 | 25/25 | 22/25 | 23/25 |
| C24 seul | 25 | 22/25 | 25/25 | 22/25 | 22/25 |
| C14 + C16 | 24 | 23/24 | 24/24 | 22/24 | 23/24 |
| C14 + C24 | 24 | 22/24 | 24/24 | 22/24 | 22/24 |
| C16 + C24 | 24 | 22/24 | 24/24 | 22/24 | 22/24 |
| **C14 + C16 + C24 (défaut, banc-zh-23-groupes.json)** | **23** | **22/23** | **23/23** | **22/23** | **22/23** |

### 7.3 `README.md` (lignes 550-556 — texte actuel, puis remplacements)

**Actuel :** « **Measured 2026-12-19** (26 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md`): success@1 dense 23/26, RRF k=60 26/26, RRF+rerank 22/26 — **the ColBERT MaxSim rerank degrades ranking on this bench** (int8; 23/26 with a third-party fp32 3-head export) and is therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal, not proof (31-group bench, 3 pairs unjudged/contested). Reference recipe: RRF k=60 (dense+sparse) → top-K → optional MaxSim rerank. »

- **Cas défaut (23 groupes) :** « **Measured 2026-12-19, bench decision 2026-12-21** (23 ZH groups + 5 FR, frozen v0.2.3 — `docs/passe-qualite-hybride-2026-12/01-resultats.md` and `09-rejugement-paires-2026-12-21.md`): success@1 dense 22/23, RRF k=60 23/23, RRF+rerank 22/23 — **the ColBERT MaxSim rerank degrades ranking on this bench** (int8; 22/23 with a third-party fp32 3-head export) and is therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal, not proof (28-group bench); pairs 14/16/24 were withdrawn on 2026-12-21 (labels not confirmed by Thomas). Reference recipe: RRF k=60 (dense+sparse) → top-K → optional MaxSim rerank. »
- **Cas tout confirmé (A/A/A) :** « **Measured 2026-12-19, all 26 pairs judged by Thomas on 2026-12-21** (26 ZH groups + 5 FR, frozen v0.2.3 — …): success@1 dense 23/26, RRF k=60 26/26, RRF+rerank 22/26 — **the ColBERT MaxSim rerank degrades ranking on this bench** (int8; 23/26 with a third-party fp32 3-head export) and is therefore **EXPERIMENTAL**: enable it knowingly, it is not a guaranteed quality gain. Signal, not proof (31-group bench); the 3 RRF gains are perfect ties broken by id (zero margin). Reference recipe: … »
- **Cas B14 et/ou B16 (inversion) :** remplacer les chiffres par la ligne §7.5 correspondante et la mention « labels corrected by Thomas (2026-12-21) » ; la phrase « 3 RRF gains … ties » devient « N RRF gains … ties » et les gains/pertes RRF sur les paires inversées doivent être dits (RRF perd les paires inversées : 25/26 ou 24/26).
- **Cas B24 (71 pertinent) :** chiffres 22/26 · 25/26 · 22/26 (int8) / 22/26 (fp32), mention « pair 24 kept as a hard pair: all three modes fail on it (label corrected by Thomas, 2026-12-21) » ou, si retirée, la variante 25-groupes du tableau §7.5.

### 7.4 `docs/recette-hybride.md` §7 (lignes 90-92 — texte actuel, puis remplacements)

**Actuel :** « - La qualité de l'hybride est mesurée (2026-12-19, banc-zh 26 groupes ZH + 5 FR, binaire v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md`) : dense 23/26, RRF k=60 26/26, RRF+rerank 22/26. C'est un SIGNAL (31 groupes), pas une preuve. »

- **Cas défaut (23 groupes) :** « - La qualité de l'hybride est mesurée (2026-12-19, banc-zh 23 groupes ZH + 5 FR, binaire v0.2.3 gelé — `docs/passe-qualite-hybride-2026-12/01-resultats.md` ; décision de banc du 2026-12-21 dans `09-rejugement-paires-2026-12-21.md`) : dense 22/23, RRF k=60 23/23, RRF+rerank 22/23. C'est un SIGNAL (28 groupes), pas une preuve ; les paires 14/16/24 ont été retirées le 2026-12-21 (labels non confirmés par Thomas). »
- **Cas tout confirmé (A/A/A) :** « … : dense 23/26, RRF k=60 26/26, RRF+rerank 22/26. C'est un SIGNAL (31 groupes), pas une preuve ; les 26 paires ont été jugées par Thomas le 2026-12-21 ; les 3 gains RRF sont des égalités parfaites départagées par id. »
- **Cas B14/B16/B24 :** mêmes chiffres que §7.5 avec mention « labels corrigés par Thomas (2026-12-21) » ; pour B24 ajouter « paire 24 conservée comme paire difficile : les 3 modes y échouent (les deux précisions) ».

### 7.5 `docs/preparation-communication-2026-12-21/01-synthese-communication.md`

- **EN §2 « Hybrid quality » (l. 52-53) — actuel :** « - **Hybrid quality, 2026-12-19** (31 judged groups: 26 ZH + 5 FR): dense 23/26, RRF k=60 **26/26**. / This is a **signal, not a proof** (small bench): the 3 RRF gains are perfect ties broken by id (zero margin), and 3 pairs remain unsettled (14 and 16 unjudged, 24 contested). »
  - Cas défaut : « - **Hybrid quality, 2026-12-19, bench decision 2026-12-21** (28 judged groups: 23 ZH + 5 FR): dense 22/23, RRF k=60 **23/23**. / This is a **signal, not a proof** (small bench); pairs 14/16/24 were withdrawn on 2026-12-21 (labels not confirmed by Thomas). »
  - Cas A/A/A : « - **Hybrid quality, 2026-12-19, all pairs judged 2026-12-21** (31 judged groups: 26 ZH + 5 FR): dense 23/26, RRF k=60 **26/26**. / This is a **signal, not a proof** (small bench): the 3 RRF gains are perfect ties broken by id (zero margin). »
  - Cas B (selon §7.5) : chiffres mis à jour + « labels corrected by Thomas (2026-12-21) » ; pour B24 : « pair 24 is a hard pair: all three modes fail on it ».
- **EN réserve 2 (l. 72) — actuel :** « 2. **31 groups = a small bench** → "signal, not proof"; 3 pairs unsettled (14/16 unjudged, 24 contested); the 3 RRF gains are ties broken by id (zero margin). »
  - Cas défaut : « 2. **28 groups = a small bench** → "signal, not proof"; pairs 14/16/24 withdrawn on 2026-12-21 (labels not confirmed by Thomas). »
  - Cas A/A/A : « 2. **31 groups = a small bench** → "signal, not proof"; the 3 RRF gains are ties broken by id (zero margin). »
- **ZH §2 (l. 131-132) et 保留意见 2 (l. 151)** : traductions fidèles des deux cas ci-dessus (défaut : 28 组，稠密 22/23，RRF k=60 **23/23**，第 14/16/24 组于 2026-12-21 撤回（标签未经 Thomas 确认）；A/A/A : 31 组，稠密 23/26，RRF **26/26**，3 个增益为平局按 id 裁定).
- **Traçabilité l. 183 (rang 4) :** remplacer « EN §1 « Structural delta » + §2 « Hybrid quality », ZH §1 「结构性差距」 + §2 「混合检索质量」 » par la même mention + « (chiffres banc mis à jour 2026-12-21 selon décision Thomas, voir 09-rejugement-paires-2026-12-21) ».
- **DO NOT SAY n°3 (l. 84) / 禁止说法 n°3 (l. 163)** : inchangés dans tous les cas (la réserve « signal, pas preuve » et le départage par id restent vrais ; dans le cas défaut, ajouter « retirées faute de jugement » à la réserve 2 suffit).

---

## 8. Ce que ce dossier ne fait pas (périmètre tenu)

- **Aucune décision** : les options et recommandations ci-dessus sont des propositions — Thomas tranche, le lead présente.
- **Aucune re-mesure** : tous les chiffres sont recalculés depuis les JSON bruts du 2026-12-19 (`2026-12-19T131050-banc-zh.json`, `2026-12-19T200900-fp32-banc-zh.json`), aucun serveur lancé, `.bench-lock` non touché.
- **Aucun autre fichier modifié**, aucun commit, aucun push. Seule écriture : ce fichier `09-rejugement-paires-2026-12-21.md`.
- La phase B (§7) reste **à exécuter après la décision de Thomas**, par le lead.

---

## 9. Décisions datées de Thomas (2026-12-21 ~18:45 Europe/Paris) — consignées telles quelles, phase B exécutée

> Décisions recueillies par le lead le 2026-12-21 ~18:45. **La décision par paire PRIME sur le
> fichier `data/banc-zh-23-groupes.json`** (qui retirait 14/16/24 d'un bloc) : le banc soldé
> par défaut est **26 − {14, 24} = 24 groupes** (16 conservée, label 46 confirmé).

| Paire | Décision de Thomas (verbatim) | Conséquence consignée |
|---|---|---|
| **24** | « Je maintiens 71 → retirer la paire 24 » | Paire **RETIRÉE** du banc. |
| **16** | « Je valide : le doc 46 répond à la requête » | Paire **CONSERVÉE**, label 46 **confirmé** — aucun changement de label ni de chiffres la concernant (dense 48,46,47 ✗ · RRF 46,48,47 ✔ égalité par id · rerank 48,46,47 ✗ restent lus tels quels). |
| **14** | (non tranchée — Thomas n'a pas répondu sur la paire elle-même) | **RETRAIT PAR DÉFAUT**, révocable jusqu'à la remise finale. Deux variantes préparées : **24 groupes par défaut** (26 − {14, 24}) et **25 groupes** si Thomas réintègre la paire 14 avec « le doc 40 répond ». |

**Banc soldé par défaut : 24 groupes = 26 − {14, 24}.** Agrégats RE-DATÉS 2026-12-21,
recalculés par arithmétique seule depuis les JSON bruts du 19/12 (aucune re-mesure) :

| Mode | 24 groupes (DÉFAUT) — int8 | 24 groupes — fp32 | 25 groupes (si 14 réintégrée) — int8 | 25 groupes — fp32 |
|---|---|---|---|---|
| dense | **22/24** (échecs 10, 16) | 22/24 | **22/25** (échecs 10, 14, 16) | 22/25 |
| RRF k=60 | **24/24** | 24/24 | **25/25** | 25/25 |
| rerank MaxSim | **22/24** (échecs 10, 16) | 22/24 | **22/25** (échecs 10, 14, 16) | 22/25 |
| bloc FR (5 gr) | 5/5 | 5/5 | 5/5 | 5/5 |

Réserve tenue : « signal, pas preuve » (24 + 5 = 29 groupes en défaut ; 25 + 5 = 30 en
variante) ; le RRF y est saturé → test de non-régression, pas une preuve de supériorité.

**Fichiers produits par la phase B (2026-12-21, ~18:45-19:00) :**
- `data/2026-12-21-banc-solde.json` — décisions verbatim + groupes soldés (ids, labels
  finals, ordres/succès mesurés par mode, int8 et fp32) + agrégats des DEUX variantes +
  bloc FR 5/5 inchangé + méta (sources du 19/12, date, « signal, pas preuve »).
- `10-mise-a-jour-post-decision-2026-12-21.md` — textes de remplacement EXACTS (non
  appliqués ici, le lead les appliquera après la contre-revue V4 Pro en cours) pour
  README.md, recette-hybride.md §7 et la synthèse de communication (EN/ZH), pour les deux
  variantes, la variante 24 groupes étant indiquée comme celle qui s'applique par défaut.

## 10. Décision finale — paire 14 (2026-12-21 ~19:00 Europe/Paris)

> Recueillie par le lead lors de la remise finale : **« Je valide : le doc 40 répond à la
> requête »** → la paire 14 est **RÉINTÉGRÉE** (label 40 confirmé). Le banc soldé FINAL est
> **26 − {24} = 25 groupes ZH + 5 FR = 30 groupes jugés** :

| Mode | int8 | fp32 |
|---|---|---|
| dense | **22/25** (échecs 10, 14, 16) | 22/25 |
| RRF k=60 | **25/25** | 25/25 |
| rerank MaxSim | **22/25** (échecs 10, 14, 16) | 22/25 |
| bloc FR (5 gr) | 5/5 | 5/5 |

Les mises à jour des docs (README EN/ZH, recette-hybride §7, synthèse de communication) ont
été appliquées par le lead dans la variante 25 groupes ; `data/2026-12-21-banc-solde.json`
a été actualisé en conséquence (`decisions.paire14`, `regle`, `retires` = {24},
`agregats.varianteFinale_25groupes`). Réserve tenue : « signal, pas preuve » (30 groupes) ;
le RRF y est saturé → test de non-régression, pas une preuve de supériorité.
