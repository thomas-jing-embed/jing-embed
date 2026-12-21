# 00 — Rapport du lead « passe ciblée » — vitrine · preuve · banc (2026-12-21)

- **Auteur :** lead (fil Champion). **Date :** 2026-12-21 (Europe/Paris).
- **Mandat :** la passe CIBLÉE décidée avec Thomas le 2026-12-21 ~12:15 — 3 chantiers, pas de
  passe perfection globale. La vérification 6 axes et la préparation de communication sont
  ACQUISES (dossiers datés, non refaits ici).
- **Porte de communication :** FERMÉE. Aucune publication, aucun post, aucune issue, aucun mail
  sans GO explicite de Thomas. **Aucun push n'a été fait dans cette passe** (commits locaux
  uniquement, cf. git log) ; le binaire v0.2.3 publié reste INTACT.

---

## 1. ÉTAPE 0 — appropriation des fichiers des sessions ZH/stratégie

| Constat (2026-12-21) | Décision du lead |
|---|---|
| `README_ZH.md` modifié au working tree, dernière écriture **2026-12-11 08:43** ; `docs/LANCEMENT-CHINE.md` et `docs/STRATEGIE.md` : **2026-12-10 23:53/23:54** | Sessions ZH et stratégie **dormantes** depuis 10-11 jours → intégration propre de leur travail, édition directe (mandat Thomas du 21/12) |
| Worktrees `.wk-premiere-experience` (branche `premiere-experience`, dernier commit 2026-12-11 11:41) et `.work-rerank` (branche `fix-rerank-build`) | Dormants, fichiers séparés du working tree principal — non touchés |
| Working tree ZH contenait la phrase interdite « hf-mirror.com … 计划在 v0.2.2 加入 » (décision inverse du 2026-12-14) | **Supprimée par Z2** (grep final : 0 occurrence) ; rien n'est poussé tant qu'elle existe |
| `docs/STRATEGIE.md` (M, +1/−2, session stratégie) | HORS périmètre des 3 chantiers : non touché, non committé, signalé |

Travail ZH conservé : la section « 中国大陆快速配置 » (SHA 40 hex complet + 4 empreintes
`EXPECTED_SHA256`), cohérente avec Z1-Z16.

## 2. Chantier n°1 — VITRINE CHINE : LIVRÉ

