# 02 — Contre-revue V4 Pro (pré-remise à Thomas, chantiers 1 + 2)

- **Auteur** : agent `contre-revue-v4pro` (équipe « passe ciblée », sous le lead racine)
- **Date** : 2026-12-21 (Europe/Paris)
- **Objet** : contre-revue préalable à la remise à Thomas de trois livrables destinés au public :
  1. `README_ZH.md` (working tree — Z1-Z16, chantier vitrine-chine) ;
  2. `docs/LANCEMENT-CHINE.md` (working tree — LC1-LC6) ;
  3. `docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md` (chantier 2,
     brouillons destinés au public après GO) — cohérence vérifiée avec
     `docs/passe-preuve-gpu-2026-12-21/01-protocole-gpu-revalide-2026-12-21.md`.
- **Périmètre d'écriture** : uniquement ce rapport. Aucun autre fichier modifié, aucun commit,
  aucun push. Les corrections listées ci-dessous sont À FAIRE APPLIQUER par le lead / les
  sessions propriétaires.
- **Méthode** : lecture intégrale des 3 livrables + des normes
  (`04-axe-design.md` §2.2/§2.5), du README EN (working tree `d095d9c`), du rapport chantier 1
  (`01-vitrine-chine-2026-12-21.md`), de `03-inspection-vitrine` §4-5, du `09-rapport-final`
  + addendum, de `scripts/bench.js`, du dossier `passe-preuve-gpu-2026-12-21/` complet.
  Vérifications git via pwsh : `git rev-parse`/`show-ref`/`cat-file`/`ls-files`/`merge-base`/
  `diff v0.2.3 -- scripts/bench.js` + `Test-Path`.

---

## 0. Verdict global

**GO AVEC RÉSERVES.**

- **Chantier 1 (README_ZH.md + LANCEMENT-CHINE.md) : conforme.** Les 16 corrections Z1-Z16 et
  les 6 corrections LC1-LC6 sont appliquées fidèlement (textes exacts §2.2/§2.5 respectés,
  traductions EN→ZH chiffre-à-chiffre fidèles). Les 6 déviations D1-D6 du rapport 01 sont
  **toutes légitimes et documentées** (dont D1 : LC5 en 149/149, autorisée par le lead et
  exacte sur main `d095d9c`). Aucune chaîne interdite, aucun chiffre périmé, aucun lien mort.
- **Chantier 2 (invitation à la reproduction, fichier 03) : honnête et sans promesse de
  performance, mais 2 défauts MAJEUR à corriger avant toute publication** (un SHA court
  erroné dans la traduction ZH, et une description inexacte du comportement de `bench.js`),
  + 2 défauts MINEUR (référence « §6 CPU sequence » trompeuse ; flags JVM de la commande
  réduits vs ceux documentés).

**Comptage :** 0 BLOQUANT · **2 MAJEUR** · **4 MINEUR** (dont 2 préexistants, hors périmètre
du chantier 1, signalés pour mémoire).

---

## 1. Grille de contrôle (verdict par item, preuve à l'appui)

### A. Fidélité aux textes EXACTS de 04 §2.2 / §2.5

