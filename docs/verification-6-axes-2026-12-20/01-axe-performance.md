# Axe 1 — Performance : vérification point par point (agent « perf »)

**Rapport daté 2026-12-20 (vérification effectuée le 2026-12-20 au soir).**
**Périmètre :** README.md §Performance (L299-445) + rapports datés + JSON bruts du dépôt.
**Méthode :** chaque chiffre a été re-tracé jusqu'à sa source datée (JSON brut lu directement, ou rapport daté citant ses JSON). Aucune mesure exécutée (règle : toute exécution passe par l'agent « mesure », cf. append dans `mesures-demandees.md`). Zéro chiffre inventé : quand la preuve brute manque, c'est dit et le verdict baisse.
**Légende des verdicts :** PROUVÉ (source datée retrouvée, machine/protocole vérifiés) · PROUVÉ\* (source datée retrouvée mais JSON brut absent du dépôt) · NON PROUVÉ · À RE-MESURER · CONTREDIT.

---

## 1. Verdict exécutif

1. **« Jing-Embed est le plus rapide des serveurs mesurés sur cette machine » est PROUVÉ**, avec des preuves brutes retrouvées pour presque toutes les cellules : campagne du 2026-12-09 (Jing/Ollama/fastembed/torch, JSON lus : Jing S1 173,8-178,9 ms, S2 7,41-7,88 t/s, S3 528-1 170 ms), TEI du 2026-12-11 (186,5-202,4 ms / 4,14-4,87 t/s / pire S3 6,76 s) et paire même-jour du 2026-12-13 (Jing v0.2.2 133,7-153,9 ms / 8,80-8,83 t/s / 157,9-186,3 ms vs TEI 197,9-225,3 ms / 4,08-4,42 t/s / 6,08-7,58 s).
2. **« Parmi les plus rapides » n'est pas démontré au-delà d'UNE machine** : toutes les preuves portent sur le même poste (Ryzen 5 7520U, 4 cœurs physiques / 8 logiques, 16 Go RAM — 15,3 Go mesurés, `tei-meta.json` du 11/12 — Windows, CPU only). Le README le dit lui-même et c'est exact. **« Plus rapide du monde » est NON PROUVÉ et correctement jamais revendiqué** (aucun bench public daté TEI/GPU n'existe ; la campagne GPU RunPod reste le seul chemin, non exécutée).
3. **Deux tables anciennes du README n'ont pas de JSON brut dans le dépôt** : la table 2026-11-30 (solo ~134 ms, plafond 9,3-9,4 t/s) et la table p99 2026-12-06 (1,74/2,49 s ; 6,86/8,61 s). Elles sont **corroborées par les re-mesures ultérieures** (solo 134 ms reproduit le 12-07 ; plafonds re-mesurés 12-06/12-07/12-13), donc pas réfutées — mais pour un projet dont la règle est « chaque chiffre a son JSON brut », c'est un trou de traçabilité à combler (re-mesure demandée, append).
4. **L'écart S3 entre le 09/12 (528-1 170 ms) et le 13/12 (157,9-186,3 ms) reste INEXPLIQUÉ** : consigné partout (README L393, flash §6, mémoire), et à juste titre — le contrôle uber-jar du 13/12 (15:46, S1 147,1-154,6 ms ≈ quarkus-app) innocente le packaging pour S1 seulement ; **aucun contrôle S3 même jour sur l'uber-jar n'existe**. Toute attribution à v0.2.2/v0.3 reste interdite. C'est le point noir n°1 de la traçabilité.
5. **L'A/B S1 du 20/12 04:17→04:25 (gelé v0.2.3 vs branche) confirme « pas de régression du chemin dense »** : recouvrement complet 241,51-306,41 ms vs 224,54-308,14 ms, même heure, 3 reps, drift ≤ 39,2 ms — mais les deux ≈ 2× la référence du 13/12 (machine chargée la nuit) : aucun absolu n'en sort, la conclusion est bien formulée.
6. **Aucun chiffre CONTREDIT trouvé.** Les réserves d'équité (TEI en Docker/WSL2, TEI fp32 vs Jing int8, batch matériel TEI plafonné à 8, jours différents, GPU jamais mesuré, DirectML impasse vérifiée 12-06, 3 répétitions, A/B même jour) sont toutes présentes et correctes dans le README.

---

## 2. Tableau point-par-point

