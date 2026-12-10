# Actions de Thomas AVANT le 2026-12-14 — liste numérotée avec délais

*Rédigé le 2026-12-10. Chaque action : pourquoi, lien exact, temps estimé,
date limite conseillée. Règle générale : e-mail dédié
`thomas.jingembed@proton.me`, mots de passe en Proton Pass + copie papier,
identité publique « Thomas Jing » (jamais le nom réel), aucun compte lié à
l'identité professionnelle. Les actions 1-4 sont les plus urgentes (mécanique
de plateforme, chaque jour compte).*

| # | Action | Pourquoi | Lien exact | Temps | Date limite |
|---|---|---|---|---|---|
| 1 | **Créer le compte Gitee** et importer le repo + activer le miroir auto | Geste n°1 « Frère Baleine » : la distribution Chine sans Gitee est amputée ; l'import prend quelques minutes mais le miroir doit être en place avant les posts | https://gitee.com (procédure : `procedures-miroirs.md` §1) | ~30 min | **2026-12-11 au soir** |
| 2 | **Créer le compte GitCode (CSDN)** et importer le repo + miroir Pull | Même raison, second réseau (CSDN) | https://gitcode.com (procédure : `procedures-miroirs.md` §2) | ~30 min | **2026-12-11 au soir** |
| 3 | **Créer le compte V2EX + vérifier le téléphone (实名认证) MAINTENANT** | La règle ~30 jours d'ancienneté pour 分享创造 rend le post du 14/12 mécaniquement impossible si le compte n'existe pas déjà ; sans téléphone vérifié, aucun lien ne peut être posté (t/1175853, t/788544 — vérifiés 2026-12-10). Chaque jour de retard = report du post | https://www.v2ex.com/signup | 10 min + participer honnêtement à 2-3 discussions techniques d'ici le 14/12 (30 min au total) | **2026-12-10 ou 11** (compte) ; le post, lui, partira dès l'éligibilité (~mi-janvier, plan B `post-v2ex.md` §4.4) |
| 4 | **Remplir la carte du repo GitHub : description + topics** | Vérifié par API le 2026-12-10 : `description = null`, `topics = []`. Les cartes vides nuisent à la découverte (HelloGitHub, OSCHINA, moteurs) | https://github.com/thomas-jing-embed/jing-embed → roue Settings (About) — description EN : « Local embedding server for the DeepSeek stack — one binary, native MCP, zero Python/Docker (bge-m3, AGPL-3.0). » ; topics : `embeddings` `mcp` `rag` `deepseek` `bge-m3` `java` `quarkus` `onnx` | 5 min | **2026-12-11** |
| 5 | **Créer le compte HelloGitHub** (ou vérifier que le compte GitHub suffit pour le canal issue) | La soumission par issue GitHub (canal recommandé) ne demande QUE le compte GitHub existant ; le compte site sert si on passe par le formulaire web | https://hellogithub.com → 登录 (formulaire : bouton 提交项目) | 5 min | 2026-12-13 |
| 6 | **Créer le compte OSCHINA** (blog my.oschina.net) | Nécessaire pour publier l'article du jour J | https://www.oschina.net (inscription téléphone ou OAuth GitHub) ; blog : https://my.oschina.net | 10 min | 2026-12-13 |
| 7 | **Créer le compte 掘金** | Article technique 掘金 le jour J (plan agent-30 §5.2) | https://juejin.cn | 10 min | 2026-12-13 |
| 8 | **Créer le compte B站** (optionnel) | Héberger la démo vidéo côté chinois (sinon YouTube seul, moins accessible en Chine) | https://www.bilibili.com | 15 min | 2026-12-12 (si vidéo prévue) |
| 9 | **Trouver un bêta-testeur chinois** (réseau WeChat/QQ du maintainer, ou appel public discret sur une issue) | Le pitch « 免 VPN » n'est vérifié que par API (présence des poids sur ModelScope, re-vérifiée 2026-12-10) — jamais depuis un réseau chinois. Un test réel le 12-13 conditionne la formulation des posts (sinon formulation de repli « 尚未在境内网络实测 ») | canal à fixer (WeChat/QQ personnel = `A-REMPLACER` ; ou issue GitHub « seeking beta testers in mainland China (ModelScope path) ») | 1-2 h au total | **2026-12-12** (test le 12-13) |
| 10 | **Décider le QR code WeChat/QQ dans le README_ZH** | La checklist prévoit un groupe de seed users ; publier un QR expose un compte personnel (spam, liage identité). Décision binaire avant les posts : oui (fournir le QR au lead) / non (aucune mention WeChat/QQ dans les textes) / plus tard | — (décision) | 10 min de réflexion + 15 min si mise en place | **2026-12-12** |
| 11 | **ModelScope : vérifier qu'il n'y a RIEN à créer** | BAAI/bge-m3 est déjà en ligne sur ModelScope (API 2026-12-10 : en ligne, MIT, 3,6 M téléchargements, ONNX+pytorch) → **aucun dépôt à faire**. Juste re-vérifier le 13/12 que l'export int8 n'y est toujours pas (il est HF-only) pour garder la doc exacte | https://modelscope.cn/models/BAAI/bge-m3 | 5 min | 2026-12-13 |
| 12 | **Re-vérifier les releases le 13/12 au soir** | Piège consigné : une jambe macOS peut être annulée par saturation des runners → assets manquants. Contrôler 12/12 assets + badge Latest sur v0.2.1 ; relancer la jambe rouge si besoin (Actions → Re-run failed jobs) | https://github.com/thomas-jing-embed/jing-embed/releases | 5 min | **2026-12-13 au soir** (et le 14/12 au matin avant le 1er post) |
| 13 | **Enregistrer la démo vidéo de 5 min** | Sert HelloGitHub (champ optionnel) et les posts ; script complet dans `demo-5min.md` (préparation machine propre + modèle pré-téléchargé obligatoires) | script : `demo-5min.md` | ~2 h (prépa + tournage + montage léger) | 2026-12-13 (sinon soumettre sans vidéo) |
| 14 | **Réserver le temps de réponse post-lancement** | « Répondre à toutes les issues en mandarin < 24-48 h pendant 2 semaines » = 80 % de la recette ; bloquer 30 min/jour du 14/12 au 28/12 (le lead prépare les réponses types) | — | 30 min/jour × 14 j | du 2026-12-14 au 2026-12-28 |