| # | Verdict | Preuve |
|---|---|---|
| Z1 | ✔ exact | README_ZH L9-11 = texte §2.2 mot pour mot (« 状态：v0.2.3 已发布（2026-12-15）… dense + sparse + ColBERT 均已上线（v0.2.2 起）… 5 个工具 ») |
| Z2 | ✔ exact | L45-49 = texte §2.2 (« hf-mirror.com 不被本二进制接受 … 2026-12-14 明确决定 ») ; « 计划在 v0.2.2 » absent |
| Z3 | ✔ exact + continuation 25 % | L263-270 = §2.2 + fin EN (« 不加参数时 JVM … 25 % … ») ; « 负载下 RSS 稳定在约 1.27 GB » absent |
| Z4 | ✔ exact (section entière) | L459-475 = roadmap §2.2 ; aucune date future (« 目标 2027 ») |
| Z5 | ✔ exact | L292 « embed、similarity、embed_sparse、similarity_sparse、rerank » (5 outils) |
| Z6 | ✔ exact | L298-303 paragraphe `encoding_format` + troncature explicite, conforme §2.2 |
| Z7 | ✔ fidèle EN | L395 rangée TEI « 186-202 ms » ; L397-427 note + 精度说明 + tableau same-day ; « 未实测 »/« 待测 » absents |
| Z8 | ✔ fidèle EN | L225-229 bullet startup (8.0-11.7 s / 127-147 s / 0.3-0.5 s / 8.64 s) |
| Z9 | ✔ fidèle EN | L272-281 section 优雅停机 (60.09 s, 90s, TimeoutStopSec ≥ 100 s, E6 au 2026-12-20) |
| Z10 | ✔ fidèle EN | L331-337 coût rerank (55.8-59.6 s, ×196, 10/10, sémaphore(2)) |
| Z11 | ✔ exact (réparti) | L18-22 (tête) + L64 (cellule moteurs) = texte §2.2 ; « 尚未在境内网络实测 » conservé ; fp32 1.9 s/条 + 191 s présents |
| Z12 | ✔ exact + append D5 | L494-498 = §2.2 + « 该路径已本地实测打通（2026-12-12），但尚未在境内网络实测——欢迎开 issue 反馈（也见「招募中文测试用户」） » |
| Z13 | ✔ ×2 | L182 (jpackage) + L257 (from-source) `--enable-native-access=ALL-UNNAMED` |
| Z14 | ✔ | L176 `--app-version 0.2.3` |
| Z15 | ✔ | commentaire backtick sorti du bloc (L185-188), note `--win-console` + note CI `v*` tag ajoutées |
| Z16 | ✔ fidèle EN | L366-373 bullet mémoire réconcilié (4.43 / 8.69-9.11 = après long batch / ≥ 8 GB) |
| LC1 | ✔ soldé | `docs/deploy/nginx-expose.conf` = git `TRACKED` + `Test-Path True` |
| LC2 | ✔ soldé | `docs/passe-lancement/{dossier-int8-modelscope,hellogithub.md,issue-recrutement-testeurs-chinois.md}` = `TRACKED` + `Test-Path True` |
| LC3 | ✔ appliqué | L33-38 « n'est PAS supportée par le binaire — décision 2026-12-14 : refusé … » ; « prévue en v0.2.2 » absent |
| LC4 | ✔ appliqué | L1 « révisée 2026-12-20 » ; L3-6 en-tête « lancement reporté — porte vérification 6 axes » ; « Jour J … 2026-12-14 » absent (cf. m3) |
| LC5 | ✔ appliqué (D1 autorisée) | L86 « 125/125 (v0.2.3, 2026-12-15) — 149/149 sur main (2026-12-21) » — exact sur main |
| LC6 | ✔ exact | L84-85 deux lignes ajoutées conformes §2.5 (8,0-11,7 s ; 1,24 GB privé) |

**Déviations D1-D6 du rapport 01 — verdict : toutes légitimes.**
- **D1** (LC5 → 149/149) : légitime. `main = d095d9c` porte 149/149 (09-rapport L62/L123,
  addendum). Le « 131/131 » du §2.5 est périmé ; 149/149 est la valeur juste.
