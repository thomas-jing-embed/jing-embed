# Lancement Chine — checklist v0.2 (révisée 2026-12-20)

*État au 2026-12-20 : lancement reporté — porte « vérification 6 axes » (décision
Thomas) ; cette checklist sera réexécutée après GO. Les comptes (GitHub d'abord, puis
Gitee, GitCode, HelloGitHub, V2EX…) sont à créer par le maintainer — tout le reste est
prêt ci-dessous.*

## 0. Avant de publier

- [x] Repo public GitHub : `jing-embed` créé le 2026-12-08 ; `main` poussée le 2026-12-09
      (21 h 14, 12 commits) ; tag `v0.2.1` publié le 2026-12-09 (Latest, 12/12 assets
      vérifiés via l'API GitHub le 2026-12-10)
- [x] `LICENSE` AGPL-3.0-only + `THIRD-PARTY-NOTICES.md` + `CONTRIBUTING.md` (2026-12-09),
      README_ZH en tête de repo
- [x] Release v0.2.1 : 3 app-images jpackage (217 Mo) + 3 fat-jars + 6 sommes SHA-256
      = 12 assets (API GitHub, 2026-12-10 — macos-arm64 arrivés le 10/12 02h41 UTC)
- [x] Config Chine documentée en tête de README_ZH : fp32 ModelScope, révision complète
      + SHA-256 épinglés, avertissement « espaces vectoriels distincts » (2026-12-11)
- [~] Variante nginx « exposition » (TLS + auth_basic + real_ip) : config fournie
      (docs/deploy/nginx-expose.conf, 2026-12-11) mais validation CI PAS encore câblée —
      gate maintenue AVANT toute vitrine publique hébergée ; sans objet tant
      qu'aucune vitrine n'est hébergée
- [x] Révisions de modèles figées sur commit SHA : int8 `2b34e84d…` (HF) et fp32
      `e44369c5623cc146f016da906583db4ee0e3488d` (ModelScope, vérifié par API
      2026-12-10) ; SHA-256 des fichiers épinglés dans README_ZH

## 1. Miroirs obligatoires (le geste n°1 « Frère Baleine »)

- [ ] **Gitee** : créer le repo puis importer depuis GitHub (Gitee propose import + miroir auto)
- [ ] **GitCode** (CSDN) : idem
- [ ] **Poids des modèles** : BAAI/bge-m3 est déjà sur ModelScope — rien à héberger ;
      documenter la config `https://modelscope.cn` en tête de README_ZH
      (⚠ l'export int8 est HF-only : la Chine part sur le fp32 officiel ~2,3 Go ;
      l'option int8 via le miroir communautaire hf-mirror.com n'est PAS supportée par
      le binaire — décision 2026-12-14 : refusé, allowlist `huggingface.co` /
      `modelscope.cn` uniquement — donc int8 en Chine continentale exige un VPN
      (documenté au README_ZH) ; le dossier d'upload int8 ModelScope est prêt :
      docs/passe-lancement/dossier-int8-modelscope/)
- [ ] Aucun lien de téléchargement vers un domaine lent/indisponible en Chine continentale

## 2. Soumission HelloGitHub

HelloGitHub = la plateforme de découverte mensuelle des projets open source de qualité.

- [ ] Conditions : repo actif, README clair (EN+ZH), licence, v0.2.0 utilisable
- [ ] Pitch de soumission (une phrase — version honnête, détail dans
      docs/passe-lancement/hellogithub.md) :
  「鲸维 Jing-Embed：面向 DeepSeek / MCP 技术栈的本地 Embedding 服务器——一个二进制、
  零 Python、零 Docker、数据不出本机；原生 MCP + 带认证的 REST；bge-m3 权重走
  ModelScope 镜像；所有性能数字带日期、可复现。」
- [ ] Préparer une démo de 5 min (B站/YouTube) : install → premier démarrage → curl → intégration Cline

## 3. Lancement (le jour J, pas avant)

- [ ] Article **OSCHINA/开源中国** (programme « 源计划 ») : problème (contexte MCP,
      DeepSeek sans API embeddings) puis solution en 5 points, chiffres mesurés
- [ ] Post **V2EX** (« 分享创造 »), titre honnête :
      「给 DeepSeek 用户做了个本地 Embedding 服务：免 VPN，一个文件，数据不出本机」
- [ ] **掘金** : article technique (ONNX Runtime + DJL + Quarkus, pourquoi pas GraalVM en v1)
- [ ] Groupe **WeChat/QQ** de seed users (QR code dans le README_ZH)
- [ ] Répondre à TOUTES les issues/discussions en mandarin les 2 premières semaines —
      c'est 80 % de la recette « Frère Baleine »

## 4. Jamais

- [ ] Jamais de star-farming (anti-pattern documenté sur V2EX, tue la crédibilité)
- [ ] Jamais de promesse de performance non mesurée (« -70 % tokens », « 30 ms »…)
- [ ] Jamais de sortie sans avoir testé la config ModelScope depuis un réseau chinois —
      moyen fixé : issue GitHub « 招募中文测试用户 » (brouillon prêt dans
      docs/passe-lancement/issue-recrutement-testeurs-chinois.md, à poster après GO —
      la règle « aucune publication avant le GO » prime sur « avant la sortie »).
      En attendant ce test : toute mention « 免 VPN » porte la réserve
      « 路径已本地实测打通（2026-12-12），尚未在境内网络实测 »

## Chiffres à communiquer (chaque ligne porte sa date)

| Métrique | Valeur |
|---|---|
| Binaire packagé (JRE embarqué) | 217 Mo |
| Modèle int8 (HF, défaut hors Chine) | 570 Mo, téléchargé une fois |
| Modèle fp32 officiel (ModelScope, Chine) | 2,3 Go |
| Dimensions | 1024 (bge-m3) |
| Sémantique multilingue | cos(fr≈en) = 0.81 vs cos(fr≠pain) = 0.41 |
| Démarrage à froid (modèle en cache) | 8,0-11,7 s (v0.2.3, 2026-12-14) |
| Mémoire au repos (warmup réduit) | 1,24 GB privé (v0.2.3, 2026-12-14) |
| Tests | 125/125 (v0.2.3, 2026-12-15) — 149/149 sur main (2026-12-21) |