## Ordre d'exécution recommandé (calme, sans stress)

1. **Aujourd'hui (12-10)** : action 3 (compte V2EX — URGENT, mécanique) + action 4
   (carte GitHub, 5 min).
2. **Demain (12-11)** : actions 1 et 2 (Gitee puis GitCode, ~1 h à deux).
3. **12-12** : actions 9 (bêta-testeur) et 10 (décision QR) — les deux décisions
   conditionnent les textes.
4. **12-13** : actions 5, 6, 7, 11, 12 + action 13 (vidéo) si le temps le permet.
5. **14/12 matin** : action 12 bis (re-contrôle releases) puis jour J
   (ordre : HelloGitHub → OSCHINA → 掘金 → V2EX si éligible).

## Rappels de sécurité transverses

- Mots de passe et tokens : Proton Pass + copie papier ; placeholders
  `A-REMPLACER-*` partout dans les brouillons ; aucun secret dans les chats.
- GitHub PAT créé pour les miroirs (`procedures-miroirs.md` §1.5) : scope
  minimal `repo` + `admin:repo_hook`, nommé `Gitee_Mirror`, révocable à tout
  moment.
- Hors lancement mais consigné en mémoire : supprimer le mail Gmail contenant
  la phrase de récupération Proton (Envoyés + Boîte de réception + Corbeille)
  APRÈS vérification de la copie papier des 12 mots — à faire « au calme »,
  ne mélange pas avec le lancement.
