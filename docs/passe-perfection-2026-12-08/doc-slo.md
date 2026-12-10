# Passe perfection 2026-12-08 — Corrections EXACTES du re-dimensionnement au SLO (agent doc-slo)

> **Agent :** doc-slo (enfant du lead, passe perfection Jing-Embed 2026-12-08).
> **Périmètre respecté :** aucune écriture hors `docs/passe-perfection-2026-12-08/` ; aucun serveur, aucune mesure, aucun `.bench-lock`. Ce rapport = les textes EXACTS prêts à coller par le lead. Chaque passage cité a été RELU aujourd'hui (2026-12-08) avec ses numéros de ligne actuels.
> **Faits sources (non contredits, non reformulés sans date) :** agent-28-fleet.md §3-§3.5 (C_SLO(p99 ≤ 1 s) = 2 req/s par instance mesuré 2026-12-08, 3 passes, pire passe ; ~130 instances au SLO = ×4,3 vs 30 au plafond ; table des deux SLO §3.4) ; agent-14.md (2026-12-07 : capacité open-loop 5,3 t/s, genou 9,5-10 req/s, plafond boucle fermée 9,3 t/s).

## Machine consignée (à citer avec chaque chiffre)

AMD Ryzen 5 7520U (4 cœurs physiques / 8 logiques), 16 Go RAM, Windows 11, JDK Temurin 25 — bge-m3 int8, textes courts (~28 tokens = convention du guide ; le texte de bench.js fait en réalité ~37 tokens, agent-14 2026-12-07). Dates des chiffres : plafond boucle fermée **2026-12-07** (table README d'origine : 2026-11-30) ; C_SLO **2026-12-08**.

---

## 1. Corrections par fichier cible (M1) — texte actuel → remplacement exact

### 1.1 docs/guide/partie-10-performance-scalabilite.md

#### 1.1.1 C1a — §8.1 « La méthode honnête, en cinq pas » (ligne 324)

**Actuel (l. 324) :**
> Un : partir des mesures — 9,3 textes/s par instance CPU (notre poste, bge-m3 int8, textes courts ~28 tokens).

**Remplacement exact :**
> Un : partir des mesures — deux chiffres par instance, sur notre poste (Ryzen 5 7520U, 4 cœurs physiques, 16 Go de RAM, bge-m3 int8, textes courts ~28 tokens) : le plafond, 9,3 textes/s en boucle fermée (mesuré 2026-12-07), et la capacité au SLO, C_SLO(p99 ≤ 1 s) = 2 req/s (mesuré 2026-12-08, courbe open-loop, trois passes).

*(Le reste de la phrase — « Deux : poser les hypothèses… » — est inchangé.)*

#### 1.1.2 C1b — §8.2 « L'exemple complet et transparent » (lignes 328 à 342, bloc entier)

**Actuel (l. 328-342, texte intégral) :**
> Objectif : un million d'utilisateurs. Hypothèses — les miennes pour l'exercice, remplace-les par les tiennes : chaque utilisateur fait en moyenne 5 requêtes d'embedding par jour ; le pic vaut 3 fois la moyenne ; chaque requête porte un texte ; chaque instance sert 9,3 textes/s (mesuré).
>
> | Étape | Calcul | Résultat |
> |---|---|---|
> | Volume quotidien | 1 000 000 × 5 | 5 000 000 requêtes/jour |
> | Débit moyen | 5 000 000 ÷ 86 400 | ~58 textes/s |
> | Débit au pic | 3 × 58 | ~174 textes/s |
> | Instances au pic | 174 ÷ 9,3 | ~19 instances |
> | Avec 50 % de marge | 19 × 1,5 | ~29, arrondi à 30 |
>
> Déroulons : un million d'utilisateurs à cinq requêtes par jour, c'est cinq millions de requêtes ; réparties sur les 86 400 secondes d'une journée, ~58 textes/s en moyenne ; au pic, trois fois plus — ~174 textes/s ; à 9,3 textes/s par instance, ~19 instances ; avec 50 % de marge pour pannes et mises à jour, ~29 — arrondi à 30. La facture mémoire s'en déduit : 30 instances × ~1,3 Go de RSS sous charge, de l'ordre de 39 Go de RAM pour la flotte — un ordre de grandeur tiré de nos mesures, pas un chiffre précis.
>
> Attention, nuance mesurée le 2026-12-08 : ce dimensionnement vaut AU PLAFOND — 9,3 textes/s en boucle fermée, c'est une file pleine et un p99 de 7 à 12 secondes. Au SLO interactif (p99 ≤ 1 s), la même machine ne sert que ~2 req/s par instance (courbe open-loop mesurée, trois passes) : le million d'utilisateurs au SLO demanderait ~130 instances, quatre fois plus. Tout chiffre de flotte doit préciser son SLO — plafond ou latence, jamais les deux confondus.
>
> Tout est contestable, et c'est le but : chaque hypothèse est écrite, chaque calcul vérifiable, chaque chiffre issu d'une mesure ou d'une multiplication. La marge de 50 % n'est pas du gaspillage : c'est ce qui sépare le dimensionnement du vœu pieux.

**Remplacement exact (tout le bloc, de « Objectif : un million » à « vœu pieux. ») :**
> Objectif : un million d'utilisateurs. Hypothèses — les miennes pour l'exercice, remplace-les par les tiennes : chaque utilisateur fait en moyenne 5 requêtes d'embedding par jour ; le pic vaut 3 fois la moyenne ; chaque requête porte un texte. Et une précision nouvelle, mesurée : une instance n'a pas UNE capacité, elle en a DEUX. Le plafond — 9,3 textes/s en boucle fermée, file pleine, mesuré le 2026-12-07 — répond à la question « combien d'instances pour que tout passe ». La capacité au SLO — C_SLO(p99 ≤ 1 s) = 2 req/s, mesurée le 2026-12-08 (courbe open-loop, trois passes, pire passe) — répond à « combien pour que 99 % des requêtes répondent en moins d'une seconde ». Ne jamais les confondre : c'est le piège n°1 du chapitre 8.
>
> | Étape | Calcul | Au plafond (9,3 textes/s) | Au SLO (2 req/s, p99 ≤ 1 s) |
> |---|---|---|---|
> | Volume quotidien | 1 000 000 × 5 | 5 000 000 requêtes/jour | 5 000 000 requêtes/jour |
> | Débit moyen | 5 000 000 ÷ 86 400 | ~58 textes/s | ~58 textes/s |
> | Débit au pic | 3 × 58 | ~174 textes/s | ~174 textes/s |
> | Instances au pic | 174 ÷ capacité | 174 ÷ 9,3 ≈ 19 instances | 174 ÷ 2 ≈ 87 instances |
> | Avec 50 % de marge | × 1,5 | ~29, arrondi à 30 | ~130 instances |
> | RAM de la flotte (int8) | instances × ~1,2-1,3 Go | ~39 Go | ~156-169 Go |
>
> Déroulons au SLO, la lecture honnête pour un service interactif : un million d'utilisateurs à cinq requêtes par jour, c'est cinq millions de requêtes ; réparties sur les 86 400 secondes d'une journée, ~58 textes/s en moyenne ; au pic, trois fois plus — ~174 textes/s ; à 2 req/s par instance au SLO (p99 ≤ 1 s), ~87 instances ; avec 50 % de marge pour pannes et mises à jour, ~130. Soit 4,3 fois les 30 du calcul au plafond : la différence, c'est la latence que le plafond abandonnait en silence — 9,3 textes/s en boucle fermée, c'est une file pleine et un p99 de 7 à 12 secondes. La facture mémoire s'en déduit : ~130 instances × ~1,2-1,3 Go de RSS sous charge, de l'ordre de 156 à 169 Go de RAM pour la flotte au SLO (39 Go au plafond) — un ordre de grandeur tiré de nos mesures, pas un chiffre précis.
>
> Deux lectures restent honnêtes, et c'est une décision produit, pas technique : (a) le SLO interactif tient TOUJOURS, pic compris → ~130 instances ; (b) le SLO ne tient qu'à la moyenne (~58 textes/s → 58 ÷ 2 ≈ 29, marge 50 % → ~44 instances), et le pic est absorbé par la file à latence dégradée → alors le « 30 » du plafond reste l'ordre de grandeur, à condition de l'ÉCRIRE ainsi : SLO dégradé au pic. Publier le tableau des deux SLO est la seule façon de ne rien laisser implicite.
>
> Attention, chiffre portable : « 2 req/s » n'existe pas dans l'absolu — il vaut pour NOTRE poste (Ryzen 5 7520U, 4 cœurs physiques, 16 Go de RAM). Le chiffre qui voyage d'une machine à l'autre est le débit par cœur au SLO : ~0,33-0,38 req/s par cœur utilisé (~5,25-6 cœurs sur 8 saturés par instance sous charge). Une machine de production plus puissante déplace C_SLO — c'est exactement ce que la mesure multi-machines (feuille de route D2) doit établir.
>
> Tout est contestable, et c'est le but : chaque hypothèse est écrite, chaque calcul vérifiable, chaque chiffre issu d'une mesure datée ou d'une multiplication. La marge de 50 % n'est pas du gaspillage : c'est ce qui sépare le dimensionnement du vœu pieux.

#### 1.1.3 C1c — §8.3 « Les trois pièges » (ligne 346, fragment)

**Actuel :**
> la linéarité parfaite (N × ~9,3 textes/s) ne vaut que pour des machines distinctes : sur une même machine, la mesure 2026-12-07 a réfuté le ×2 (duo ≈ 1,0×, CPU saturé dès une instance).

**Remplacement exact :**
> la linéarité parfaite (N × ~9,3 textes/s au plafond, N × 2 req/s au SLO) ne vaut que pour des machines distinctes : sur une même machine, la mesure 2026-12-07 a réfuté le ×2 (duo ≈ 1,0×, CPU saturé dès une instance).

#### 1.1.4 C1d — §8.4 « Ce que nous n'avons PAS encore mesuré » (ligne 350, fragment)

**Actuel :**
> Ce qui n'a pas encore été mesuré : N machines distinctes — c'est la feuille de route D2, avec le coût de coordination. D'ici là, la règle du projet est sans appel : jamais de « ça tient des millions » sans mesure.

**Remplacement exact :**
> Ce qui n'a pas encore été mesuré : N machines distinctes — c'est la feuille de route D2, avec le coût de coordination. En revanche, la courbe latence/charge complète d'une instance a été mesurée le 2026-12-08 (open-loop 1-6 req/s, trois passes) : C_SLO(p99 ≤ 1 s) = 2 req/s — c'est elle qui fonde le §8.2. D'ici là, la règle du projet est sans appel : jamais de « ça tient des millions » sans mesure.

#### 1.1.5 C1e — « À retenir » du chapitre 8 (ligne 352, paragraphe entier)

**Actuel :**
> > **À retenir :** la méthode : mesures d'abord (9,3 textes/s par instance), hypothèses écrites, calcul, marge, et l'inventaire de ce qui n'est pas mesuré ; notre exemple, hypothèses comprises, aboutit à ~30 instances pour un million d'utilisateurs — et il est à refaire avec tes hypothèses ; on dimensionne sur le pic, la marge achète la latence, et la coordination a un coût ; aucun test multi-instances n'a été réalisé à ce jour — la feuille de route D2 le prévoit ; jamais de « ça tient des millions » sans mesure.

**Remplacement exact :**
> > **À retenir :** la méthode : mesures d'abord — le plafond, 9,3 textes/s en boucle fermée (mesuré 2026-12-07), ET la capacité au SLO, 2 req/s à p99 ≤ 1 s (mesuré 2026-12-08) — puis hypothèses écrites, calcul, marge, et l'inventaire de ce qui n'est pas mesuré ; notre exemple, hypothèses comprises, aboutit à ~30 instances au plafond, ~130 au SLO — et il est à refaire avec tes hypothèses ; on dimensionne sur le pic, la marge achète la latence, et la coordination a un coût ; la linéarité multi-instances sur une MÊME machine est RÉFUTÉE (mesuré 2026-12-07 : duo ≈ 1,0×) — seule la mesure sur machines distinctes (feuille de route D2) peut la confirmer ; jamais de « ça tient des millions » sans mesure.

#### 1.1.6 C1f — §9.3 exercice « dimensionner une flotte » (ligne 447, fragments)

**Actuel :**
> calcule les instances comme au chapitre 8 (débit au pic ÷ 9,3, puis la marge), et écris trois phrases sur ce qui reste à mesurer.
> …ton dimensionnement contient les hypothèses écrites, le calcul, la marge, et la liste de ce qui n'est pas mesuré.

**Remplacement exact :**
> calcule les instances comme au chapitre 8 (débit au pic ÷ la capacité par instance — au plafond OU au SLO, précise lequel — puis la marge), et écris trois phrases sur ce qui reste à mesurer.
> …ton dimensionnement contient les hypothèses écrites, le SLO choisi (plafond ou p99 ≤ 1 s), le calcul, la marge, et la liste de ce qui n'est pas mesuré.

#### 1.1.7 C1g — §6.2 (ligne 254, occurrence résiduelle M4) « N fois ~9,3 » sans « machines distinctes »

**Actuel :**
> La flotte tient N fois ~9,3 textes/s — linéarité théorique à confirmer par la mesure multi-instances (chapitre 8).

**Remplacement exact :**
> La flotte tient N fois ~9,3 textes/s sur N MACHINES DISTINCTES — linéarité à confirmer par la mesure multi-machines (chapitre 8) ; sur une même machine, elle est déjà réfutée (duo ≈ 1,0×, mesuré 2026-12-07).

---

### 1.2 docs/STRATEGIE.md — §6 palier 1 (C2)

**Actuel (l. 129-131) :**
>   **SLO mesuré (2026-12-08)** : au SLO interactif (p99 ≤ 1 s), une instance ne sert que
>   ~2 req/s — le dimensionnement « 30 instances pour 1 M » (au plafond, p99 ~7-12 s)
>   devient **~130 instances au SLO** ; tout chiffre de flotte devra préciser SLO ou plafond.

**Remplacement exact :**
>   **SLO mesuré (2026-12-08)** : au SLO interactif (p99 ≤ 1 s), la capacité par instance
>   est **C_SLO = 2 req/s** (machine consignée : Ryzen 5 7520U, 4 cœurs physiques, 16 Go ;
>   courbe open-loop 1-6 req/s, 3 passes, pire passe — pire p99 à 2 req/s = 656 ms, à
>   3 req/s = 1389 ms → refus) ; le chiffre portable est ~0,33-0,38 req/s par cœur utilisé,
>   jamais « 2 req/s » dans l'absolu. Conséquence : le dimensionnement « 30 instances pour
>   1 M » (au plafond, p99 ~7-12 s) devient **~130 instances au SLO (×4,3)** ; tout chiffre
>   de flotte devra préciser SLO ou plafond, et publier les deux côte à côte (plafond boucle
>   fermée ET capacité au SLO).

---

### 1.3 README.md — section « Performance (measured) » (M2, ajout C3)

**Point d'insertion :** après le dernier point de la « Night campaign 2026-12-07 » (l. 293-294, point « 2 instances on one machine ≈ 1.0× throughput… ») et avant le bloc « Same-machine comparison (2026-12-08…) » (l. 296). Laisser une ligne vide avant et après le bloc.

**Ajout exact (EN) :**
> Day campaign 2026-12-08 (same machine — Ryzen 5 7520U, 4 physical cores, 16 GB — 3-rep
> protocol, worst pass; raw JSONs in the repo audit):
> - **Closed-loop ceiling ~9.3 texts/s (2026-12-07) vs capacity at the interactive SLO:
>   C_SLO(p99 ≤ 1 s) = 2 req/s (2026-12-08)** — the two numbers side by side, each with
>   its date. The ceiling is full-batch throughput (p99 7-12 s) and has no sizing value at
>   an interactive SLO; sized at the SLO, the 1 M-user example needs **~130 instances
>   (×4.3 vs the 30 at ceiling)**. Portable figure: ~0.33-0.38 req/s per used core
>   (~5.25-6 of 8 cores per instance under load) — never quote « 2 req/s » without this
>   machine.

---

### 1.4 README_ZH.md — section « 实测性能 » (M2, ajout C4, parité EN/ZH)

**Point d'insertion :** après le dernier point du bloc « 夜间实测（2026-12-07…） » (l. 280-281, point « 同机 2 实例 ≈ 1.0× 吞吐… ») et avant le bloc « 同机对比（2026-12-08… » (l. 283). Laisser une ligne vide avant et après le bloc.

**Ajout exact (ZH) :**
> 日间实测（2026-12-08，同机——Ryzen 5 7520U、4 物理核、16 GB——3 次重复、取最差一轮；
> 原始 JSON 在仓库审计目录）：
> - **闭循环上限约 9.3 条/秒（2026-12-07）与交互 SLO 容量 C_SLO(p99 ≤ 1 秒) =
>   2 请求/秒（2026-12-08）并排公布，各自带日期**——上限是满批次的吞吐（p99 7-12 秒），
>   对交互 SLO 没有扩容价值；按 SLO 扩容时，100 万用户示例需要 **约 130 实例（×4.3，vs
>   上限口径的 30）**。可移植口径：约 0.33-0.38 请求/秒/占用核心（每实例负载下占 8 核
>   中的约 5.25-6 核）——脱离这台机器引用「2 请求/秒」没有意义。

---

### 1.5 docs/audit-nuit-2026-12-07/audit-flotte.md — §6.2 à clore (M3, C5)

**Point d'insertion :** après le point 6 de §6.2 (« 6. **Pic 3× et 5 req/jour = hypothèses non mesurées**… », l. 174) et avant « ### 6.3 État scala-mesures » (l. 176). Une ligne vide avant et après.

**Ajout exact (phrase de clôture) :**
> **Clôture (2026-12-08) :** la non-cohérence n°1 « restait à mesurer entre 2 et 9 textes/s » — c'est fait. agent-28 (passe-jour-2026-12-08, §3-4) a mesuré la courbe open-loop 1-6 req/s sur la même machine consignée, 3 passes, pire passe : **C_SLO(p99 ≤ 1 s) = 2 req/s par instance** (pire p99 à 2 req/s = 656 ms ; à 3 req/s = 1389 ms → refus). L'ordre de grandeur prédit ici (2-4×) est confirmé et précisé : **×4,3** — ~130 instances au SLO pour l'exemple 1 M, contre 30 au plafond. La table des deux SLO à publier est détaillée dans agent-28 §3.4-3.5.

---

## 2. M4 — Cohérence croisée (grep daté, consigné en JSON)

Détail complet : `data/coherence-slo-2026-12-08.json` (grep du 2026-12-08, 38 occurrences classées, motifs : « N × 9,3 », « 30 instances », « 2 req/s sans machine »). Synthèse :

| Verdict | Nombre | Exemples |
|---|---|---|
| OK (réserve/qualificatif présent) | 18 | STRATEGIE l. 127 ; partie-10 l. 250/270/346 ; EXIGENCES-PERFORMANCE l. 45/55 ; README l. 257 ; partie-06 l. 354 ; PLAN-PRODUCTION l. 159 |
| À CORRIGER (correction préparée ci-dessous) | 10 | partie-10 l. 254 (C1g), l. 324-352 (C1a/b/e), l. 447 (C1f) ; STRATEGIE l. 130 (C2) ; EXIGENCES-PERFORMANCE l. 25/54 (C-M4-2/3) ; roadmap l. 256 (C-M4-4) ; MESSAGE-NOUVELLE-DISCUSSION l. 52 (C-M4-5) |
| HORS PÉRIMÈTRE (docs datés d'audit, déjà qualifiés) | 6 | agent-28-fleet.md ; audit-flotte §6.1 ; 00-plan-de-session.md |

### Corrections résiduelles M4 (hors les cinq cibles M1, à appliquer par le lead)

#### 2.1 C-M4-2 — docs/EXIGENCES-PERFORMANCE.md (l. 53-55)

**Actuel :**
> - **SLO mesuré (2026-12-08, courbe open-loop 1-6 req/s × 3 passes)** : au p99 ≤ 1 s, une
>   instance ne sert que ~2 req/s — tout chiffre de flotte doit préciser « au plafond »
>   (9,3 boucle fermée, p99 7-12 s) ou « au SLO » (~130 instances pour l'exemple 1 M, ×4,3).

**Remplacement exact :**
> - **SLO mesuré (2026-12-08, courbe open-loop 1-6 req/s × 3 passes, pire passe)** : au
>   p99 ≤ 1 s, la capacité par instance est C_SLO = **2 req/s** sur la machine consignée
>   (Ryzen 5 7520U, 4 cœurs physiques, 16 Go) — chiffre portable : ~0,33-0,38 req/s par
>   cœur utilisé ; tout chiffre de flotte doit préciser « au plafond »
>   (9,3 boucle fermée, p99 7-12 s) ou « au SLO » (~130 instances pour l'exemple 1 M, ×4,3).

#### 2.2 C-M4-3 — docs/EXIGENCES-PERFORMANCE.md (l. 25-27)

**Actuel :**
> - **Goulot mesuré = inférence CPU** : ~9,3–9,4 textes/s par instance (bge-m3 int8, textes
>   courts ~28 tokens, mesuré 2026-11-30, README). Optimiser la portion dominante (loi
>   d'Amdahl) — rien d'autre avant mesure.

**Remplacement exact :**
> - **Goulot mesuré = inférence CPU** : plafond ~9,3–9,4 textes/s par instance EN BOUCLE
>   FERMÉE (bge-m3 int8, textes courts ~28 tokens, mesuré 2026-11-30, README) ; capacité au
>   SLO interactif : C_SLO(p99 ≤ 1 s) = 2 req/s (mesuré 2026-12-08, machine consignée).
>   Optimiser la portion dominante (loi d'Amdahl) — rien d'autre avant mesure.

#### 2.3 C-M4-4 — docs/passe-jour-2026-12-08/roadmap-h1-2026.md (l. 255-257)

**Actuel :**
> - E7 remplace le dimensionnement optimiste par une capacité **au SLO mesuré** — c'est la correction la
>   plus rentable du calcul « 30 instances » (l'audit-flotte §6.2 estime 2-4× d'instances pour un
>   p99 ≤ 1 s ; seul E3a le tranchera).

**Remplacement exact :**
> - E7 remplace le dimensionnement optimiste par une capacité **au SLO mesuré** — c'est la correction la
>   plus rentable du calcul « 30 instances » (l'audit-flotte §6.2 estimait 2-4× d'instances pour un
>   p99 ≤ 1 s ; E3a l'a tranché ce jour : C_SLO(p99 ≤ 1 s) = 2 req/s → ×4,3, ~130 instances — agent-28 §3).

#### 2.4 C-M4-5 — docs/lancement/MESSAGE-NOUVELLE-DISCUSSION.md (l. 51-52)

**Actuel :**
> (b) /v1/ready (503 à file ≥ 90 %) ; (c) re-dimensionnement au
> SLO (2 req/s par instance à p99 ≤ 1 s — mesuré) ; (d) préparer E4 (preuve N machines).

**Remplacement exact :**
> (b) /v1/ready (503 à file ≥ 90 %) ; (c) re-dimensionnement au
> SLO (C_SLO = 2 req/s par instance à p99 ≤ 1 s — machine consignée, mesuré 2026-12-08) ; (d) préparer E4 (preuve N machines).

### Observations bonus (hors motifs, signalées, sans correction imposée)

1. **README.md l. 248** : « AMD Ryzen 5 7520U (8 cores…) » — 8 = cœurs logiques ; précision optionnelle « (4 physical / 8 logical cores) ». **STRATEGIE l. 125-126** : « CPU 8 cœurs sature » — idem (logiques).
2. **Contradiction RAM** : `docs/audit-nuit-2026-12-07/agent-14.md` l. 20 dit « RAM 128 Go (valeur du chef d'orchestre…) » alors que la machine consignée est 16 Go (README, agent-28 §0). Doc d'audit daté : ne pas réécrire, mais trancher la valeur officielle (question ci-dessous).
3. **TODO périmé** : `docs/PLAN-PRODUCTION.md` l. 93 item 5 (« bench.js open-loop exécuté et publié… padding O(seq²) ») est FAIT depuis le 2026-12-07 (agent-14) — à rayer/mettre à jour.
4. **partie-12 l. 25** : table « 9,3 textes/s, 0 rejet » = boucle fermée — le chapitre méthodo l'enseigne déjà ; aucune action.

---

## Blocages / questions

1. **RAM contradictoire** (agent-14 : 128 Go vs machine consignée 16 Go) : quelle valeur fait foi pour « la machine consignée » ? J'ai utilisé 16 Go partout (README + agent-28 §0 concordants). Si 16 Go est confirmé, laisser l'audit daté tel quel.
2. **Parité EN/ZH** : les README EN et ZH sont déjà synchrones (structure identique) ; mes ajouts C3/C4 sont strictement parallèles, mais je ne lis pas le chinois — le lead (ou un relecteur ZH) doit vérifier le style des deux phrases ZH ajoutées.
3. **Aucun autre blocage** : tous les passages cités ont été relus ce jour avec leurs numéros de ligne ; les faits chiffrés sont repris tels quels de agent-28/agent-14 avec leurs dates.

## Fichiers produits (mon dossier uniquement, aucune autre écriture)

- `docs/passe-perfection-2026-12-08/doc-slo.md` — ce rapport.
- `docs/passe-perfection-2026-12-08/data/coherence-slo-2026-12-08.json` — M4 (grep daté, 38 occurrences classées).
