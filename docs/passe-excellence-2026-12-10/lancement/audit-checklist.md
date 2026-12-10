# Audit de la checklist LANCEMENT-CHINE.md — état réel au 2026-12-10

*Audit produit le 2026-12-10 pour le lancement du 2026-12-14. La checklist
`docs/LANCEMENT-CHINE.md` (v0.2, révisée 2026-12-07) est recopiée case par case,
avec pour chaque case : **FAIT** (preuve datée) / **À FAIRE** (qui : Thomas ou
lead, et quand) / **NON APPLICABLE** (pourquoi). Les trois cases signalées par le
lead sont traitées en priorité (§A, §B, §C). Vérifications web faites le
2026-12-10 via API/fetch ; chaque fait externe porte son URL et sa date de
consultation.*

---

## A. Case devenue fausse : « Release v0.2.0 : jar + app-image + sommes SHA-256 »

**État réel : FAIT — 12/12 assets, vérifié par API le 2026-12-10.**

- `GET https://api.github.com/repos/thomas-jing-embed/jing-embed/releases`
  (consulté 2026-12-10) : la release **v0.2.0** porte bien **12 assets** =
  6 archives (3 app-images jpackage + 3 fat-jar) + 6 fichiers `.sha256`.
  Assets publiés le 2026-12-09 entre 06:39 et 06:41 UTC.
- La release **v0.2.1** (Latest, publiée le 2026-12-09 22:47 UTC) porte elle
  aussi **12/12 assets** : les 4 assets macOS-arm64 manquants cette nuit sont
  arrivés le 2026-12-10 à 02:41 UTC (jambe macOS relancée par le lead).
- Les notes v0.2.1 annoncent « 12 files » — désormais conforme à la réalité.
- ⚠ Reste un rituel, pas une corvée : **avant chaque post du 14/12, re-vérifier
  12/12 via l'URL Releases** (le piège « jambe macOS annulée par saturation des
  runners » est consigné en mémoire projet).

## B. Case : « Révisions de modèles figées sur commit SHA »

**État réel : FAIT (vérifié 2026-12-08, re-contrôlé 2026-12-10).**

- `src/main/resources/application.properties` (lu 2026-12-10) fige les
  révisions : `BAAI/bge-m3` sur HF → `5617a9f61b028005a4858fdac845db406aefb181` ;
  sur ModelScope → `e44369c5` ; int8 par défaut → SHA épinglé (README :
  « pinned commit SHA, HF API 2026-12-08 »).
- Renforcé par le double verrou SHA-256 des fichiers de modèle (fail-closed).
- Plus aucun tag `main`/`master` mouvant en production.

## C. Case : « Variante nginx “exposition” (TLS + auth_basic + real_ip) livrée et testée en CI »

**État réel : NON LIVRÉE (vérifié 2026-12-10).**

- `docs/deploy/` contient : `nginx.conf` (proxy de proximité/intranet, port 80,
  `auth_basic` en commentaire OPTIONNEL, pas de TLS, pas de `real_ip`),
  `nginx.fleet.conf` (flotte), `jing-embed.service`, `Dockerfile`.
- Grep de `.github/` : aucune occurrence `exposition|real_ip|auth_basic` →
  aucune variante ni aucun test CI dédié à l'exposition publique.

**Est-ce que ça bloque le lancement du 14/12 ? Argumentation, la décision
revient au lead :**

