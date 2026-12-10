# Fine-tune v0.3 — paires de jugement, protocole et verdict (agent `finetune-v03`)

> **Date :** 2026-12-08, ~23:55+01:00 (Paris). **Agent statique** : aucune écriture hors
> `docs/passe-perfection-2026-12-08/`, aucun serveur lancé, aucune mesure effectuée, aucun
> `.bench-lock`. Toute affirmation sur l'état des bancs est sourcée **fichier + ligne** ; tout
> fait externe est **daté + sourcé** (URL). Décision durable 2026-11-30 rappelée en permanence :
> **jamais d'entraînement maison** — ce document prépare un éventuel fine-tune *externe/ponctuel*,
> il ne le déclenche pas.

---

## M1 — État mesuré de départ (preuves, pas de mémoire)

Toutes les valeurs ci-dessous proviennent des dumps JSON de la campagne agent-14 (2026-12-07),
modèle `gpahal/bge-m3-onnx-int8/model_quantized.onnx` — le modèle épinglé du produit.

| Faiblesse | Paire | Score cos int8 | Verdict | Preuve (fichier : ligne) |
|---|---|---|---|---|
| Registre technique↔vulgaire : sel/dissociation | v1 id 8 | **0,4405** | FAIBLE (< 0,60) | `docs/audit-nuit-2026-12-07/data/agent-14-eval-int8-similarite-v1.json:57-60` |
| Registre technique↔vulgaire : O(n²) | v1 id 9 | **0,5181** | FAIBLE (< 0,60) | même fichier `:63-66` |
| Point fort (garde-fou) : prêt/emprunt | v1 id 11 | 0,9010 | OK | même fichier `:75-78` |
| Séparation v1 (équivalentes vs liées) | — | écart **0,0076** | quasi nul | même fichier `:5-12` (avgEq 0,5881 / avgLinked 0,5805) |
| Hard negative : hexose (label 0,5, fausse équivalence) | v2 id 12 | **0,6111** | OK par seuil, mais… | `agent-14-eval-int8-similarite-v2.json:81-84` |
| Hard negative : clé primaire (label 0,5) | v2 id 15 | 0,6227 | idem | même fichier `:99-102` |
| Terme↔terme fort : isotopes | v2 id 8 | 0,7396 | OK | même fichier `:57-60` |
| Séparation v2 | — | écart **0,0085** | quasi nul | même fichier `:5-12` (avgEq 0,6254 / avgLinked 0,6169) |

**Pourquoi « hexose 0,61 » est un vrai piège, pas un simple score** : hexose est une paire
label 0,5 (une équivalence FAUSSE — C6H12O6 n'implique pas hexose, contre-exemple l'inositol,
`scripts/eval/benchmark-similarite-v2.json:13`). Or 0,6111 dépasse le score de **11 des 20 paires
label 1 (vraies équivalences)** du même banc v2 (ids 2, 4, 9, 10, 13, 14, 16, 17, 18, 19, 20 —
scores 0,4827 à 0,6102 lus dans le dump). La « clé primaire » (0,6227) en dépasse 12. Le modèle
**classe une fausse équivalence au-dessus de plus de la moitié des vraies** : c'est le cœur du
problème « hard negatives », et c'est cela que le fine-tune devrait inverser, pas seulement
remonter un score.

**Contexte de mesure à ne jamais oublier** (agent-14 §6.4) : la comparaison int8/fp32 a mesuré
mean|Δcos| 0,008–0,015 et **5 bascules de verdict / 111 paires (4,5 %)**, toutes à ±0,02 du seuil
0,60 — mais ce résultat est **confondu** : la sortie fp32 utilisée était `token_embeddings` au lieu
de `sentence_embedding` (`docs/audit-nuit-2026-12-07/agent-14.md:158-168`). Toute mesure « qualité »
doit d'abord vérifier le tenseur de sortie. Référence de chaîne déjà validée : Jing REST int8 ↔
onnxruntime int8 = cos **1,000000** sur 60 textes FR/EN/ZH
(`docs/passe-jour-2026-12-08/agent-24-comparatif.md:71`).

## M1 — Nouvelles paires préparées (bancs v10, v11, v12)

