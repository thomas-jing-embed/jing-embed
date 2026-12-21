# Gates de lancement — rapport de vérification 2026-12-14 (lead M3)

> Vérifications faites **en lecture seule** le 2026-12-10 ~23h45 CET : API GitHub
> (repo + releases), API HuggingFace (gpahal/bge-m3-onnx-int8, BAAI/bge-m3), API
> ModelScope (BAAI/bge-m3 @ e44369c5…), lecture du code local. **Aucun push, aucun
> tag, aucune publication.** Rien n'est publié avant le 14/12.

## G1 — Release v0.2.1 : 12/12 assets ✅ (VÉRIFIÉ API GitHub 2026-12-10 23h45 CET)

| Asset | Taille (octets) | SHA-256 (champ `digest` de l'API) | Téléchargements |
|---|---|---|---|
| jing-embed-linux-x64.zip | 158 450 982 | a0d718c3…653e86e | 1 |
| jing-embed-linux-x64.zip.sha256 | 143 | 730ad1e8…47fcfc0 | 1 |
| jing-embed-jar-linux-x64.zip | 98 338 410 | fafa60a1…41d7de | 1 |
| jing-embed-jar-linux-x64.zip.sha256 | 147 | bbf5c2c6…f23787 | 1 |
| jing-embed-windows-x64.zip | 154 799 419 | b513ff66…d72923 | 1 |
| jing-embed-windows-x64.zip.sha256 | 133 | 9cdcec27…4d75fb | 1 |
| jing-embed-jar-windows-x64.zip | 98 260 215 | eabf920b…6bd6319 | 1 |
| jing-embed-jar-windows-x64.zip.sha256 | 137 | 314aca28…502b78 | 1 |
| jing-embed-macos-arm64.zip | 153 366 183 | a5d4a827…9b5ec67 | 0 |
| jing-embed-macos-arm64.zip.sha256 | 146 | af662452…d19ed15 | 0 |
| jing-embed-jar-macos-arm64.zip | 98 308 743 | 556fc932…f10242 | 0 |
| jing-embed-jar-macos-arm64.zip.sha256 | 150 | 5672a531…0881ca | 0 |

- Les 4 assets macos-arm64 (jambe relancée après l'annulation en file) sont arrivés le
  **2026-12-10 02:41 UTC** — le trou de la nuit est clos, la release est complète.
- `GET /releases/latest` → **v0.2.1** : badge « Latest » correct (le piège v0.2.0 est
  derrière nous).
- Licence détectée par GitHub : **AGPL-3.0** ✅ (SPDX agpl-3.0).
- **À nettoyer (2 min, UI GitHub, aucun push)** : le corps de la release v0.2.1 contient
  encore la note macOS « Until the 4 macOS files appear here… » — **obsolète depuis le
  10/12 02:41 UTC**. Éditer le corps et supprimer le bloc. ⚠ En éditant, laisser cochée
  la case « Set as the latest release » (piège mesuré 2026-12-10).
- Téléchargements : 1 par asset côté non-macOS (nos propres tests de smoke), 0 sur
  macOS — à ne pas citer comme adoption ; l'adoption se mesurera après le 14/12.

## G2 — Variante nginx « exposition » (TLS + auth_basic + real_ip) : ⚠ CORRIGÉE MAIS GATE MAINTENUE

**Constat** : `docs/deploy/` contenait `nginx.conf`, `nginx.fleet.conf`, `Dockerfile`,
`jing-embed.service` — **aucune variante exposition**. La phrase de STRATEGIE §6
(« la variante exposition (TLS + auth_basic + real_ip), livrée et testée en CI ») était
**fausse** : ni livrée, ni testée en CI.

**Correction du fait (faite dans cette session)** :
- `docs/deploy/nginx-expose.conf` créé : TLS (redirect 80→443, TLS 1.2/1.3, HSTS),
  `auth_basic` **obligatoire**, `real_ip` (set_real_ip_from + real_ip_header +
  recursive), rate limiting 10 r/s + burst 30, timeouts alignés, santé exemptée
  (dont `/v1/ready`), 3 couches (TLS + auth_basic + jeton serveur).
- STRATEGIE §6 réécrite : « fournie le 2026-12-11, validation CI PAS encore câblée —
  aucune vitrine publique hébergée avant ce job ».
- LANCEMENT-CHINE §0 : case passée en « ~ » (config fournie, CI manquante).

**Verdict** : la validation de syntaxe (`nginx -t`) et surtout le test CI de bout en
bout (TLS + auth + real_ip + flood, sur le modèle du job `nginx-e2e` existant) restent
**à faire** avant toute vitrine publique hébergée. **Sans objet pour le 14/12** : le
lancement n'héberge aucune vitrine (doctrine STRATEGIE §6 palier 0). Le README EN/ZH ne
mentionne que `nginx.conf` (vrai : syntaxe + e2e CI) — aucune phrase à retirer.

## G3 — SHA des modèles épinglés ✅ (avec 1 bug corrigé)

| Chemin de config | Révision (commit SHA) | SHA-256 des fichiers |
|---|---|---|
| int8 par défaut (`gpahal/bge-m3-onnx-int8`, HF) | `2b34e84df040034d4b9eabb62383a87c18955822` (API HF 2026-12-08 ; re-confirmé 2026-12-10) | épinglés DANS le binaire (`application.properties`) : model_quantized.onnx `16de7ea1…250bcb`, tokenizer.json `249df077…d8fd4`, sentencepiece.bpe.model `cfc8146a…db2865` |
| fp32 Chine (`BAAI/bge-m3`, ModelScope) | `e44369c5623cc146f016da906583db4ee0e3488d` (commit « Update MIRACL evaluation results (#67) », API ModelScope 2026-12-10) | obtenus via l'API ModelScope 2026-12-10 : onnx/model.onnx `f8425123…24435b`, onnx/model.onnx_data `1eebfb28…8416b4`, tokenizer.json (racine) `21106b6d…10dd08`, sentencepiece.bpe.model `cfc8146a…db2865` |
| fp32 HF (secours) | `5617a9f61b028005a4858fdac845db406aefb181` (API HF 2026-12-10) | (mêmes fichiers, même contenu que le repo racine HF) |

- **Bug trouvé et corrigé dans README_ZH** : le quickstart utilisait la révision courte
  `e44369c5` (8 hex) alors que `ModelConfig.requireSafeRevision` exige **40 hex** — le
  démarrage aurait été refusé avec « revision non valide ». README_ZH porte désormais la
  forme complète + `JINGEMBED_MODEL_EXPECTED_SHA256` (clés = noms de fichiers configurés,
  vérifié dans `OnnxEmbeddingEngine` l.148-166). **Reste** : même correctif au README EN,
  à appliquer après le dernier commit de M1 (interdit de toucher README.md avant).
- Note (pour v0.3, risque R3 de la roadmap) : l'export fp32 ModelScope n'a PAS les têtes
  sparse/colbert — seul l'int8 les a. Le dossier d'upload int8 ModelScope (§G5) est aussi
  le prérequis « 3 têtes en Chine ».

## G4 — Config ModelScope documentée ✅

- README_ZH : nouvelle section en tête « 中国大陆快速配置 » (fp32, révision complète,
  4 SHA-256 épinglés, sans `ALLOW_UNPINNED`) + avertissement « fp32 与 int8 = 两个向量
  空间（cos ≈ 0.98），绝不可混用 » + note int8 hf-mirror « 暂不可用 ».
- Honnêteté Chine : toute mention « 免 VPN » porte la réserve « 权重经 API 验证
  (2026-11-23 / 2026-12-10)，尚未在境内网络实测，欢迎反馈 ».

## G5 — Autres constats (avec décisions)

1. **`HF_ENDPOINT` / `hf-mirror.com` non supportés** (code vérifié 2026-12-10) :
   0 occurrence de `HF_ENDPOINT` dans src/ ; `ModelConfig.requireValidBaseUrl` n'autorise
   que `huggingface.co` / `modelscope.cn` (+ loopback dev). → L'option int8 interim
   demandée est documentée au README_ZH comme « 暂不可用 (v0.2.1) » avec la config cible,
   badge 【社区镜像 · 非官方】. **Fix v0.2.2 (~15 min, à trancher par Thomas/M2)** :
   ajouter `|| host.equals("hf-mirror.com")` dans `requireValidBaseUrl` + 1 test
   `ModelConfigTest` + rebuild. Sans ce fix, ne pas prétendre que l'int8 marche en Chine.
   **Mesure datée du miroir lui-même (2026-12-11 00h CET, node fetch)** : le site
   hf-mirror.com répond, mais ses URL `/resolve/…` **redirigent vers
   `huggingface.co/api/resolve-cache/…`** (et la page modèle vers huggingface.co) — le
   miroir délègue actuellement les octets à HF, donc même après le fix v0.2.2 sa
   valeur « 免 VPN » en Chine continentale reste NON prouvée. Le fix v0.2.2 garde sa
   valeur (certaines régions/proxys l'utilisent), mais la priorité Chine reste
   fp32 ModelScope + l'upload int8 sur ModelScope (dossier prêt, §G5/G6).
2. **Erreur d'année dans la roadmap interne** : `docs/passe-jour-2026-12-08/roadmap-h1-2026.md`
   date les jalons « fin janvier/février/mars **2026** » — c'est 2027 (le lancement est
   le 2026-12-14). Les matériaux publics portent les bonnes années (2027). Corriger le
   fichier interne plus tard (doc seule, non bloquant).
3. **Repo GitHub « About » vide** : pas de description, pas de topics, pas de site.
   À remplir samedi (checklist) — HelloGitHub et la découverte en dépendent.
4. **Tension « recruter un bêta-testeur AVANT la sortie » (LANCEMENT-CHINE §4) vs la
   règle de cette session « aucune publication avant le 14/12 »** : tranché — l'issue
   招募中文测试用户 part le **14/12 matin** (la règle anti-publication prime) ; le test
   depuis un réseau chinois devient une vérification post-lancement, d'où la réserve
   « 尚未在境内网络实测 » partout. Si Thomas veut l'inverse, il le décide explicitement.
5. **Q1 toujours ouverte** (docs internes visibles dans le repo public :
   `docs/passe-*/`, dont ce dossier `docs/passe-lancement/`) : à retirer ou garder avant
   le 14/12 — décision Thomas (le contenu n'est pas dangereux, mais il expose le plan
   de lancement).
6. **85/85 tests** (release notes v0.2.1) — la table « Chiffres à communiquer » de
   LANCEMENT-CHINE disait 48/48 (état v0.2.0) : corrigée dans cette session.

## G6 — Verdict GO pour le 14/12 (sous conditions)

- ✅ Release complète 12/12, Latest, licence AGPL détectée, 85/85 tests.
- ✅ Pitch honnête prêt (pitch-honnete.md) ; ZH appliqué à README_ZH ; roadmap v0.3/v0.4
  **publique et datée** (cibles fin janvier / février 2027), jamais présentée comme livrée.
- ✅ Config Chine épinglée (révision complète + SHA-256), avertissement espaces
  vectoriels en tête de README_ZH.
- ⚠ Conditions : miroirs Gitee/GitCode créés (samedi 12/12) ; About du repo rempli ;
  note macOS du corps de release nettoyée ; « 免 VPN » toujours avec sa réserve ;
  variante exposition non requise (aucune vitrine hébergée).
- ❌ Ne bloque PAS le lancement mais reste une gate pour l'avenir : job CI de la
  variante exposition ; fix v0.2.2 hf-mirror ; bêta-testeur chinois (issue 14/12).

*Vérifications : API GitHub / HuggingFace / ModelScope, lecture seule, 2026-12-10 23h45 CET.
Rédigé par le lead (M3). Aucun push/tag/publication.*