Toutes les dates/heures en heure locale (+01:00). Machine de référence pour toutes les cellules sauf mention : **AMD Ryzen 5 7520U, 4 cœurs physiques / 8 logiques, AVX2 sans AVX-512, 16 Go RAM (15,3 Go mesurés), Windows, JDK 25, CPU only**.

| # | Chiffre publié (README) | Source datée exacte | Preuve retrouvée | Verdict | Écart constaté |
|---|---|---|---|---|---|
| 1 | Jing S1 174-179 ms (12-09) | `docs/passe-perfection-2026-12-08/perf-comparatif.md` ; campagne 2026-12-09 00:23-00:26 | JSON bruts `jing-s1-rep{1..3}.json` lus : p50 **173,8 / 178,5 / 178,9 ms**, drift ≤ 25,8 ms, uber-jar, bench.js v2, 3 req/s ×120 | **PROUVÉ** | aucun |
| 2 | Jing S2 7,4-7,9 t/s, p50 1,85-1,92 s, p99 2,2-2,8 s (12-09) | idem, 00:30-00:32 | `jing-s2-rep{1..3}.json` lus : goodput **7,687 / 7,408 / 7,878 t/s** ; p50 **1887 / 1916 / 1847 ms** ; p99 **2763 / 2714 / 2219 ms** (plage 2,22-2,76 s) | **PROUVÉ** | aucun |
| 3 | Jing S3 p50 1,17 s pire passe (12-09) | idem, 00:25-00:26 | `jing-s3-rep{1..3}.json` lus : p50 **1170,1 / 607,4 / 528,2 ms** → pire passe 1 170 ms | **PROUVÉ** | aucun |
| 4 | TEI 186-202 ms / 4,1-4,9 t/s / S3 6,8 s (12-11) | `docs/passe-excellence-2026-12-10/tei-analyse-agent.md` + `data/tei/`, 2026-12-11 08:29-10:52 | JSON `-r2` lus : S1 **186,5 / 196,1 / 202,4 ms** ; S2 **4,138 / 4,866 / 4,512 t/s** ; S3 **5387 / 2547 / 6760 ms** (pire 6,76 s) ; image épinglée `cpu-1.10.1`, pooling cls | **PROUVÉ** | aucun ; réserves Docker/WSL2 + fp32 + batch cap 8 + jour différent (11 vs 09) = dites au README |
| 5 | Ollama 273-280 ms / 2,7-4,2 t/s / 12,6 s (12-09) | perf-comparatif.md, 00:34-00:38 | `ollama-s1-rep{1,3}.json` lus : **272,9 / 279,6 ms** ; `ollama-s3-rep{1,3}.json` : **12 611 / 12 030 ms** ; S2 2,66-4,18 t/s (rapport + `ollama-s2-rep*.json`) | **PROUVÉ** | aucun |
| 6 | fastembed 383-901 ms / 4,7-5,2 t/s / 5,1 s (12-09) | perf-comparatif.md + `fastembed-bench.json` | rapport daté + JSON brut présent (in-process wrapper **déclaré**, sémantique bench.js répliquée) ; S3 pire 5 063,5 ms | **PROUVÉ** | aucun |
| 7 | torch 14-30 s / 1,9-2,0 t/s / 52 s (12-09) | perf-comparatif.md + `torch-bench-dense-*.json` | rapport daté + JSON présents ; S1 14,2-30,1 s (saturé : capacité 2 t/s < 3 req/s, dit), S3 pire 52,0 s | **PROUVÉ** | aucun |
| 8 | v0.2.2 (13/12) : S1 133,7-153,9 ms, S2 8,80-8,83 t/s, S3 157,9-186,3 ms, 0 rejet/2 436 | `docs/passe-nuit-excellence-2026-12-13/flash/01-performance-flash.md` §2 + `data/dense-quarkus-app/` | `meta-s1.json` lu : 153,87 / 133,69 / 135,80 ms (commit 2febb54 = tag v0.2.2, SHA jar consigné, flags jpackage) ; S2 8,803/8,813/8,829 ; S3 186,34/174,76/157,92 (drift ≤ 28,4 ms) | **PROUVÉ** | aucun |
| 9 | TEI même jour 13/12 : 197,9-225,3 ms / 4,08-4,42 t/s / 6 078-7 578 ms | `flash/data/tei/tei-meta-s1-s2-s3.json`, 15:08:36 → 15:18:26 | meta lue : S1 **197,9 / 225,3 / 216,6 ms** ; S2 **4,42 / 4,37 / 4,08 t/s** ; S3 **6604,8 / 6078,0 / 7578,2 ms** ; hashes modèle consignés | **PROUVÉ** | nuance §3-réserves : matrices plus petites côté TEI (70/462/130 mesurés vs 120/512/180) et warmup intra-run vs préchauffe séparée |
| 10 | Écart S3 12-09 (528-1 170 ms) vs 13-12 (158-186 ms) | README L393, flash §6, mémoire projet | consigné « non expliqué » partout ; contrôle uber-jar du 13/12 (15:46, `dense-uberjar/meta-s1.json` : S1 147,1-154,6 ms) innocente le packaging pour **S1 seulement** ; aucune variable S3 contrôlée | **CONSIGNÉ NON EXPLIQUÉ** — attribution interdite (respecté) | candidates : flags JVM non consignés le 12-09, serveur java étranger ~4,5 Go WS le 12-09, packaging (S3 non contrôlé) |
| 11 | Table 2026-11-30 : solo ~134 ms/~6,8 t/s, batch16 ~1,7 s/9,4, 16c ~1,9 s, 32c ~3,5 s, 64c ~6,8 s/9,3, 0 rejet | README L301-310 (« measured 2026-11-30 ») | **aucun JSON daté 2026-11-30 dans le dépôt** (grep exhaustif) ; corroboré : solo 134 ms reproduit 12-07 (agent-14 C1, t28-r1) et 12-08 (min 135,5 ms) ; plafonds re-mesurés 12-06 (9,1/8,9 t/s), 12-07 nuit (7,2-7,7), 13/12 S2 (8,80-8,83) | **PROUVÉ\*** (corroboré, brut absent) | correction doc proposée §4-C1 |
| 12 | p99 2026-12-06 : 16c 1,74/2,29/2,49/max 2,50 s à 9,1 t/s ; 64c 6,86/8,59/8,61/max 8,68 s à 8,9 t/s ; 0 rejet ; RSS 1,27 Go | `docs/EXIGENCES-PERFORMANCE.md` §5 (fiche datée 12-06, « consignés au README ») | fiche retrouvée ; **JSON bruts absents du dépôt** ; non réfutés par la nuit 12-07 (machine 10-25 % plus lente ce soir-là, agent-14 §2) ; 16c p99 recoupé par S2 du 13/12 (p99 2 279-2 841 ms ≈ 2,49 s) | **PROUVÉ\*** (doc datée, brut absent) | re-mesure demandée (append) |
| 13 | Plafond boucle fermée 9,3-9,4 t/s ; « ~9.3 texts/s (2026-12-07) » L360 | table 11-30 + agent-14 §2/§8 | la valeur 9,3-9,4 date du **30/11** (et 9,1 le 12-06) ; la nuit du **12-07 a mesuré 7,2-7,7 t/s** (A2/A3, machine plus lente) | **PROUVÉ** (chiffre) mais **attribution mal datée** en L360 | correction doc proposée §4-C2 |
| 14 | Open-loop ≈ 5,3 t/s (4,4 fp32) ; genou 9,5-10 req/s ; ≥ 12 → 281-315 rejets, p50(OK) 34-38 s (12-07) | `docs/audit-nuit-2026-12-07/agent-14.md` §3 | tableau complet lu (3 passes × 8 taux, JSON `phb-p{1,2,3}-r*`) : 0 rejet à 9,5 ; 3-102 à 10 ; 281-315 à 12-16 ; goodput 5,3 à 6 req/s | **PROUVÉ** | aucun |
| 15 | Warmup 50 → p99 −38 % (2,37 vs 3,82 s) | agent-14 §2 | A2-r1 (w50) vs A1-r1 (w0) : p99 **2365 vs 3818 ms** = −38 % (p50 −3,8 %, hors seuil) | **PROUVÉ** | aucun |
| 16 | Courbe longueur solo p50 ≈ 13 + 4,6·n ms (27t→134 ms, 512t→2,4 s) | agent-14 §4 | fit moindres carrés sur 5 points mesurés (134/339-453/554-631/1117-1148/2332-2760 ms), résidus ≤ 15 %, O(seq²) réfuté sur cette plage | **PROUVÉ** | aucun |
| 17 | 1 texte 512t dans lot de 8 → lot ×13,6 (56,5 s vs 4,2 s) | agent-14 §5 | mix 7,1 : **56 879 / 58 723 / 54 461 ms** vs réf. 8,0 : **4 198 / 3 765 / 4 571 ms** → ×13,6 | **PROUVÉ** | aucun |
| 18 | fp32 ×1,5-1,65 plus lent ; wait-ms 60 s se déclenche (p99 59,9-60,2 s) | agent-14 §6 | 16c ratio 1,5-1,6 ; 64c **1,65 stable ±1,5 %** ; open-loop fp32 6,6/8,8 req/s → p99 59,9-60,2 s | **PROUVÉ** | aucun |
| 19 | Mémoire pire cas 4,43 Go (64×16k chars) | `docs/audit-nuit-2026-12-07/axe-memoire.md` §2 | conc 64 : 62/64 rejetées 503, **commit privé 4,43 Go** (WS 4,27 Go), serveur vivant, 0 erreur loggée | **PROUVÉ** | aucun |
| 20 | C_SLO(p99 ≤ 1 s) = 2 req/s (12-08) ; ~0,33-0,38 req/s/cœur | `docs/passe-jour-2026-12-08/agent-28-fleet.md` §3.2 | pire p99 à 2 req/s = 656 ms ; à 3 req/s = 1 389 ms (2 passes/3 au-dessus) ; JSON `agent-28-fleet-curve-r{1..6}p{1..3}.json` présents | **PROUVÉ** | aucun |
| 21 | Profil solo : session.run ≈ 87 %, tokenisation 0,2 %, reste ≈ 12 % (12-08) | `docs/passe-jour-2026-12-08/profil-solo-134ms.md` §4 | run 252,61 ms / 87,3 % (p50 90,4 %) ; MatMuls 65,5 % du run ; **journée chargée** : absolus ≠ référence nuit (min 135,5 ms reproduit le plancher) | **PROUVÉ** (répartition) | absolus du jour non publiables (dit dans la source) |
| 22 | 2 instances ≈ 1,0× (0,80-0,95) | `docs/audit-nuit-2026-12-07/scalabilite-linearite.md` §4 | duo 3,70+3,77 / 2,99+3,08 t/s vs solo 7,11-8,48 → coefficients 0,71-1,05 (moy. 0,80 / 0,95 selon la base) | **PROUVÉ** | aucun |
| 23 | Rerank MCP pire cas 55,8-59,6 s ; témoin p50 249,8 ms → 49,1 s (×196) ; 10/10 timeouts à 5/10/20 conc (14/12) | `docs/passe-code-2026-12-14/flash/data/T20-nosemaphore/` | `t20-rerank.json` lu : rep1 callMs **59 553 ms**, inférence 48,16 s ; witness repos p50 **249,8 ms** (README cohérent) | **PROUVÉ** | aucun |
| 24 | Re-mesure post-passe 14/12 : S1 184,9-216,9 ms ; A/B baseline même jour 193,0-200,8 ms | `flash/data/T21/meta.json` + `T21-baseline/meta.json` (16:37-16:44) | T21 (main 6aa5b56) : **184,8 / 216,9 / 198,2 ms** ; baseline (29d8079) : **198,5 / 193,0 / 200,8 ms** → variance machine, pas de régression | **PROUVÉ** | aucun |
| 25 | Warmup réduit : S1 148,8-210,5 ms, 1re requête 520-785 ms puis 169-394 ms | `flash/data/Q2-reduced-warmup*/meta.json` | Q2 : **148,8 / 183,8 / 188,6 ms** ; first-requests : 1er dense 520,1 ms puis 169-193 ms ; run1 présent (borne 210,5) | **PROUVÉ** | aucun |
| 26 | A/B S1 20/12 04:17→04:25 : « pas de régression du chemin dense » | `07-correctifs-2026-12-20.md` L84 + `T21-frozen-20261219` / `T21-branche-20261219` metas | gelé (f82be2a4, v0.2.3) : **241,51-306,41 ms** (04:20) ; branche (82a43bfa, c825665) : **224,54-308,14 ms** (04:25) → recouvrement total ; drift ≤ 39,2 ms (< 50) ; les deux ≈ 2× la réf. 13/12 (machine chargée la nuit) | **PROUVÉ** (conclusion relative) ; aucun absolu | la branche mesurée est @c825665, pas le 8383716 final — chemin dense identique, sans effet sur la conclusion |
| 27 | GPU : « aucun chiffre » | README complet + EXIGENCES §4-5 + mémoire | aucun chiffre GPU nulle part ; campagne GPU (RunPod) = backlog jamais exécuté ; CUDA EP gated non benchmarké | **NON MESURÉ — correctement non revendiqué** | conforme |
| 28 | « Fastest in the world » | README L426-429 | texte : « still not demonstrable from a single machine: external reproduction with this protocol is invited » | **NON PROUVÉ — correctement non revendiqué** | conforme à la règle « interdit sans bench public daté » |

