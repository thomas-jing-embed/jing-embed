# Axe Fonctionnel / Stratégie — pitch TEI, HelloGitHub figé, VPS Chine, date (session Pro)

**Rédigé par :** lead (session V4 PRO, ANALYSE/TEXTE). **Date :** 2026-12-13 (nuit du 12 au 13).
**Méthode :** lecture seule des matériaux existants (fichiers d'autres sessions NON modifiés :
`docs/passe-lancement/*`, `docs/STRATEGIE.md`, `docs/passe-excellence-2026-12-10/lancement/*`)
+ rédaction des brouillons dans `pro/`. **Livrables :** `pitch-v2-en.md`, `pitch-v2-zh.md`,
`soumission-hellogithub-finale.md`, `pack-vps-chine.md` + `test-vps-chine.sh`,
`question-date-14-12.md`.

---

## 1. Pitch EN/ZH — intégration du résultat TEI daté 2026-12-11

**Constat** : tous les textes du jour J dataient d'avant la mesure TEI — `pitch-honnete.md`
(12-10) dit encore « TEI remains unmeasured », les deux brouillons HelloGitHub disent
« TEI 未实测 ». **Le pitch v2 corrige ça et plus** :

1. **TEI intégré avec ses réserves, exactement comme le rapport l'exige** : « S1 186-202 ms,
   S2 4,1-4,9 t/s, S3 6,8 s — réserves incluses » (plan §3 Axe 5). Les réserves publiées :
   jours différents (12-09 vs 12-11, même machine/protocole), TEI en Docker/WSL2 (sa seule
   voie Windows), fp32 ~2,3 Go vs int8 ~570 Mo, batch ORT 8 vs 64, RSS ~9,8 GiB vs ~1,24 Go.
   L'écart S1 ≈ +7 % est **écrit tel quel** (« the gap is honestly small » / « 差距很小，
   如实说明 ») — pas de maquillage.
2. **Formulation autorisée exacte** (EN et ZH, identiques en fait) : « on this machine, at
   these dates, fastest of the 5 measured servers on all three scenarios — not 'fastest in
   the world' ». La phrase remplace le vieux « fastest of the 4 » partout.
3. **Mise à jour v0.2.2** : les règles « jamais '3 sorties servies' » des vieux textes sont
   DÉPASSÉES par le tag de cette nuit — le pitch v2 encode la nouvelle règle : après la
   publication de v0.2.2, « serves dense + sparse + ColBERT (encoding_format) » est
   autorisé À CONDITION d'accoler les deux réserves (latence des têtes non mesurée ;
   qualité hybride non benchmarkée). Avant publication : l'ancien cadrage s'applique.
4. **Roadmap recalée** (v0.2.2 au lancement ; v0.3.1 mesures ; qualité 2027-01/02 ;
   ModelScope 3 têtes ; GPU) — cibles, jamais promesses.

## 2. Soumission HelloGitHub — version figée

Deux brouillons existaient (`passe-excellence/lancement/soumission-hellogithub.md` 12-10 et
`passe-lancement/hellogithub.md` 12-08). **Choix : le 12-10 comme base** (template officiel
`submit-cn.yaml` vérifié, champs exacts, pitch ZH complet). **Corrections appliquées dans la
version figée** (`soumission-hellogithub-finale.md`) :
- « TEI 未实测 » → tableau TEI daté (12-09/12-11) avec les réserves ;
- 85/85 → **98/98 (v0.2.2)** ; outils MCP 2 → **5** (dont rerank) ; encoding_format mentionné
  dans la description (champ 32-256 chars : version ≈ 235 chars, dans la limite) ;