Format **strictement identique** aux bancs existants : tableau JSON de `{id, label, note, a, b}`,
label 1 = équivalentes, 0,5 = liées mais différentes (lecture du format :
`scripts/eval/benchmark-similarite-v1.json:1-17` et `scripts/eval/eval.mjs:4-5`). Seuils de verdict
existants conservés : label 1 OK si cos ≥ 0,60 ; label 0,5 OK si cos ≤ 0,85
(`scripts/eval/eval.mjs:71`). **Chaque jugement attendu est marqué « À CONFIRMER PAR THOMAS »**
dans le champ `note` (règle D-D du plan de session : le jugement appartient à Thomas).

Trois fichiers sous `docs/passe-perfection-2026-12-08/data/` (numérotation v10-v12 qui prolonge
v1-v9) — **42 paires au total**, ≥ 10 par registre demandé :

- **v10 — `benchmark-registres-v10.json` (16 paires)** : registre technique↔vulgaire. 10 paires
  label 1 (même sens, deux registres — le registre exact des échecs mesurés sel/dissociation et
  O(n²)) + 6 paires label 0,5 (même MOT, sens différents entre registres : virus, cache, fil,
  mémoire, adresse, racine — le modèle ne doit pas les fusionner).
- **v11 — `benchmark-hardneg-v11.json` (12 paires)** : définitions formelles avec hard negatives,
  toutes label 0,5 — sur le modèle exact de hexose : une condition formelle *presque* suffisante,
  réfutée par un contre-exemple précis nommé dans la note (25 pour le crible de racine, bloc de
  Jordan pour diagonalisable, aⁿbⁿ pour décidable≠régulier…).
- **v12 — `benchmark-registres-zh-fr-v12.json` (14 paires)** : registres variés. 6 FR (familier↔
  soutenu + 2 pièges de polysémie « mort » / « bouffer ») + 8 ZH (familier↔formel, dont les pièges
  画大饼 promesses creuses vs galette aux oignons, et 采光 lumière naturelle vs 照明 éclairage
  artificiel). Chaque paire ZH porte sa traduction française complète dans la note.

### Liste numérotée complète (questionnaire de jugement pour Thomas)

**Banc v10 — registre technique↔vulgaire** (`data/benchmark-registres-v10.json`)
1. (label 1) « Le vinaigre blanc détartre la cafetière en dissolvant le calcaire accumulé. » ⇔ « L'acide acétique réagit avec le carbonate de calcium pour former des composés solubles dans l'eau. »
2. (label 1) « Le navigateur garde en mémoire une copie des pages déjà visitées pour les afficher plus vite. » ⇔ « Le client HTTP conserve une représentation locale de la ressource afin d'éviter un nouvel aller-retour réseau. »
3. (label 1) « Le téléphone refuse d'installer l'application car il n'y a plus de place. » ⇔ « L'espace de stockage persistant disponible est insuffisant pour l'installation du logiciel. »
4. (label 1) « J'empile les assiettes propres les unes sur les autres et je reprends toujours celle du dessus. » ⇔ « L'élément le plus récemment ajouté à la collection est le premier à en être retiré, selon la politique LIFO. »
5. (label 1) « Pour ranger ses fiches, il compare chaque fiche à toutes les autres, une par une. » ⇔ « Le tri procède par comparaisons exhaustives deux à deux, d'où une complexité temporelle quadratique en O(n²). »
6. (label 1) « La pile de la télécommande se vide même quand on ne s'en sert pas pendant des mois. » ⇔ « L'accumulateur subit une autodécharge progressive en l'absence de toute consommation externe. »
7. (label 1) « Le son du haut-parleur grésille quand on pousse le volume à fond. » ⇔ « Le signal audio est écrêté lorsque son amplitude dépasse la dynamique admissible de l'amplificateur. »
8. (label 1) « J'ai compressé le dossier de photos pour qu'il passe dans la pièce jointe du mail. » ⇔ « L'archive réduit la taille du fichier grâce à un codage sans perte des données. »
9. (label 1) « J'ai copié mes documents importants sur un disque externe, au cas où l'ordinateur lâcherait. » ⇔ « Une copie de secours des données a été réalisée sur un support distinct afin de prévenir toute perte. »
10. (label 1) « Plus la côte est raide, plus je dois forcer pour monter à vélo. » ⇔ « Le travail de la force motrice nécessaire pour gravir la pente augmente avec l'angle d'inclinaison. »
11. (label 0,5) « Toute la classe a attrapé le virus de la grippe juste avant les vacances. » ≠ « Un virus informatique a chiffré tous les fichiers du serveur pendant la nuit. » *(même mot, deux domaines)*
12. (label 0,5) « Il a caché la clé de secours derrière le compteur électrique. » ≠ « Le processeur stocke les données récemment utilisées dans sa mémoire cache de niveau deux. »
13. (label 0,5) « Le fil de la couture a cassé net au milieu de l'ourlet. » ≠ « Le fil d'exécution principal est bloqué dans l'attente d'un verrou. »
14. (label 0,5) « Depuis son accident, mon grand-père a des trous de mémoire. » ≠ « Le programme a épuisé toute la mémoire allouée à la machine virtuelle. »
15. (label 0,5) « J'ai noté l'adresse du restaurant sur un bout de papier. » ≠ « Le pointeur contient l'adresse mémoire de la première case du tableau. »
16. (label 0,5) « Les racines du vieux chêne soulèvent le trottoir. » ≠ « Le nombre positif dont le carré vaut deux est appelé racine carrée de deux. »