---

## 3. Verdict global honnête — « parmi les plus rapides »

**Ce qui est PROUVÉ, sans contorsion :**
Sur **une seule machine** (AMD Ryzen 5 7520U — Zen 2, 4 cœurs physiques / 8 logiques, AVX2 sans AVX-512 — 16 Go RAM, Windows, CPU only, JDK 25), avec **le même protocole** (`scripts/bench.js` v2, 3 scénarios S1/S2/S3, 3 répétitions, warmup, drift d'émission plafonné), Jing-Embed **int8** a été mesuré **n°1 des 5 moteurs comparés** aux dates suivantes :
- **2026-12-09** : Jing 174-179 ms / 7,4-7,9 t/s / pire S3 1,17 s — devant Ollama 0.40.21 F16 (273-280 ms / 2,7-4,2 t/s / 12,6 s), fastembed 0.9.1 fp32 (383-901 ms / 4,7-5,2 t/s / 5,1 s) et torch 2.15 fp32 (14-30 s / 1,9-2,0 t/s / 52 s) ;
- **2026-12-11** (TEI) : Jing 174-179 ms vs TEI 1.10.1 fp32 Docker 186-202 ms (+7 %) ; S2 ×1,7 ; S3 ×5-6 ;
- **2026-12-13** (paire même jour, la preuve la plus solide) : Jing v0.2.2 133,7-153,9 ms / 8,80-8,83 t/s / 157,9-186,3 ms vs TEI 197,9-225,3 ms / 4,08-4,42 t/s / 6,08-7,58 s — Jing devant sur les trois scénarios, 0 rejet sur 2 436 requêtes.
- Le classement honnête 12-08 (CrispEmbed Q8_0 ×3-6) et le socle de capacité (open-loop 5,3 t/s, C_SLO = 2 req/s, profilage 87 % session.run, courbe 13+4,6·n ms, ×13,6 lots mixtes, fp32 ×1,5-1,65, warmup −38 %, pire cas mémoire 4,43 Go) sont **tous retrouvés dans des rapports datés + JSON bruts**.

**Réserves qui bornent la portée (toutes déjà écrites au README, vérifiées exactes) :**
1. **Une seule machine, jamais de reproduction externe** — le protocole est publié et l'invitation lancée, mais aucun re-run tiers n'existe à ce jour.
2. **TEI mesuré dans Docker Desktop/WSL2** (sa seule voie Windows), **fp32 (~2,3 Go) vs Jing int8 (~570 Mo)**, et **batch matériel plafonné à 8 séquences** (logs TEI) vs 64 pour Jing — TEI se bat avec un bras attaché ; l'écart S1 n'est que de +7 % (11/12, paire Jing 09/12 vs TEI 11/12) et 22-41 % (13/12, rep à rep (TEI−Jing)/TEI, dérivé des JSON bruts le 2026-12-21), ce qui crédite TEI.
3. **Cellules de jours différents** dans la table 5-moteurs (Jing/Ollama/fastembed/torch le 09/12, TEI le 11/12) — partiellement levé par la paire même-jour du 13/12, elle-même à ~14 h d'écart (00:31-01:13 vs 15:08-15:18).
4. **La machine varie de ~30 % selon l'heure/l'état** (prouvé le 14/12 par l'A/B même jour) : les chiffres absolus ne voyagent pas d'un jour à l'autre ; les classements même-jour, oui.
5. **Le binaire gelé v0.2.3 n'a pas de campagne fraîche du 20/12** (S1/S2/S3 du jour = seedée dans `mesures-demandees.md`, pas encore exécutée au moment de cette vérification) ; le dernier point de mesure complet du binaire publié reste le 13/12 (v0.2.2, même code que v0.2.3 hors warmup réduit) et l'A/B S1 du 20/12 04:17-04:25 (relatif seulement).

**Ce qui manque pour « du monde » (et rien d'autre n'y mène) :**
1. **Reproduction externe** du protocole sur au moins une machine indépendante (le README l'invite déjà).
2. **Une campagne GPU datée** (RunPod 10-40 €, protocole déjà rédigé : `flash/09-protocole-gpu-runpod-vast.md`) — car le jour où un TEI/GPU public bat Jing sur GPU, la revendication CPU ne suffira plus.
3. **Des benchs publics datés de référence** (TEI officiel, chux0519/embeddings.cpp STANDARD.md) pour situer Jing hors de la bulle du poste.
En l'état : **« parmi les plus rapides » = PROUVÉ sur cette machine, à ces dates, avec ces réserves — et c'est exactement ce que le README affirme.** « Du monde » = NON PROUVÉ, correctement non revendiqué.

---

## 4. Corrections documentaires proposées (diff exact)

Aucune correction bloquante ; quatre points de précision, tous dans README.md (EN), aucun dans les fichiers d'une autre session.

**C1 — Table 2026-11-30 (L301-310) : JSON bruts absents du dépôt.**
Diff proposé, après la ligne 302 (`...short texts (~29 tokens):`) :
```
Measured 2026-11-30 ... (~29 tokens):
```
→
```
Measured 2026-11-30 ... (~29 tokens; this early table predates the raw-JSON
rule — no raw files are in the repo for it; the values are corroborated by
later campaigns: solo 134 ms reproduced 2026-12-07, S2 16c 8.80-8.83 texts/s
re-measured 2026-12-13):
```

**C2 — Attribution du plafond en L360 (« Closed-loop ceiling ~9.3 texts/s (2026-12-07) »).**
La nuit du 12-07 a mesuré 7,2-7,7 t/s (agent-14 §2 : machine 10-25 % plus lente que le 12-06). La valeur 9,3-9,4 date du 30/11. Diff proposé :
```
- **Closed-loop ceiling ~9.3 texts/s (2026-12-07)** vs capacity at the interactive SLO:
```
→
```
- **Closed-loop ceiling ~9.3 texts/s (2026-11-30; re-measured 9.1 on the 2026-12-06
  morning and 7.2-7.7 on the 2026-12-07 night — machine 10-25 % slower that night)** vs capacity at the interactive SLO:
```

**C3 — Table p99 2026-12-06 (L312-318) : préciser que les JSON bruts n'ont pas été conservés.**
Diff proposé après `(same machine); a p99 on 64 requests would be noise...` :
```
Tail latency (p95/p99), measured 2026-12-06 with `scripts/bench.js`, 512 requests per run
(same machine); ...
```
→
```
Tail latency (p95/p99), measured 2026-12-06 with `scripts/bench.js`, 512 requests per run
(same machine; raw JSONs of this run were not kept in the repo — the figures are
documented in docs/EXIGENCES-PERFORMANCE.md §5, dated 2026-12-06, and a fresh re-measure
on the v0.2.3 binary is tracked in
docs/verification-6-axes-2026-12-20/mesures-demandees.md); ...
```

**C4 — Tableau même jour 13/12 (L405-417) : préciser la taille des matrices.**
Le README dit « same `scripts/bench.js` v2 protocol (3 reps, warmup 50, drift ≤ 33.6 ms), 0 rejected » sans dire que les matrices TEI sont plus petites (70/462/130 latences mesurées vs 120/512/180 pour Jing) et que le warmup TEI est intra-run alors que Jing utilise une préchauffe séparée. Diff proposé après « 0 rejected: » :
```
**Same-day comparison (2026-12-13, both re-measured):** same machine, same
`scripts/bench.js` v2 protocol (3 reps, warmup 50, drift ≤ 33.6 ms), 0 rejected:
```
→
```
**Same-day comparison (2026-12-13, both re-measured):** same machine, same
`scripts/bench.js` v2 protocol (3 reps, warmup 50, drift ≤ 33.6 ms), 0 rejected.
Matrix detail: Jing measured 120/512/180 latencies per rep (separate 16c×64
pre-chauffe), TEI 70/462/130 (its 50 warmups inside the run) — same instrument,
different sample sizes, stated for completeness:
```

**C5 (signalé, non bloquant) — deux valeurs voisines sans explication (L307 vs L317).**
« 16 concurrent → ~1.9 s / 8.7 texts/s » (11-30) côtoie « 1.74 s / 9.1 texts/s » (12-06) sans note — c'est la correction A6 de la passe du 08/12, restée non appliquée. Diff proposé (repris tel quel de agent-33) :
```
| 16 concurrent requests × 1 text | ~1.9 s | 8.7 texts/s, **0 rejected** |
```
→
```
| 16 concurrent requests × 1 text | ~1.9 s | 8.7 texts/s, **0 rejected** (2026-11-30; the 2026-12-06 tail-latency run below re-measures 16-concurrent at 9.1 texts/s — run-to-run spread.) |
```

---

## 5. Réserves du vérificateur (transparence)

1. **Pas de re-mesure exécutée par moi** (règle de mission) : cette vérification est purement documentaire. La campagne S1/S2/S3 du jour et l'A/B gelé vs main (jar 1e7b1ee0) sont seedées dans `mesures-demandees.md` ; deux demandes complémentaires y ont été ajoutées (§6) pour re-prouver avec JSON bruts les deux seules tables qui n'en ont pas (11-30, 12-06).
2. **JSON 12-09 encodés UTF-16** (lus par conversion, valeurs extraites avec succès) ; `fastembed-bench.json` a un schéma différent (scénarios nommés) — vérifié via le rapport daté + présence du fichier, pas re-parcouru champ par champ.
3. **La RAM « 128 Go »** figurant dans les en-têtes des rapports de la nuit du 12-07 (agent-14, axe-mémoire, scalabilité) est une **erreur de l'époque**, corrigée depuis : la machine fait 16 Go — preuve brute retrouvée : `tei-meta.json` du 11/12 (`"ramGB": 15.3`). Les rapports de nuit le signalaient eux-mêmes (« valeur du chef d'orchestre, non re-mesurée »).
4. **Le commit affiché dans `T21-frozen-20261219/meta.json`** est `c825665` (HEAD du dépôt, alors sur la branche) alors que l'artefact mesuré est bien le gelé v0.2.3 (`f82be2a4…`) : le champ `gitCommit` des metas reflète HEAD, pas l'artefact — piège de lecture documenté ici pour les prochaines vérifications.
5. **Les 3 échanges de réputation les plus sensibles restent** : (a) l'écart S3 12-09 vs 13-12 non expliqué ; (b) les deux tables sans JSON brut (11-30, 12-06) ; (c) la marge S1 mince vs TEI (+7 % le 11/12) — toute communication doit les dire, ce que le README fait déjà.

---

## 6. Demandes de mesure déposées (append `mesures-demandees.md`)

Voir l'append ajouté dans ce même dossier : re-prouver avec JSON bruts la ligne 64c de la table p99 2026-12-06 et le solo pur ~134 ms de la table 2026-11-30, sur le binaire gelé v0.2.3. (La campagne S1/S2/S3 du jour et l'A/B gelé vs main déjà seedés ne sont pas dupliqués.)

*Rapport écrit par l'agent « perf » (axe 1 — Performance), équipe Champion, 2026-12-20. Sources : JSON bruts lus directement dans `docs/passe-perfection-2026-12-08/data/perf-comparatif/results/`, `docs/passe-excellence-2026-12-10/data/tei/`, `docs/passe-nuit-excellence-2026-12-13/flash/data/`, `docs/passe-code-2026-12-14/flash/data/`, `docs/audit-nuit-2026-12-07/data/`, `docs/passe-jour-2026-12-08/data/`.*

**Note de correction datée 2026-12-21 (GO explicite de Thomas « (a) ») :** la réserve 2 du
§3 (« +7 % (12-09) à +19-29 % (13/12) ») a été corrigée : la paire +7 % date du 11/12
(Jing 09/12 vs TEI 11/12 — le « 12-09 » était une imprécision de date) et la fourchette
13/12 est **22-41 % rep à rep (TEI−Jing)/TEI, dérivée des JSON bruts** — le « +19-29 % »
n'était pas reproductible (m-8 de la contre-revue V4 Pro du 21/12 ; E-2 de celle du 20/12).
Même correction dans `09-rapport-final.md` §4.5.