- **D2** (titre re-daté) : légitime (le texte exact §2.5 ne couvre que le paragraphe italique).
- **D3** (« à poster après GO ») : légitime (cohérence avec l'en-tête re-daté).
- **D4** (Z11/Z12 répartis tête+FAQ) : légitime (contenu intégral appliqué, réparti sur 2 sites).
- **D5** (append Z12) : légitime (règle d'or « Chine jamais testée depuis un réseau chinois »,
  la FAQ est le lieu le plus lu).
- **D6** (formule de réserve LANCEMENT-CHINE §4 alignée sur Z11) : légitime.

### B. Fidélité des traductions EN→ZH

| Cible | Verdict | Preuve (ZH ↔ EN) |
|---|---|---|
| Z3 mémoire | ✔ | 1,24 / 4,45 / 8,69-9,11 GB ↔ EN L250-260 |
| Z7 same-day 2026-12-13 | ✔ bruts exacts | ZH L421-422 « 133.7-153.9 ms / 8.80-8.83 条/秒 » & « 197.9-225.3 ms / 4.08-4.42 条/秒 » ↔ EN L444-445. **Aucune fourchette « 22-41 % » ni « +19-29 % »** dans le README (conforme : cette fourchette vit dans les docs internes, cf. rapport 01 §5) |
| Z7 rangée TEI 5 serveurs | ✔ | « 186-202 ms / 4.1-4.9 / 2.9-3.4 s / 3.4-6.1 s / 6.8 s » ↔ EN L406 |
| Z8 startup | ✔ | 8.0-11.7 s / 127-147 s / 152-157 s / 0.3-0.5 s ↔ EN L210-216 |
| Z9 drain | ✔ | 60.09 s / 90 s / ≥ 100 s ↔ EN L266-273 |
| Z10 rerank | ✔ | 55.8-59.6 s / 46.6-50.0 s / 249.8 ms→49.1 s / ×196 ↔ EN L471-479 |
| Z16 mémoire | ✔ | 4.43 / 8.69-9.11 / 4.45 GB ↔ EN L374-383 |

### C. Aucun chiffre périmé

| Chaîne interdite | Statut | Preuve |
|---|---|---|
| « 1,1/1,3 GB » (comme fait courant) | ✔ absent (sauf « 旧口径」= réconciliation explicite) | L267 « 旧口径「1,1-1,3 GB」= 预热缩减后的空闲 » (texte exact Z3) |
| « RSS 1.27 GB » | ✔ absent | grep 0 occurrence |
| TEI « 未实测 »/« 待测 » | ✔ absent | grep 0 occurrence |
| « 85/85 » / « 48/48 » public | ✔ absent | grep 0 occurrence (L86 = 125/125 → 149/149) |
| « 131/131 » | ✔ absent | LC5 dit 149/149 (valeur juste sur main `d095d9c`) |

### D. Chaînes interdites ABSENTES

| Chaîne | Statut |
|---|---|
| « 计划在 v0.2.2 » | ✔ absent |
| « prévue en v0.2.2 » | ✔ absent |
| « ALLOW_UNPINNED='true' » dans un exemple | ✔ absent (seule occurrence L160 = note honnête « 只留给实验 … 不推荐 », hors exemple, sans guillemets) |
| « MVP 开发中 » | ✔ absent |
| roadmap ZH « v0.3/v0.4 目标 2027 » | ✔ absent |
| « Jour J lundi 2026-12-14 » présenté à venir | ✔ absent (cf. m3, résidu historique non « à venir ») |

### E. Liens markdown des 2 fichiers

| Cible | `Test-Path` | `git ls-files` | Verdict |
|---|---|---|---|
| LICENSE | True | TRACKED | ✔ |
| docs/POSITIONNEMENT.md | True | TRACKED | ✔ |
| docs/passe-excellence-2026-12-10/data/china-test/RESULTAT-2026-12-12.md | True | TRACKED | ✔ |
| .github/workflows/release.yml | True | TRACKED | ✔ |
| docs/deploy/jing-embed.service | True | TRACKED | ✔ |
| docs/deploy/nginx.conf | True | TRACKED | ✔ |
| CONTRIBUTING.md | True | TRACKED | ✔ |
| THIRD-PARTY-NOTICES.md | True | TRACKED | ✔ |
| docs/deploy/nginx-expose.conf | True | TRACKED | ✔ |
| docs/passe-lancement/hellogithub.md | True | TRACKED | ✔ |
| docs/passe-lancement/issue-recrutement-testeurs-chinois.md | True | TRACKED | ✔ |
| docs/passe-lancement/dossier-int8-modelscope/ | True | TRACKED (3 fichiers) | ✔ |

Ancres : `#配置` → titre « ## 配置 » (L70) ✔ ; `#许可证` → titre « ## 许可证 » (L513) ✔.
LANCEMENT-CHINE : 0 lien markdown (chemins texte nu, tous résolus, cf. ci-dessus). **12/12 résolus.**

### F. Porte d'honnêteté

| Exigence | Statut | Preuve |
|---|---|---|
| « 尚未在境内网络实测 » | ✔ présent (×3) | L21 (tête), L64 (tableau moteurs), L497-498 (FAQ) |
| rerank « 实验性 » | ✔ | L469 « 标为实验性（信号，不是证明…） » |
| banc « 信号，不是证明 » | ✔ | L469 |
| GPU « 尚未基准测试 » | ✔ (×2) | L471-472 (roadmap), L510-511 (FAQ) |
| « 世界最快 » hors interdiction | ✔ absent | L409 « 最快的 » = honnête (5 serveurs, machine datée) ; L411 « 「世界最快」仍无法由单机证明 » = contexte d'interdiction |

### G. Cohérence EN↔ZH (faits partagés)

| Fait | EN (d095d9c) | ZH | Verdict |
|---|---|---|---|
| statut v0.2.3 | roadmap L537 « v0.2.3 — shipped (2026-12-15) » | L9 « v0.2.3 已发布（2026-12-15） » | ✔ |
| hf-mirror refusé | L136-142 | L45-49 | ✔ |
| TEI mesuré | L406, L445 | L395, L422 | ✔ |
| 5 outils MCP | L286 | L292 | ✔ |
| encoding_format | L293-301 | L298-303 | ✔ |
| MCP lib version | L25 « 2.1.1 » | L53 « 2.1 扩展 » | ⚠ m4 (MINEUR, préexistant) |

### H. Qualité linguistique du chinois

Globalement **naturel et précis**, pas de calque anglais gênant ; le ton est cohérent avec
l'ensemble de la page (phrases courtes, chiffres datés, réserves explicites). Deux réserves
mineures : m4 (version « 2.1 » vs « 2.1.1 », voir G) et la note L139 « （短 SHA 会被拒绝） »
qui est redondante avec L30 mais cohérente (héritée du working tree ZH, conservée à raison).

### I. Invitation à la reproduction (fichier 03) — détail

| Exigence | Verdict | Preuve |
|---|---|---|
| Aucune promesse de performance (GPU ou autre) | ✔ | « GPU build has never been executed anywhere », « No fastest in the world, ever », « a number without its machine is not a number » |
| Protocole exécutable (options réelles de bench.js) | ✔ options réelles | `--url` `--open-loop` `--rate` `--requests` `--warmup` `--json` `--concurrency` tous présents dans `scripts/bench.js` (L35-44) ; `maxDriftMs` présent (L184) ; `goodputReqS` (L191) ; `statusCounts` (L183) |
| ⚠ description du comportement `maxDriftMs` | **MAJEUR (M2)** | voir §2 |
| Machine à déclarer | ✔ | « CPU model, OS, RAM, java -version, node --version, git tag » |
| 3 répétitions | ✔ | « Three scenarios, three repetitions each » |
| JSON bruts | ✔ | « All nine JSON files » |
| Bannière « NE RIEN PUBLIER sans GO » | ✔ | L6-7 « ⛔ NE RIEN PUBLIER sans GO explicite de Thomas. » |
| Traduction ZH fidèle à l'EN | ⚠ **MAJEUR (M1)** | SHA court `e44369c5` (voir §2) ; section « 关于中国网络环境 » ajoutée au ZH (addition documentée, acceptable en soi) |
| Mention honnête ModelScope jamais testé depuis réseau chinois | ✔ | EN L24-25 « never been tested from a Chinese network » ; ZH L163-164 « 从未在中国网络环境下实际测试过 » |
| Faits concordent avec protocole 01 | ✔ | tag v0.2.3 (→ commit `53b3d9c`, ancêtre de main, vérifié) ; Maven 3.9+ (`[3.9.0,)`) ; Node ≥ 20.19 (le pod installe NodeSource 24.x, compatible) ; JDK 21 ; bench.js identique au tag (`git diff v0.2.3 -- scripts/bench.js` vide) |

### J. Release et chiffres d'ensemble

- **Binaire v0.2.3 publié intact** : aucun texte ne laisse croire que les correctifs de `main`
  sont dans le binaire publié. Distinction explicite là où c'est pertinent :
  - README_ZH L463 « 125/125 测试 » (v0.2.3) — correct, ne revendique pas 149/149 ;
  - LANCEMENT-CHINE L86 « 125/125 (v0.2.3) — 149/149 sur main (2026-12-21) » — distinction explicite ✔ ;
  - Tag v0.2.3 = tag annoté → commit `53b3d9c`, `git merge-base --is-ancestor v0.2.3 main` = OUI
    (22 commits d'écart) — cohérent avec « les correctifs vivent dans la PROCHAINE release ».
- **Invitation 03** ne cite aucun chiffre de performance : elle invite à re-mesurer, elle ne
  prétend rien. ✔

---

## 2. Défauts (gravité + CORRECTION PROPOSÉE, texte exact prêt à appliquer)

### M1 — MAJEUR — Invitation ZH (b) : SHA court `e44369c5` au lieu du SHA 40 hex complet

- **Fichier** : `docs/passe-preuve-gpu-2026-12-21/03-invitation-reproduction-2026-12-21.md`, L164.
- **Constat** : la section ZH « 关于中国网络环境 » décrit la config ModelScope avec
  `revision \`e44369c5\`` (SHA **court**, 8 hex). Or le binaire **exige le SHA 40 hex complet**
  (`e44369c5623cc146f016da906583db4ee0e3488d`) — le README_ZH L139 le dit noir sur blanc :
  « 短 SHA 会被拒绝 ». Le SHA court n'est pas la config testée (défaut D4, soldé côté EN/ZH).
  Un lecteur chinois qui suit ce texte utiliserait une révision rejetée par le binaire.
- **Correction exacte** (L164) — remplacer `e44369c5` par le SHA complet :
  - Avant : `revision \`e44369c5\`）**从未在中国网络环境下实际测试过**。`
  - Après : `revision \`e44369c5623cc146f016da906583db4ee0e3488d\`（完整 40 位 SHA））**从未在中国网络环境下实际测试过**。`

### M2 — MAJEUR — Invitation (a) EN + (b) ZH : « the script re-measures on drift » inexact

- **Fichier** : `03-invitation-reproduction-2026-12-21.md`, L63 (EN) et L141 (ZH).
- **Constat** : l'invitation dit « `maxDriftMs` (must be < 50 ms … — **the script re-measures on
  drift otherwise**) » / ZH « 否则脚本会自动重测 ». **FAUX pour `scripts/bench.js`** : bench.js
  (L58, L113-115, L184) ne fait que **enregistrer** `maxDriftMs` ; il n'a **aucune boucle de
  re-mesure**. La re-mesure (jusqu'à 3 tentatives) n'existe que dans `gpu-bench.sh`
  (L114-124), qui n'est **pas** ce que le tiers est invité à exécuter (le tiers lance 3×
  `node scripts/bench.js …`). Un tiers pourrait croire que bench.js auto-corrige la dérive et
  soumettre un run invalide sans le re-lancer.
- **Correction exacte** :
  - EN (L63) : `… \`maxDriftMs\` (must be < 50 ms for S1/S3 to be valid — bench.js only
    reports it; if it is ≥ 50 ms, re-run that scenario).`
  - ZH (L141) : `… \`maxDriftMs\`（S1/S3 有效的前提是 < 50 ms；bench.js 只报告该值，若
    ≥ 50 ms 请自行重跑该场景）。`

### m1 — MINEUR — Invitation (c)/(d) : référence « §6 CPU sequence » trompeuse

- **Fichier** : `03-invitation-reproduction-2026-12-21.md`, L187 (EN) et L206 (ZH).
- **Constat** : la section README EN (c) renvoie à
  `01-protocole-gpu-revalide-2026-12-21.md` « (§6 CPU sequence) » ; le ZH (d) « 第 6 节 CPU
  流程 ». Or le **§6 de 01-protocole est la séquence d'exécution complète du pod GPU**
  (`nvidia-smi`, doubles builds CPU/GPU, etc.) — **pas** une « séquence CPU » de reproduction
  externe. La séquence CPU pour un tiers est dans l'invitation (a) elle-même.
- **Correction exacte** :
  - EN (L187-188) : `Protocol: the CPU reproduction commands in this invitation (a), and the
    full GPU pod sequence in [\`01-protocole…\`](…) (§6).`
  - ZH (L206-207) : `协议：本邀请 (a) 中的 CPU 复现命令，以及 [\`01-protocole…\`](…) 第 6 节的
    GPU pod 完整流程。`

### m2 — MINEUR — Invitation (a)/(b) : commande `java` à flags réduits

- **Fichier** : `03-invitation-reproduction-2026-12-21.md`, L41-43 (EN) et L119-121 (ZH).
- **Constat** : la commande d'invitation
  `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m --enable-native-access=ALL-UNNAMED …`
  omet `-XX:MaxMetaspaceSize=256m`, `-XX:+ExitOnOutOfMemoryError`, `-Djava.awt.headless=true`
  présents dans les « recommended flags » du README EN (L242-245) et dans `gpu-bench.sh`
  (L75-76). Fonctionnellement non bloquant pour des textes courts (~29 tokens), mais l'invitation
  annonce « the exact same instrument » : les flags devraient être identiques.
- **Correction exacte** : aligner sur le jeu complet :
  `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m \
    -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED \
    -Djingembed.execution-provider=cpu -Djingembed.model.dir=/tmp/models \
    -Dquarkus.http.port=8858 -jar target/quarkus-app/quarkus-run.jar &`
  (idem ZH L119-121).

### m3 — MINEUR — LANCEMENT-CHINE L21 : résidu « sans objet pour le 14/12 »

- **Fichier** : `docs/LANCEMENT-CHINE.md`, L21.
- **Constat** : « gate maintenue AVANT toute vitrine publique hébergée ; **sans objet pour le
  14/12** (aucune vitrine hébergée au lancement) ». Date historique, non présentée « à venir »
  (l'en-tête L3-6 dit « lancement reporté »), donc **non bloquant** — mais un lecteur pressé
  peut lire un plan mort. Déjà documenté comme reste connu (rapport 01 §9).
- **Correction proposée (facultative)** : « … gate maintenue AVANT toute vitrine publique
  hébergée ; sans objet tant qu'aucune vitrine n'est hébergée. » (supprime la date morte sans
  rien perdre).

### m4 — MINEUR — README_ZH L53 : `quarkus-mcp-server-http` « 2.1 » vs EN « 2.1.1 »

- **Fichier** : `README_ZH.md`, L53.
- **Constat** : préexistant (nit D15 du backlog P2-7, explicitement hors périmètre du chantier 1).
  EN L25 dit « 2.1.1 » ; ZH dit « 2.1 扩展 ». Version de bibliothèque légèrement périmée.
- **Correction proposée** : « `quarkus-mcp-server-http` 2.1.1 扩展 » (alignement sur EN/D15).

---

## 3. Liste de ce qui est conforme (sans réserve)

1. **Z1-Z16 toutes appliquées fidèlement** au texte exact §2.2 ou en traduction fidèle de l'EN
   (Z7-Z10, Z16), avec les nombres/dates/unités/réserves passés tels quels.
2. **LC1-LC6 toutes appliquées** (LC1/LC2 = cibles committées ; LC3-LC6 = textes §2.5 + D1).
3. **Déviations D1-D6 toutes légitimes et documentées** (aucune source inventée, aucune
   affirmation non datée).
4. **Aucune chaîne interdite** (voir §D) ; **aucun chiffre périmé** (voir §C).
5. **12/12 liens résolus** (`git ls-files` TRACKED + `Test-Path True`), ancres `#配置`/`#许可证`
   correctes.
6. **Porte d'honnêteté tenue** : « 尚未在境内网络实测 » ×3, rerank « 实验性 », banc
   « 信号，不是证明 », GPU « 尚未基准测试 », aucune revendication « 世界最快 » hors contexte
   d'interdiction.
7. **Invitation 03 honnête et sans promesse de performance** : GPU « never executed anywhere »,
   ModelScope « never tested from a Chinese network », « no fastest in the world », machine
   exigée, 3 répétitions, 9 JSON bruts, bannière « NE RIEN PUBLIER sans GO ».
8. **Faits de l'invitation concordent avec le protocole 01** : tag v0.2.3 (commit `53b3d9c`,
   ancêtre de main), Maven 3.9+, Node ≥ 20.19 (NodeSource 24.x dans le pod), JDK 21,
   bench.js identique au tag (`git diff v0.2.3 -- scripts/bench.js` = vide).
9. **Distinction main / binaire publié explicite** là où c'est pertinent (125/125 v0.2.3 vs
   149/149 main) ; le binaire v0.2.3 publié reste intact.
10. **État git vérifié** : `main == origin/main == d095d9c` (poussé) ; tag v0.2.3 = tag annoté
    (objet `6ff8289`) → commit `53b3d9c`, ancêtre de main ; bench.js inchangé depuis le tag.

---

## 4. Ce qui n'a PAS été vérifié (limites, pour mémoire)

- La présence réelle des 3 empreintes SHA-256 int8 dans `application.properties` au tag
  (affirmée par 01-protocole §3 — cohérente avec le README, non re-contrôlée ici).
- `docs/passe-perfection-2026-12-08/data/perf-comparatif/corpus/corpus-60.json` ignoré par git
  (affirmé par CHANGES.md #8 — non re-vérifié par `git check-ignore`).
- L'exécution réelle de la campagne GPU (aucune — statut « aucun résultat », conforme).

*Fin du rapport — agent contre-revue-v4pro, 2026-12-21. Aucun fichier modifié hors ce document ;
aucun commit, aucun push.*