**Banc v11 — définitions formelles + hard negatives** (`data/benchmark-hardneg-v11.json`) — toutes label 0,5, le contre-exemple réfutant est dans la note :
17. « Ce composé de formule brute C5H10O5 comporte un groupement aldéhyde. » ≠ « Ce composé est un hexose. » *(5 carbones = pentose)*
18. « Ce quadrilatère possède quatre angles droits. » ≠ « Ce quadrilatère est un carré. » *(rectangle non carré)*
19. « Cette suite réelle est bornée. » ≠ « Cette suite réelle converge. » *((−1)ⁿ)*
20. « Cet entier supérieur à 1 n'est divisible par aucun nombre premier strictement inférieur à sa racine carrée. » ≠ « Cet entier est un nombre premier. » *(25 : ni 2 ni 3 < √25 ne le divisent)*
21. « Toute fonction dérivable en un point y est continue en ce point. » ≠ « Toute fonction continue en un point y est dérivable en ce point. » *(|x| en 0)*
22. « Ce graphe non orienté est connexe. » ≠ « Ce graphe non orienté est un arbre. » *(il manque l'acyclicité)*
23. « Le déterminant de cette matrice carrée est différent de zéro. » ≠ « Cette matrice carrée est diagonalisable. » *(bloc de Jordan)*
24. « Ce liquide est composé uniquement de carbone et d'hydrogène. » ≠ « Ce liquide est un alcane. » *(benzène)*
25. « Ce triangle possède deux côtés de même longueur. » ≠ « Ce triangle est équilatéral. »
26. « Cette application est injective. » ≠ « Cette application est bijective. » *(n ↦ n+1 sur ℕ)*
27. « Ce langage est décidable par une machine de Turing. » ≠ « Ce langage est régulier. » *(aⁿbⁿ)*
28. « Ce processeur possède plusieurs cœurs physiques. » ≠ « Ce processeur exécute plusieurs instructions en parallèle au sein d'un même cœur pendant un même cycle. » *(multicœur ≠ superscalaire)*

**Banc v12 — registres ZH/FR** (`data/benchmark-registres-zh-fr-v12.json`) — FR :
29. (label 1) « Ce bouquin, je l'ai dévoré en deux soirées. » ⇔ « J'ai lu cet ouvrage avec avidité et l'ai terminé en l'espace de deux soirées. »
30. (label 1) « La réunion, on la cale à neuf heures, ça marche pour toi ? » ⇔ « Pourrions-nous convenir de tenir la réunion à neuf heures ? »
31. (label 1) « Franchement, ce film est nul. » ⇔ « Sur le plan critique, ce film présente une qualité très faible. »
32. (label 0,5) « On était morts de rire en regardant cette comédie. » ≠ « Ce vieux téléphone est mort, il ne s'allume plus du tout. »
33. (label 1) « J'en ai ras le bol de ces bugs qui reviennent sans arrêt. » ⇔ « Je suis exaspéré par la récurrence de ces dysfonctionnements logiciels. »
34. (label 0,5) « On s'est fait une bouffe entre potes samedi soir. » ≠ « Ce programme bouffe toute la mémoire disponible en quelques minutes. »

ZH (traductions françaises données dans les notes du JSON) :
35. (label 1) « 这题也太简单了，闭着眼睛都能做出来。 » ⇔ « 这道题的难度极低，几乎不需要任何思考就能完成解答。 » *(familier↔soutenu : « si simple qu'on le ferait les yeux fermés »)*
36. (label 1) « 这事儿包在我身上，你放心好了！ » ⇔ « 我向你郑重承诺，此事我一定会妥善办理，请你放心。 » *(« laisse-moi m'en occuper » ↔ promesse solennelle)*
37. (label 1) « 累死我了，今天跑了三个客户。 » ⇔ « 我今天连续拜访了三家客户，感到十分疲惫。 » *(« je suis crevé, j'ai couru trois clients » ↔ « j'ai visité trois clients, je suis très fatigué »)*
38. (label 1) « 这代码写得也太烂了，到处都是重复。 » ⇔ « 该段代码的质量较差，其中存在大量重复的逻辑。 » *(code mal écrit avec duplication partout ↔ même jugement en langage technique)*
39. (label 1) « 下班后咱们一起去撸串吧？ » ⇔ « 下班之后，我们一同去吃烧烤如何？ » *(撸串 = familier de 吃烧烤, brochettes grillées)*
40. (label 0,5) « 老板今天又在会上画大饼了。 » ≠ « 老板今天中午请大家吃了一张葱油饼。 » *(画大饼 = promesses creuses, figuré ; 葱油饼 = galette aux oignons, littéral)*
41. (label 1) « 这手机卡得要死，根本没法用。 » ⇔ « 该手机响应极其迟缓，几乎无法正常使用。 » *(« ce téléphone rame à mort » ↔ « réponse extrêmement lente »)*
42. (label 0,5) « 这房子采光好得不得了，白天都不用开灯。 » ≠ « 这套房子安装了最新的智能照明系统，灯光可以自动调节。 » *(采光 lumière naturelle ≠ 照明 éclairage artificiel)*

---

## M2 — Protocole fine-tune v0.3 (le livrable stratégique)

### 2.1 Objectif chiffré (à partir des mesures du 2026-12-07)

1. **v1 id 8** (sel/dissociation) : 0,4405 → **≥ 0,65** après (marge de 0,05 au-dessus du seuil
   0,60 — les bascules mesurées int8/fp32 se concentrent à ±0,02 du seuil, il faut une marge réelle).
2. **v1 id 9** (O(n²)) : 0,5181 → **≥ 0,65** après.
3. **v2 id 12** (hexose, label 0,5) et **v2 id 15** (clé primaire) : ≤ 0,55 après ET strictement
   **sous la médiane des paires label 1 du banc v2** (aujourd'hui : hexose 0,6111 > médiane label-1
   = 0,6023, calculée sur les 20 scores label 1 du dump ; l'inversion de classement doit disparaître).
4. **Aucune régression** sur les points forts : prêt/emprunt ≥ 0,85, isotopes ≥ 0,70, et aucune
   paire quelconque avec |Δcos| > 0,10.

### 2.2 Banc de référence documenté

- **Composition (280 paires)** : v1 (15) + v2 (22) + v3 (24) + v4 (27) + v5 (34) + v6 pièges (24)
  + v7 ZH (50) + v8 terrain (8) + v9 MCP/ZH (34) + **v10 (16) + v11 (12) + v12 (14)**. Comptes
  vérifiés sur les fichiers (ex. `benchmark-v9.json` = 34 paires, lignes 2-35).
- **Rôle des paires jugées = ÉVALUATION UNIQUEMENT, jamais entraînement** : 280 paires, même
  jugées, sont ~100× trop peu pour entraîner (un fine-tune sérieux part de dizaines de milliers de
  triplets publics). Utiliser le banc comme données d'entraînement serait une contamination — règle
  absolue du protocole.
- **Méthode d'agrégation des verdicts** (celle des harnais existants, non réinventée) :
  - verdict par paire : label 1 → OK si cos ≥ 0,60 sinon FAIBLE ; label 0,5 → OK si cos ≤ 0,85
    sinon TROP PROCHE (`scripts/eval/eval.mjs:71`) ;
  - par banc : `avgEq` (moyenne label 1), `avgLinked` (moyenne label 0,5), **écart de séparation**
    = avgEq − avgLinked (`eval.mjs:75-81`) — mesuré 0,0076 (v1) et 0,0085 (v2) ;
  - global : écart de séparation **consolidé** = différence des moyennes globales label 1 / label
    0,5 sur l'union des bancs à deux groupes (v1, v2, v9, v10, v12) ;
  - **bascules de verdict** : une paire bascule si son verdict change entre l'AVANT et l'APRÈS ;
    comptées par le comparateur hors-ligne, **hors paires ciblées** pour mesurer la non-régression.
  - Les bancs mono-groupe (v6, v7, v11…) n'ont pas d'écart calculable : on ne publie pas d'écart
    pour eux (jamais de blanc silencieux).

### 2.3 Mesure AVANT (baseline reproductible)

Prérequis : serveur Jing-Embed **du build épinglé** (int8, `gpahal/bge-m3-onnx-int8`), campagne
auto-contenue en UN appel pwsh sous `.bench-lock` (sandwich de processus, on tue SON PID — règle du
plan de session, D-B). Commandes exactes :

```powershell
# dans UN SEUL appel pwsh, sous .bench-lock :
java --% -Djingembed.model.dir=<workspace>\.models -jar target\quarkus-app\quarkus-run.jar   # serveur int8
# pour chaque banc (12 fichiers) :
node docs/audit-nuit-2026-12-07/agent-14-eval-dump.mjs scripts/eval/benchmark-similarite-v1.json --url http://127.0.0.1:8848 > data/avant-v1.json
# …v2, v3, v4, v5, v6, v7, v8, v9, puis mes trois bancs :
node docs/audit-nuit-2026-12-07/agent-14-eval-dump.mjs docs/passe-perfection-2026-12-08/data/benchmark-registres-v10.json --url http://127.0.0.1:8848 > data/avant-v10.json
# (idem v11, v12) — puis kill du PID du serveur, libération du verrou, dans le même appel.
```

Sortie lisible pour Thomas (sans serveur supplémentaire) : `node scripts/eval/eval.mjs <banc.json>`
— même logique, mêmes seuils (`scripts/eval/eval.mjs:1-9`).

**Note d'honnêteté** : les dumps AVANT existants datent du 2026-12-07 et ne couvrent que
v1/v2/v6/v7. Le protocole exige de **re-prendre la baseline complète (280 paires) avec le build
exact qui sera comparé à l'APRÈS**, en consignant version git + SHA du modèle + horodatage.

### 2.4 L'entraînement lui-même (options techniques, recherche datée 2026-12-08)

**Option A — sentence-transformers + LoRA (recommandée, la plus légère).**
- `sentence-transformers` supporte nativement PEFT/LoRA : « you are only finetuning a fraction of
  (extra) model parameters with only a minor hit in performance compared to full model finetuning »
  — [sbert.net/examples/sentence_transformer/training/peft/README.html](https://www.sbert.net/examples/sentence_transformer/training/peft/README.html),
  consulté 2026-12-08. Charge mémoire fortement réduite → 1× RTX 4090 (24 Go) suffit pour bge-m3
  (~568 M paramètres) avec gradient checkpointing.
- Perte par défaut : `MultipleNegativesRankingLoss` sur triplets (ancre, positif, négatif) ; la doc
  officielle recommande le multi-dataset multi-perte — la recette citée (MNR + CoSENT + hard
  negatives sans in-batch negatives, état de l'art chinois, Huang et al.) correspond exactement à
  notre problème de registres —
  [github.com/UKPLab/sentence-transformers/blob/master/docs/sentence_transformer/training_overview.md](https://github.com/UKPLab/sentence-transformers/blob/master/docs/sentence_transformer/training_overview.md),
  consulté 2026-12-08.
- Sortie : adapter LoRA → fusion → export ONNX **int8 avec la même recette que l'export épinglé**,
  pour que le produit continue de servir une chaîne vérifiée (cf. cos 1,000000 agent-24 §6).

**Option B — FlagEmbedding (recette officielle BAAI, plus lourde).**
- Format de données officiel : jsonl `{query, pos[], neg[], pos_scores, neg_scores}` ; mining de
  hard negatives intégré (`hn_mine.py`) ; scores professeur via `bge-reranker-v2-m3`.
- Recette bge-m3 officielle : lr 1e-5, fp16, batch 2/GPU, gradient checkpointing, température 0,02,
  pooling `cls`, `kd_loss_type m3_kd_loss`, `unified_finetuning`, `use_self_distill` —
  [github.com/FlagOpen/FlagEmbedding/tree/master/examples/finetune/embedder](https://github.com/FlagOpen/FlagEmbedding/tree/master/examples/finetune/embedder),
  consulté 2026-12-08. Exemple conçu pour 2 GPU + distillation : **sur-ingénierie pour notre cible**.
- Rappel : la sortie dense du bge-m3 officiel est le tenseur `dense_vecs` ; l'export Optimum local
  (`sentence_embedding`, mean-pooling) n'est PAS l'espace FlagEmbedding (cos 0,9805 vs int8, mesuré —
  `docs/passe-jour-2026-12-08/agent-24-comparatif.md:77`). Tout export APRÈS doit être validé sur la
  chaîne complète (tokenisation + pooling CLS + inférence), pas seulement sur le checkpoint.

**Données publiques utilisables (entraînement, pas évaluation) :**
- `shibing624/nli_zh` (Hugging Face) : 5 tâches chinoises de similarité de phrases — ATEC, BQ,
  LCQMC, PAWSX, STS-B —
  [huggingface.co/datasets/shibing624/nli_zh](https://huggingface.co/datasets/shibing624/nli_zh),
  consulté 2026-12-08. C'est la matière première la plus directe pour des paires de registres ZH.
- **COCO-CN** : enrichit MS-COCO de légendes/tags chinois écrits manuellement — utile pour
  l'alignement multilingue FR/EN/ZH — [arXiv:1805.08661](https://arxiv.org/abs/1805.08661) (2018),
  code [github.com/li-xirong/coco-cn](https://github.com/li-xirong/coco-cn).
- **T2Ranking** : benchmark chinois de passage ranking à grande échelle (SIGIR 2023,
  [doi:10.1145/3539618.3591874](https://dl.acm.org/doi/abs/10.1145/3539618.3591874)), données
  [github.com/THUIR/T2Ranking](https://github.com/THUIR/T2Ranking).
- **C-MTEB** : **benchmark d'ÉVALUATION** chinois (pas des données d'entraînement) — utile pour la
  mesure APRÈS à grande échelle, `pip install C_MTEB`,
  [github.com/FlagOpen/FlagEmbedding/tree/master/C_MTEB](https://github.com/FlagOpen/FlagEmbedding/tree/master/C_MTEB).
- Le registre technique↔vulgaire FR : **aucun dataset public tout prêt identifié** — il faudrait
  générer/augmenter des paires (ex. réécritures de paires type v1 par paraphrase formelle), ce qui
  coûte du temps humain et de la validation.

**Coûts GPU (à l'heure, vérifiés 2026-12-08) :**
- RunPod RTX 4090 (24 Go) : Community Cloud **0,34 $/h**, Secure Cloud 0,89 $/h —
  [runpod.io/gpu-models/rtx-4090](https://www.runpod.io/gpu-models/rtx-4090), page officielle
  consultée 2026-12-08.
- Vast.ai RTX 4090 : ≈ 0,30 $/h (dernière alerte de prix de la plateforme,
  [headsup.bot](https://headsup.bot/alert/90eeb9bd-c5a9-4d7d-848a-0c48c547b6ca)) — prix spot volatils.
- AutoDL (Chine, pertinent pour l'axe Chine) : 4090 ≈ **2,18 ¥/h** (constat juin 2025,
  [article WeChat](http://mp.weixin.qq.com/s?__biz=MzU1MDA2NzA2NA==&mid=2247485485&idx=3&sn=6797ba00334b607273d08cb39eee8f63)),
  communautaire : 2-3 ¥/h. À re-vérifier le jour J.
- **Estimation franche d'un run** (Option A, 100k-300k triplets, 1 époque, 1×4090, batch 2-8) :
  8 à 20 h de GPU → **≈ 3 à 7 $** en Community Cloud (≈ 30-70 $ en Secure) ; + 1-2 jours de temps
  humain pour préparer/nettoyer les données et valider l'export. Le GPU n'est PAS le coût — **le
  temps humain d'un solo à 30-60 min/jour l'est.**

**Risques, sans optimisme :**
1. **Catastrophic forgetting** : entraîner sur des triplets de registres peut dégrader l'axe
   métier ZH (v7/v9) et les points forts (prêt/emprunt 0,90). Mitigation : mix multi-tâche
   (garder des données ZH/EN dans l'entraînement), lr basse (1e-5), peu d'époques, et la porte de
   non-régression du §2.6 — mais aucune garantie théorique.
2. **Confusion de mesure persistante** : tant que la sortie fp32 de référence n'est pas vérifiée
   (`token_embeddings` vs `sentence_embedding`, agent-14.md:168), on risque de « corriger » un
   artefact. Le fine-tune n'a de sens que mesuré contre une chaîne validée.
3. **Quantification** : l'export int8 ajoute un bruit de cos (mean|Δcos| 0,008-0,015 mesuré,
   agent-14.md:163-166) ; les paires proches de 0,60 peuvent rebasculer après export — d'où
   l'exigence de marge ≥ 0,65 (§2.1).
4. **Données** : rien de public tout prêt pour le registre vulgaire↔technique FR ; la génération
   maison de données d'entraînement réintroduit le risque d'hallucination du générateur (à valider
   par Thomas, coût humain).
5. **Changement de produit silencieux** : le modèle épinglé (SHA, release notes, cos 1,000000 vs
   l'export) serait remplacé → nouvelle release, nouveaux SHA, migration des index existants
   (un index construit avec l'ancien espace devient INCOMPATIBLE — même principe que le cos 0,983
   Jing↔Crisp, agent-24 §6). Coût de migration réel pour tout utilisateur.
6. **Licence** : bge-m3 est sous **MIT** (carte du modèle sur Hugging Face, miroir vérifié
   [aperta.ulakbim.gov.tr/records/304048](https://aperta.ulakbim.gov.tr/records/304048)) → un
   fine-tune est légalement possible ; mais repartir des poids officiels BAAI/bge-m3 (notre export
   actuel vient de la communauté `gpahal/bge-m3-onnx-int8`, recette à auditer avant tout dérivé).

### 2.5 Mesure APRÈS

Même machine, mêmes commandes, même banc (280 paires), modèle fine-tuné exporté int8 avec la même
recette que l'épinglé :

```powershell
node docs/audit-nuit-2026-12-07/agent-14-eval-dump.mjs scripts/eval/benchmark-similarite-v1.json --url http://127.0.0.1:8848 > data/apres-v1.json   # …les 12 bancs
# comparaison hors-ligne AVANT/APRÈS (le comparateur lit deux dumps, jamais deux serveurs) :
node docs/audit-nuit-2026-12-07/agent-14-eval-compare.mjs --int8-dump data/avant-v1.json --fp32-dump data/apres-v1.json
# NOTE : les noms de flags --int8-dump/--fp32-dump sont hérités de la campagne int8-vs-fp32 ;
# pour AVANT/APRÈS fine-tune on réutilise le même outil (sémantique = dump 1 vs dump 2) —
# bascules, deltas, écarts de séparation sortent automatiquement (agent-14-eval-compare.mjs:8,32-71).
```

Le comparateur publie : mean|Δcos|, max|Δcos|, **bascules de verdict** (avec détail par paire),
et les écarts de séparation AVANT/APRÈS par banc — exactement les métriques du §2.6.

### 2.6 Critères chiffrés de succès et critère d'arrêt

**Succès minimal (portes, toutes nécessaires)** :
- **G1** — zéro paire label 1 sous 0,60 ET zéro paire label 0,5 au-dessus de 0,85 sur les 280 paires ;
- **G2** — paires ciblées : v1 id 8 ≥ 0,65 ; v1 id 9 ≥ 0,65 ; v2 id 12 ≤ 0,55 ; v2 id 15 ≤ 0,55 ;
- **G3** — non-régression : bascules de verdict ≤ 5 % des paires **non ciblées** (référence :
  5/111 = 4,5 % pour int8↔fp32, agent-14.md:168) ; prêt/emprunt ≥ 0,85 ; isotopes ≥ 0,70 ;
  aucune paire avec |Δcos| > 0,10 ;
- **G4** — écart de séparation consolidé ≥ 0,03 (aujourd'hui : 0,0076 v1 / 0,0085 v2) et aucun
  banc à deux groupes avec écart ≤ 0.

**Succès complet** : G1-G4 ET v1 id 8/id 9 ≥ 0,70 ET hexose/clé primaire sous la médiane des
label 1 de v2 ET passage satisfaisant sur C-MTEB (sous-ensemble chinois, mesuré APRÈS — l'APRÈS
ne doit pas dégrader le chinois).

**On ne fine-tune PAS si… (critère d'arrêt, dans l'ordre)** :
1. **La mesure est confondue** : après vérification de la sortie dense fp32 (`sentence_embedding`,
   pooling CLS — agent-14.md:168) et re-mesure de la baseline, les faiblesses ciblées passent les
   seuils SANS entraînement → c'était un artefact, pas un défaut du modèle.
2. **Le défaut ne touche pas l'axe métier** : v1/v2 sont des paires académiques FR ; l'axe produit
   est le ZH entreprise/RAG (v7/v9). Si aucun utilisateur réel ne signale le registre, corriger des
   paires de manuel scolaire est du perfectionnisme, pas de la valeur.
3. **Pas de données** : moins de ~10 000 triplets d'entraînement pertinents et validés disponibles
   (les 280 paires jugées sont de l'évaluation, jamais de l'entraînement).
4. **Pas de budget** : coût GPU estimé > ~50 $ OU pas de créneau humain documenté.
5. **Pas de traçabilité** : impossible de consigner SHA du checkpoint, recette d'export int8,
   dumps AVANT/APRÈS complets et jugement de Thomas sur les 42 paires.

### 2.7 Pourquoi la décision 2026-11-30 reste le défaut

Le fine-tune est **techniquement possible, légal (MIT), et peu coûteux en GPU (~3-7 $)** — mais :
la valeur du projet est l'**architecture autour du modèle** (batching, packaging, sécurité,
distribution — décision durable 2026-11-30) ; le défaut mesuré est hors de l'axe métier actuel ;
il n'existe **aucun utilisateur** pour le signaler ; le coût réel est le temps humain d'un solo,
mieux investi à obtenir le premier utilisateur (priorité n°1 de la passe). Le fine-tune ne devient
rationnel que si un déclencheur mesurable (§M3) l'exige.

---

## M3 — Verdict final

**VERDICT : PLUS TARD (non maintenant, non définitivement).**

Le fine-tune v0.3 se déclenche si **T1 ET (T2 OU T3)** :
- **T1 (mesure)** : le protocole AVANT est exécuté sur les 280 paires APRÈS correction de la
  confusion de sortie fp32, et confirme les faiblesses : v1 id 8 < 0,60, v1 id 9 < 0,60, hexose >
  médiane des label 1 de v2.
- **T2 (utilisateur)** : un utilisateur réel signale un échec de similarité sur un registre du banc
  (ex. FAQ ZH distinguant mal registre familier/soutenu, retrieval juridique confondant deux
  notions proches), OU un cas d'usage concret de l'axe métier l'exige.
- **T3 (extension d'axe)** : le produit s'étend volontairement aux registres faibles (ex. module
  pédagogique FR, parsing de définitions formelles) et la qualité y devient un argument de vente.

Et à condition des portes §2.6 (données ≥ 10k triplets, budget ≤ 50 $ GPU, traçabilité complète,
jugement Thomas consigné sur les 42 paires). **Sinon : la décision 2026-11-30 s'applique — pas
d'entraînement, la valeur reste l'architecture.**

---

## Blocages / questions

1. **Jugement Thomas** : les 42 paires (liste numérotée ci-dessus) attendent son verdict —
   « À CONFIRMER PAR THOMAS » figure dans chaque note JSON. Où/quand poser la question en liste
   numérotée au point d'étape (règle D-D du plan) ?
2. **Périmètre d'écriture** : mes 3 bancs vivent dans `docs/passe-perfection-2026-12-08/data/`
   (ma règle absolue). L'intégration éventuelle dans `scripts/eval/` (et le README des bancs)
   appartient au lead.
3. **Comparateur AVANT/APRÈS** : `agent-14-eval-compare.mjs` nomme ses flags `--int8-dump`/
   `--fp32-dump` (héritage de la campagne). Réutilisé tel quel pour AVANT/APRÈS fine-tune — valider,
   ou prévoir un renommage hors de mon périmètre.
4. **Harnais** : `agent-14-eval-dump.mjs`/`agent-14-eval-compare.mjs` vivent dans
   `docs/audit-nuit-2026-12-07/` (dossier d'audit). Les promouvoir vers `scripts/eval/` si le
   protocole devient récurrent.
5. **ZH** : mes 8 paires ZH (v12) sont construites par moi, non relues par un locuteur natif ;
   Thomas est débutant en ZH — faire relire les textes par un tiers avant de figer le banc ?
6. **Export de référence** : l'export int8 épinglé vient de la communauté (`gpahal/bge-m3-onnx-int8`).
   Tout fine-tune devrait repartir des poids officiels BAAI/bge-m3 et re-valider la chaîne complète
   (cos 1,000000). Décision d'export à trancher AVANT tout run.
7. **C-MTEB** : benchmark d'évaluation, pas données d'entraînement (correction fréquente de la
   confusion des deux) — le protocole l'utilise uniquement en mesure APRÈS.

## Fichiers produits (tous dans docs/passe-perfection-2026-12-08/)

- `finetune-v03.md` — ce rapport (M1 paires + M2 protocole + M3 verdict).
- `data/benchmark-registres-v10.json` — 16 paires registre technique↔vulgaire.
- `data/benchmark-hardneg-v11.json` — 12 paires définitions formelles + hard negatives.
- `data/benchmark-registres-zh-fr-v12.json` — 14 paires registres variés ZH/FR.

Aucune autre écriture, aucun code source modifié, aucun serveur lancé, aucune mesure effectuée.