- mentions **Gitee/GitCode retirées** (miroirs inexistants ; plan du 13/12 : le lancement
  n'en dépend pas) — remplacées par le fait daté « ModelScope 全链路本地走通 2026-12-12 » +
  réserve réseau ;
- réserves « latence non mesurée » intégrées aux 亮点 (n°4) — la faille n°1 consignée
  (« ne jamais laisser dire plus ») reste respectée ;
- instructions d'envoi : lundi 14/12 APRÈS la pré-vérification release, **un seul canal**,
  jamais les deux ; réponses mandarin sobres.

## 3. Pack VPS Chine (option A) — prêt pour dimanche avec Thomas

`pack-vps-chine.md` (guide Alibaba Cloud pas-à-pas : instance pay-as-you-go cn-shanghai/
cn-hangzhou, 2 vCPU/8 GB, Ubuntu, groupe de sécurité SSH-only depuis l'IP de Thomas, 8848
jamais ouvert, destruction = 释放 pas arrêt) + `test-vps-chine.sh` (script unique :
JDK 21 → dézip → config Chine exacte du README_ZH — revision 40-hex + 4 SHA-256 PUBLICS —
→ attente ready ≤ 45 min → une embedding chronométrée → rapport daté). Points clés :
- **Aucun secret dans le script** (les SHA sont des empreintes publiques du repo) ; pas de
  token (loopback) ; pas d'ICP (aucun service public hébergé — simple test).
- **Ce que le résultat change** : la réserve « 尚未在境内网络实测 » devient un fait daté
  (débit ModelScope réel, startup, une embedding) — ou reste telle quelle si échec, publié
  tel quel. **Le résultat n'est PAS un benchmark** (1 appel, pas 3 reps/warmup 50) — le
  script le rappelle dans son rapport, et aucun texte n'en tirera de chiffre de perf.
- **Non bloquant pour le 14/12** (formulation de repli déjà partout).

## 4. Rappel monétisation (garde-fou STRATEGIE §7)

Aucune décision de monétisation cette nuit ni au lancement : « zéro revenu prévu —
Jing-Embed est un actif de réputation ; 'pas de facture' est une posture produit, pas une
stratégie de pérennité ; options futures = support/entreprise, à re-décider uniquement sur
signaux réels » (STRATEGIE §7, ajoutée 2026-12-07). **Signaux à surveiller** (téléchargements,
issues, WeChat — jamais d'étoiles). Le seul contact commercial public reste la double
licence AGPL (thomas.jingembed@proton.me) — déjà en place depuis v0.2.1.

## 5. Question de date — préparée avec critères objectifs

`question-date-14-12.md` : 6 critères binaires vérifiables (C1 tag+CI verte, C2 12/12
assets+Latest, C3 zéro P1/P2 sécurité, C4 textes prêts, C5 About+note macOS, C6 rapports
Flash contre-lus) ; liste explicite de ce qui NE bloque PAS (VPS Chine, miroirs, vidéo,
V2EX, upload int8, latence/qualité non mesurées — publiées comme limites) ; arbre de
décision (tout vert → 14/12 ; C1/C2 en échec → nouvelle date FERME avec cause ; P3 → backlog ;
C5 seul manquant → 14/12 mais premier post après les clics) ; garde-fous anti-dérive (jamais
de report sans date ferme + cause + critère failli). La décision du matin sera consignée
dans `decisions-pour-thomas-2026-12-13.md` par le lead.

---

## Fichiers produits (pro/)

| Fichier | Rôle |
|---|---|
| `pitch-v2-en.md` / `pitch-v2-zh.md` | Pitch jour J avec TEI daté + règles « 3 sorties » mises à jour |
| `soumission-hellogithub-finale.md` | Version à coller lundi (canal unique, pré-vérifs) |
| `pack-vps-chine.md` + `test-vps-chine.sh` | Option A : guide + script unique pour dimanche |
| `question-date-14-12.md` | Critères objectifs de la décision de date |

*Agent fonctionnel/stratégie — session Pro, 2026-12-13. Aucun fichier d'une autre session
modifié ; tous les brouillons vivent dans pro/ et seront intégrés par le lead au matin.*