1. **Ce que la gate de STRATEGIE §6 dit réellement** : la variante exposition
   est exigée « AVANT toute vitrine publique » — c'est une condition posée sur
   *l'hébergement d'un service public* (Palier 0 : « toute vitrine publique
   exige d'abord la variante exposition, livrée et testée en CI — jamais de
   textes d'embeddings en clair sur Internet »).
2. **Ce que le lancement du 14/12 est** : distribution (releases GitHub +
   miroirs Gitee/GitCode) + publications (HelloGitHub, OSCHINA, V2EX, 掘金) +
   issue mcpproxy-go + démo **vidéo** (B站/YouTube). Aucun de ces canaux
   n'expose un endpoint public Jing-Embed. Le plan jour J n'inclut **aucune
   vitrine publique hébergée**.
3. **Conséquence logique** : au sens strict, la gate ne se déclenche pas pour
   le 14/12 tel que planifié → **la variante n'est PAS bloquante pour ce
   lancement**. Elle le **deviendrait** si le lead décidait d'héberger une
   démo publique en direct (VPS HK/Singapour) — auquel cas elle doit être
   livrée + testée en CI AVANT, sans exception.
4. **Recommandation (ne tranche pas à la place du lead)** : maintenir le 14/12
   en « distribution + posts » uniquement, démo = vidéo, aucune URL publique de
   service. La variante exposition reste un livrable D2 (post-lancement),
   priorité faible tant qu'aucune vitrine n'est décidée. Si le lead veut une
   vitrine, ce livrable remonte en priorité bloquante.

---

## 0. Avant de publier — recopie case par case

- [x] **Repo public GitHub `jing-embed` créé le 2026-12-08, main poussée le
      2026-12-09 (21h14, 12 commits)** → **FAIT.** Re-vérifié par API le
      2026-12-10 : repo public, branche par défaut `main`, `pushed_at`
      2026-12-10T02:03:12Z, licence détectée `agpl-3.0`, langage Java.
      Le re-tag v0.2.0 après le commit licence est fait (release v0.2.0
      publiée 2026-12-09, 12/12 — voir §A).
- [x] **LICENSE AGPL-3.0-only + THIRD-PARTY-NOTICES.md + CONTRIBUTING.md
      (2026-12-09), README_ZH en tête de repo** → **FAIT.** Licence appliquée
      le 2026-12-09 (commit 9f81c85), confirmée par API GitHub 2026-12-10
      (`license.spdx_id = AGPL-3.0`). Contact double licence :
      thomas.jingembed@proton.me (README EN/ZH).
- [x] **Release v0.2.0 : jar + app-image jpackage (217 Mo) + SHA-256** →
      **FAIT** — voir §A. Les notes v0.2.0 précisent « 12 files » et la licence
      « AGPL-3.0-only (since v0.2.1) ».
- [x] **Config Chine documentée en tête de README_ZH (miroir ModelScope,
      BAAI/bge-m3 fp32)** → **FAIT** (à défaut d'être littéralement « en tête » :
      README_ZH documente le chemin chinois en §配置, §示例 (commandes
      PowerShell/bash complètes) et §首次启动 (tableau des temps de
      téléchargement, « 中国大陆、免 VPN »). Visible dès le début du README via
      la note sous le statut et l'encadré §配置. Acceptable en l'état.
- [ ] **Variante nginx « exposition » livrée et testée en CI** → **NON LIVRÉE,
      NON BLOQUANTE pour le 14/12** — argumentation complète au §C. Décision :
      lead.
- [x] **Révisions de modèles figées sur commit SHA** → **FAIT** — voir §B.

## 1. Miroirs obligatoires — recopie case par case

- [ ] **Gitee : créer le repo puis importer depuis GitHub (import + miroir
      auto)** → **À FAIRE — Thomas, avant le 2026-12-11 au soir.**
      Pas-à-pas numéroté dans `procedures-miroirs.md` (import + miroir Pull
      automatique ; docs officielles datées du 2026-12-10).
- [ ] **GitCode (CSDN) : idem** → **À FAIRE — Thomas, avant le 2026-12-11 au
      soir.** Pas-à-pas dans `procedures-miroirs.md`.
- [x] **Poids des modèles : BAAI/bge-m3 déjà sur ModelScope — rien à héberger ;
      documenter `https://modelscope.cn` en tête de README_ZH** → **FAIT.**
      Re-vérifié par API ModelScope le 2026-12-10 :
      `GET https://modelscope.cn/api/v1/models/BAAI/bge-m3` → modèle en ligne
      (`IsOnline:1`, `IsPublished:1`), licence MIT, 3 599 972 téléchargements,
      bibliothèques `sentence-transformers`, `onnx`, `pytorch`, organisation
      BAAI (北京智源人工智能研究院). La config ModelScope est documentée dans
      README_ZH (§配置/§示例). L'export int8 reste HF-only → la Chine part bien
      sur le fp32 officiel ~2,3 Go via ModelScope.
- [ ] **Aucun lien de téléchargement vers un domaine lent/indisponible en Chine
      continentale** → **FAIT sous condition.** Les README ne lient que GitHub
      (releases), HuggingFace et ModelScope ; la phrase « Mirrors of the
      binary: Gitee / GitCode » (README EN/ZH §First start) ne devient vraie
      qu'une fois les miroirs créés (§1.1-1.2) et les binaires déposés dessus
      (étape manuelle — voir `procedures-miroirs.md` §« ce qui n'est PAS
      automatisé »). À re-vérifier par le lead après création des miroirs.

## 2. Soumission HelloGitHub — recopie case par case

- [x] **Conditions : repo actif, README clair (EN+ZH), licence, v0.2.0
      utilisable** → **FAIT** au 2026-12-10 : repo poussé le 2026-12-10 (actif),
      README EN + README_ZH en tête, AGPL-3.0, v0.2.0 publiée 12/12 (+ v0.2.1
      Latest). Critères HelloGitHub actuels re-vérifiés le 2026-12-10
      (cf. `soumission-hellogithub.md`).
- [x] **Pitch de soumission (une phrase)** → **PRÊT.** Brouillon complet et
      enrichi des chiffres datés dans `soumission-hellogithub.md` (formats
      issue GitHub `submit-cn.yaml` ET formulaire web Tally, vérifiés le
      2026-12-10).
- [ ] **Démo de 5 min (B站/YouTube)** → **À FAIRE — Thomas, enregistrement
      conseillé avant le 2026-12-13 au soir** (le formulaire HelloGitHub
      accepte une capture/vidéo en option). Script complet seconde par seconde
      dans `demo-5min.md`.

## 3. Lancement (le jour J) — recopie case par case

- [ ] **Article OSCHINA/开源中国 (programme « 源计划 »)** → **À FAIRE le
      2026-12-14.** Plan détaillé + brouillon ZH dans `article-oschina.md`.
      ⚠ Précision vérifiée le 2026-12-10 : OSCHINA distingue le **源创计划**
      (auteurs d'articles, condition « 10 articles originaux publiés en 2020 »
      — NON accessible à un nouvel auteur ;
      https://www.oschina.net/sharing-plan/apply) du **源计划** (vitrine de
      projets open source, dont une page ancienne liste « Star+Watch ≥ 10 »
      comme condition de présentation). Conséquence : le 14/12 = publier
      l'article sur le blog OSCHINA (my.oschina.net) + déposer le projet via
      « 投递资讯/软件 » ; la mise en avant 源计划 se re-tentera sur signaux
      réels (étoiles/issues). Critères à re-vérifier le jour J.
- [ ] **Post V2EX (分享创造), titre honnête** → **À FAIRE le 2026-12-14 SI le
      compte est éligible ; sinon report ~mi-janvier (plan B, ne PAS poster en
      推广).** Brouillon ZH + règles de conduite dans `post-v2ex.md`. Contrainte
      vérifiée le 2026-12-10 : 分享创造 exige ~30 jours d'ancienneté de compte
      (thread t/1175853) et la 实名认证 (téléphone) pour poster des liens
      (t/788544) → un compte créé aujourd'hui ne peut PAS poster le 14/12.
      Le compte doit être créé AU PLUS TÔT (actions-thomas.md).
- [ ] **掘金 : article technique** → **À FAIRE le 2026-12-14** (plan existant :
      `docs/passe-jour-2026-12-08/agent-30-acquisition.md` §5.2 — titre
      proposé « 用 Quarkus + ONNX Runtime 写一个单文件 MCP Embedding 服务器 » ;
      à rédiger le 13/12 sur la même base de chiffres datés que
      `article-oschina.md`).
- [ ] **Groupe WeChat/QQ de seed users (QR code dans le README_ZH)** →
      **À FAIRE — décision Thomas avant le 2026-12-12** : publier ou non un QR
      (conséquence : un compte WeChat/QQ personnel exposé publiquement ;
      placeholders A-REMPLACER). Sans QR, ne rien promettre sur le canal
      WeChat/QQ dans les posts.
- [ ] **Répondre à TOUTES les issues/discussions en mandarin les 2 premières
      semaines** → **À FAIRE — Thomas + lead, du 2026-12-14 au 2026-12-28, sous
      24-48 h.** Réponses types mandarin prêtes (`contenu-lancement-zh.md` §4,
      FAQ — ⚠ y corriger la licence : Apache-2.0 → AGPL-3.0-only avant
      réutilisation).

## 4. Jamais — recopie case par case

- [x] **Jamais de star-farming** → **GARDE-FOU maintenu.** Preuves datées
  ajoutées le 2026-12-10 (V2EX) : le shilling vaut des pénalités de compte
  (t/1179984 : −8 降权, renvoi vers /go/promotions par Livid) et des bots qui
  « étoilent » un repo sont parfois des pièges à signalement massif
  (t/1175212). Interdiction absolue de solliciter des étoiles dans tout texte
  public.
- [x] **Jamais de promesse de performance non mesurée** → **GARDE-FOU
  maintenu.** Liste blanche des chiffres autorisés en fin de fichier (chaque
  chiffre daté + machine). Toute phrase « le plus rapide » est interdite
  (formulation honnête : « le plus rapide des serveurs MESURÉS sur cette
  machine à cette date ; TEI non mesuré »).
- [ ] **Jamais de sortie sans avoir testé la config ModelScope depuis un réseau
      chinois — à défaut : bêta-testeur chinois AVANT la sortie** →
      **À FAIRE — Thomas, avant le 2026-12-12.** Action détaillée dans
      `actions-thomas.md` (§9). Si aucun test : appliquer la formulation de
      repli « 国内可用（尚未在境内网络实测，欢迎反馈） » au lieu de « 免 VPN »
      dans les posts (le post V2EX le prévoit déjà).

---

## Chiffres à communiquer — table de la checklist, mise à jour 2026-12-10

Chaque ligne porte sa date ; aucune valeur inventée (sources : README EN/ZH et
notes de release, mesures datées).

| Métrique | Valeur | Source / date |
|---|---|---|
| Binaire packagé (JRE embarqué) | 217 Mo (217,5 MiB / 228 MB mesurés) | README §First start, mesuré 2026-12-07 |
| Modèle int8 (HF, défaut hors Chine) | ~570 Mo (cache complet 592 Mo mesuré), téléchargé une fois | README, 2026-12-07 |
| Modèle fp32 officiel (ModelScope, Chine) | ~2,3 Go (2,29 Go mesuré) | README, 2026-12-07 ; présence ModelScope re-vérifiée 2026-12-10 (API) |
| Dimensions | 1024 (bge-m3) | README |
| Sémantique multilingue | cos(fr≈en) = 0.81 vs cos(fr≠pain) = 0.41 | banc d'évaluation 2026-11, table LANCEMENT-CHINE |
| Solo p50 (28-29 tokens, int8, CPU) | ~134 ms (~6,8 textes/s) | 2026-11-30, AMD Ryzen 5 7520U / 16 Go |
| Plafond boucle fermée | ~9,3-9,4 textes/s (64 conc., 0 rejet) | 2026-11-30 / 2026-12-06 |
| Capacité open-loop mono-flux | ~5,3 textes/s (fp32 : 4,4) ; genou 9,5-10 req/s | nuit 2026-12-07, 3 répétitions |
| Comparative 3 scénarios × 3 répétitions | Jing 174-179 ms (S1) / Ollama 273-280 / fastembed 383-901 / torch fp32 14-30 s ; **TEI non mesuré** | 2026-12-09, même machine, même protocole |
| Tests | 48/48 (2026-12-08) → **85/85 (v0.2.1, 2026-12-09)** | notes de release v0.2.1 |
| Pire cas mémoire | 4,43 Go commit privé (64 × 16 384 chars, 64 conc.) → file bornée en caractères par défaut | 2026-12-07 |
| Licence | AGPL-3.0-only (+ double licence commerciale sur demande) | appliquée 2026-12-09, API GitHub 2026-12-10 |

⚠ **Chiffres interdits en public** : aucun « plus rapide du monde » ; aucune
mention « sparse/ColBERT servis » (3 sorties existent dans le MOTEUR, seul le
dense est servi en API aujourd'hui) ; aucun chiffre GPU ; aucun « 免 VPN »
sans test depuis un réseau chinois (ou formulation de repli).

## Synthèse de l'audit

- **Rien de technique ne bloque le 14/12** : releases 12/12, licence, révisions
  figées, tests 85/85, README_ZH, ModelScope confirmé.
- **Tout le reste est humain et daté** : comptes (Gitee, GitCode, V2EX, …),
  décision QR WeChat/QQ, bêta-testeur chinois, démo vidéo, carte GitHub
  (description + topics — vides aujourd'hui, vérifié par API 2026-12-10).
  Liste numérotée avec délais dans `actions-thomas.md`.
- **1 case NON LIVRÉE mais non bloquante** (nginx exposition, §C) — décision
  lead.
- **1 case à surveiller le matin du 14/12** : releases toujours 12/12 + badge
  Latest sur v0.2.1.
