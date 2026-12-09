# Lancement Chine — checklist v0.2 (révisée 2026-12-07)

*À exécuter une fois la v0.2 gelée (build vert + smoke test validé). **Jour J fixé avec
l'utilisateur le 2026-12-08 : lundi 2026-12-14.** Les comptes (GitHub d'abord, puis Gitee,
GitCode, HelloGitHub, V2EX…) sont à créer par le maintainer — tout le reste est prêt
ci-dessous. Ne pas publier avant la v0.2 stable.*

## 0. Avant de publier

- [x] Repo public GitHub : `jing-embed` créé le 2026-12-08 ; `main` poussée le 2026-12-09
      (21 h 14, 12 commits) — reste : re-taguer `v0.2.0` après le commit licence + release
- [x] `LICENSE` AGPL-3.0-only + `THIRD-PARTY-NOTICES.md` + `CONTRIBUTING.md` (2026-12-09),
      README_ZH en tête de repo
- [ ] Release v0.2.0 : jar + app-image jpackage (217 Mo) + sommes de contrôle SHA-256
- [ ] Config Chine documentée en tête de README_ZH (miroir ModelScope, BAAI/bge-m3 fp32)
- [ ] Variante nginx « exposition » (TLS + auth_basic + real_ip) livrée et testée en CI
      AVANT toute vitrine publique (STRATEGIE §6 — gate bloquant)
- [ ] Révisions de modèles figées sur commit SHA (plus de tags main/master mouvants —
      une mise à jour amont casserait tous les démarrages)

## 1. Miroirs obligatoires (le geste n°1 « Frère Baleine »)

- [ ] **Gitee** : créer le repo puis importer depuis GitHub (Gitee propose import + miroir auto)
- [ ] **GitCode** (CSDN) : idem
- [ ] **Poids des modèles** : BAAI/bge-m3 est déjà sur ModelScope — rien à héberger ;
      documenter la config `https://modelscope.cn` en tête de README_ZH
      (⚠ l'export int8 est HF-only : la Chine part sur le fp32 officiel ~2,3 Go)
- [ ] Aucun lien de téléchargement vers un domaine lent/indisponible en Chine continentale

## 2. Soumission HelloGitHub

HelloGitHub = la plateforme de découverte mensuelle des projets open source de qualité.

- [ ] Conditions : repo actif, README clair (EN+ZH), licence, v0.2.0 utilisable
- [ ] Pitch de soumission (une phrase) :
  「鲸维 Jing-Embed：面向 DeepSeek 技术栈的本地 Embedding 服务器，单个可执行文件，
  零 Python、零 Docker、数据不出本机，MCP + OpenAI 兼容接口。」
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
      à défaut de testeur en Chine : recruter un bêta-testeur chinois AVANT la sortie
      (moyen à fixer — comptes WeChat/QQ du maintainer ou contact via issue)

## Chiffres à communiquer (chaque ligne porte sa date)

| Métrique | Valeur |
|---|---|
| Binaire packagé (JRE embarqué) | 217 Mo |
| Modèle int8 (HF, défaut hors Chine) | 570 Mo, téléchargé une fois |
| Modèle fp32 officiel (ModelScope, Chine) | 2,3 Go |
| Dimensions | 1024 (bge-m3) |
| Sémantique multilingue | cos(fr≈en) = 0.81 vs cos(fr≠pain) = 0.41 |
| Tests | 48/48 (2026-12-08 — REST, batch, vecteurs, config, downloader, provider, jeton, MCP) |