- **README_ZH.md** : Z1-Z16 appliquées **16/16** (textes exacts de `04-axe-design.md` §2.2 ;
  traductions fidèles de l'EN à d095d9c pour Z7/Z8/Z9/Z10/Z16). **docs/LANCEMENT-CHINE.md** :
  LC1-LC6 soldées **6/6** (LC1/LC2 déjà soldées au WT, vérifiées).
- 6 déviations D1-D6, toutes documentées dans le rapport `01-vitrine-chine-2026-12-21.md` §6
  (dont D1 : LC5 en « 125/125 (v0.2.3, 2026-12-15) — 149/149 sur main (2026-12-21) », autorisée
  par le lead, sources 09-rapport-final + 01-synthese vérifiées).
- **Contre-revue V4 Pro soldée** (`02-contre-revue-v4pro-2026-12-21.md`) : **GO AVEC RÉSERVES** —
  0 bloquant, 2 majeurs (dans l'invitation GPU, chantier 2), 4 mineurs ; les 2 mineurs du
  chantier 1 (m3 LANCEMENT-CHINE « sans objet pour le 14/12 », m4 « quarkus-mcp-server-http
  2.1 » → 2.1.1) ont été appliqués par le lead et vérifiés par grep.
- Preuves finales : chaînes interdites 0 occurrence (« 计划在 v0.2.2 », « prévue en v0.2.2 »,
  « ALLOW_UNPINNED='true' » en exemple, « MVP 开发中 », roadmap 2027, TEI « 未实测 »,
  « RSS 1.27 GB ») ; 12/12 liens résolus et committés ; porte d'honnêteté tenue
  (« 尚未在境内网络实测 » ×3, rerank « 实验性 », banc « 信号，不是证明 », GPU « 尚未基准测试 »).

## 3. Chantier n°2 — PREUVE ÉLARGIE : LIVRÉ (dossier `docs/passe-preuve-gpu-2026-12-21/`)

- **Protocole GPU revalidé le 2026-12-21** (`01-protocole-gpu-revalide-2026-12-21.md`, remplace
  le 09 du 13/12 en le référençant — l'original historique reste intact) : prix re-vérifiés
  (A5000 Secure 0,27 $/h et 4090 0,89 $/h inchangés ; Vast.ai 4090 spot vide au 21/12 → RunPod
  recommandé), image `nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04` confirmée active sur Docker
  Hub, images custom RunPod confirmées ; adaptations vérifiées au tag v0.2.3 (Maven 3.9 requis,
  Node 24 requis, bench.js identique au tag).
- `02-checklist-thomas-2026-12-21.md` : louer → coller → collecter → **DÉTRUIRE LE POD** (la
  facturation continue à l'arrêt du script) ; comptes et paiement = ceux de Thomas.
- `scripts/` : `gpu-bench.sh` adapté (trap EXIT global, double build CPU/GPU avec `clean`,
  `nvidia-smi` réellement échantillonné, égalité cosinus seuil 1e-5 intégrée) + `collect-corpus.mjs`
  (corpus-60.json est ignoré par git → 60 textes embarqués) + `CHANGES.md` (11 modifications justifiées).
- `03-invitation-reproduction-2026-12-21.md` : issue EN + traduction ZH + sections README EN/ZH
  invitant un tiers à re-mesurer avec `scripts/bench.js` — brouillons datés, bannière
  « ⛔ NE RIEN PUBLIER sans GO explicite de Thomas ».
- **Contre-revue V4 Pro** : corrections M1 (SHA 40 hex dans la ZH), M2 (bench.js rapporte
  `maxDriftMs`, il ne re-mesure pas), m1 (référence « §6 CPU sequence » → GPU pod), m2 (flags
  JVM complets) appliquées par le lead et vérifiées par grep (0 chaîne fautive restante).
- **Budget : 2-4 h d'A5000 = 0,54-1,08 $ ; même 24 h = 6,48 $ — largement sous 10-40 €.**
- Rappel tenu partout : **le GPU n'a JAMAIS été mesuré → zéro promesse de performance GPU.**

## 4. Chantier n°3 — BANC SOLDÉ : DÉCISIONS DATÉES DE THOMAS

Décisions recueillies le **2026-12-21 ~18:45** (consignées dans
`docs/passe-qualite-hybride-2026-12/09-rejugement-paires-2026-12-21.md` §9, verbatim) :

| Paire | Décision de Thomas | Conséquence |
|---|---|---|
| **16** (salaire d'essai) | « Je valide : le doc 46 répond à la requête » | **Conservée**, label 46 confirmé |
| **24** (chengyu) | « Je maintiens 71 → retirer la paire 24 » | **Retirée** |
| **14** (congés) | Non tranchée | **Retrait PAR DÉFAUT**, révocable jusqu'à la remise finale (variante 25 groupes préparée) |

- **Banc soldé par défaut : 24 groupes ZH + 5 FR = 29 groupes jugés** — int8 et fp32 :
  dense **22/24** (échecs 10, 16) · RRF k=60 **24/24** · rerank **22/24** (échecs 10, 16) ;
  bloc FR 5/5. Recalcul par arithmétique seule depuis les JSON bruts du 19/12 (aucune re-mesure,
  aucun serveur) — `data/2026-12-21-banc-solde.json` (décisions verbatim + groupes soldés +
  agrégats des deux variantes).
- La décision par paire **prime** sur `data/banc-zh-23-groupes.json` (qui retirait 14/16/24
  d'un bloc) — énoncé dans 09 §9 et dans le champ `regle` du JSON.
- **Docs mis à jour** (variante par défaut, textes préparés dans `10-mise-a-jour-post-decision-2026-12-21.md`
  puis appliqués par le lead, vérifiés par grep : 0 ancien chiffre restant) : README.md (roadmap
  hybride), README_ZH.md (roadmap 混合检索质量), `docs/recette-hybride.md` §7 + pied de date,
  `01-synthese-communication.md` (EN §2 + RESERVES 2, ZH §2 + 保留意见 2, traçabilité).
- Variante alternative (si Thomas réintègre la paire 14 « le doc 40 répond ») : 25 groupes —
  dense 22/25 · RRF 25/25 · rerank 22/25 — textes prêts dans 10-*.md §2-§4.
- Porte d'honnêteté maintenue : « signal, pas preuve » ; les 2 gains RRF restants sont des
  égalités parfaites départagées par id ; le rerank reste EXPÉRIMENTAL (il dégrade).

## 5. État git à la remise

- `main` = d095d9c == origin/main avant cette passe ; **commits locaux** de la passe ciblée
  (vitrine ; preuve GPU ; banc soldé + docs ; rapports datés) — **aucun push** : fusion/push
  uniquement sur GO explicite de Thomas.
- Non committés volontairement : `docs/STRATEGIE.md` (M préexistant, session stratégie) ;
  fichiers untracked d'autres sessions (`.gh-tmp/`, `.work-rerank/`,
  `docs/L-ASCENSION-JING-EMBED.docx` + `build_ascension_docx.py`, `docs/cursus/`,
  `docs/formation-maths/`, `fix-workspace-default.ps1`, messages d'ouverture de discussions
  08/06/13 non committés).
- Binaire v0.2.3 publié : INTACT (aucun fichier de `src/` ni de build touché ; les correctifs
  de main vivent dans la PROCHAINE release).

## 6. Remise à Thomas — demandes de GO

1. **GO fusion/push** des commits locaux (vitrine Chine + dossier preuve GPU + banc soldé +
   rapports) vers origin/main.
2. **Paire 14** (facultatif, sans urgence) : « le doc 40 répond » → réintégration (variante 25
   groupes, textes prêts) ; sinon elle reste retirée par défaut.
3. **Porte de communication** : reste fermée jusqu'à un GO explicite — la passe ciblée ne
   publie rien d'elle-même (les textes d'invitation et d'annonce sont des brouillons prêts).

*Rapport du lead — passe ciblée 2026-12-21. Tous les faits ci-dessus portent date + source ;
les rapports détaillés : `01-vitrine-chine-2026-12-21.md`, `02-contre-revue-v4pro-2026-12-21.md`,
`docs/passe-preuve-gpu-2026-12-21/`, `docs/passe-qualite-hybride-2026-12/09-…` et `10-…`.*

## 7. Suite — remise finale (2026-12-21 ~19:00)

- **GO fusion/push ACCORDÉ par Thomas** (~19:00) : les commits de la passe ciblée ont été
  POUSSÉS vers origin/main (0c97ae2 vitrine · 79f02f4 preuve GPU · 3e863c5 banc soldé ·
  1edbc72 rapports + commit de réintégration de la paire 14).
- **Paire 14 TRANCHÉE** : « Je valide : le doc 40 répond à la requête » → paire RÉINTÉGRÉE,
  label 40 confirmé. **Banc soldé FINAL : 25 groupes ZH + 5 FR = 30 jugés** — dense 22/25 ·
  RRF k=60 25/25 · rerank 22/25 (int8 et fp32) ; docs mis à jour dans la variante 25 groupes ;
  `09-rejugement-paires-2026-12-21.md` §10 et `data/2026-12-21-banc-solde.json` actualisés.
- **Porte de communication : reste FERMÉE** (choix de Thomas) — les brouillons d'annonce et
  d'invitation restent prêts, rien n'est publié. Le dossier de campagne GPU attend l'accord de
  dépense de Thomas (ses comptes, son paiement).
