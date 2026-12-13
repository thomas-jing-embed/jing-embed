# Axe Design — release notes v0.2.2 EN/ZH, README EN, clics Thomas (session Pro)

**Rédigé par :** lead (session V4 PRO, ANALYSE/TEXTE). **Date :** 2026-12-13 (nuit du 12 au 13).
**Méthode :** lecture seule du repo + API GitHub (consultée le 2026-12-13) ; aucun commit.
**Livrables de cet axe :** `release-notes-v022-en.md`, `release-notes-v022-zh.md`,
`patch-readme-en-v022.md`, `checklist-thomas-lundi-14-12.md` (tous dans `pro/`).

---

## 1. État vérifié (faits datés 2026-12-13)

1. **Description + topics + site GitHub : TOUJOURS VIDES.** API
   `GET /repos/thomas-jing-embed/jing-embed` (2026-12-13) → `"description": null`,
   `"topics": []`, `"homepage": null`. → Textes exacts prêts dans la checklist §1.
2. **Note macOS obsolète CONFIRMÉE dans le corps de v0.2.1.** API
   `GET /repos/…/releases/tags/v0.2.1` (2026-12-13) : le bloc « macOS arm64 assets —
   publication note … Until the 4 macOS files appear here » est TOUJOURS là, alors que les 4
   assets macOS sont arrivés le **2026-12-10 02:41 UTC** (visibles dans la même réponse API).
   → Action Thomas 2 min, checklist §2, piège « Set as latest » rappelé.
3. **`usage.truncated` et `encoding_format` : NON documentés au README EN** (grep 2026-12-13 :
   zéro occurrence de `truncated`/`encoding_format` hors les 4 lignes « honest limits » de la
   Roadmap qui disent l'INVERSE de la v0.3). La liste MCP du § Endpoints dit encore
   « tools: embed, similarity ». → **Le patch README EN est prêt**
   (`patch-readme-en-v022.md`, 4 blocs), à appliquer après le tag v0.2.2 (règle : les faits
   annoncés ne sont vrais qu'à la publication). La section Performance du README contient
   déjà la ligne TEI datée 2026-12-11 — rien à y faire.
4. **Cohérence des messages d'erreur v0.3 (re-vérifiée dans les tests)** :
   `EmbeddingsResourceTest` couvre les nouveaux 400 — format inconnu (message nommant
   float/sparse/multivector), têtes absentes (« available heads: … (the official fp32
   BAAI/bge-m3 serves dense only) »), dépassement colbert (17 > 16, message nommant
   `jingembed.colbert.max-batch`). Les textes ZH correspondants vivent dans README_ZH
   (propriété de l'autre session — je ne les ai pas modifiés). Un point de cohérence
   signalé : les messages REST sont EN (choix assumé depuis v0.2 — l'API parle EN, les docs
   parlent ZH). RAS.

## 2. Release notes v0.2.2 — choix d'honnêteté assumés (à défendre en contre-expertise)

Les brouillons EN/ZH annoncent exactement ce qui est vrai AU TAG, rien de plus :

- **Troncature** : `usage.truncated` avec la preuve (court → false, 60× → true) + le bug
  DJL maxLength=512 corrigé (acquis du plan, non re-vérifié par mesure — cité comme fait du
  commit `a16d977`).
- **v0.3** : `encoding_format` 3 valeurs, sparse avec la borne RÉELLE documentée (≤ 512 par
  défaut — cf. rapport sécurité §2), colbert plafond 16 + arène 32 MiB, 3 outils MCP,
  `hybrid.mjs` + selftest, 98/98 tests.
- **Chemin Chine** : prouvé EN LOCAL le 2026-12-12 (révision + 4 SHA-256, 2,3 Go, smoke
  1024 dims) MAIS formulé avec ses trois réserves : pas encore testé depuis un réseau
  chinois ; fp32 = dense seulement ; 1,9 s/embedding + warmup 191 s documentés.
- **Les deux « jamais mesuré » écrits noir sur blanc** : (a) latence des nouvelles têtes
  (le smoke n'a vérifié que les dimensions) ; (b) qualité hybride (banc-zh en attente de
  verdicts). Ce sont les deux affirmations que la contre-expertise du matin attaquera le
  plus — les notes les désamorcent en amont.
- **Le tableau TEI n'est PAS réédité dans la release** : il vit au README (daté) ; la
  release le résume avec ses réserves et pointe le README. Une release note ne re-quote
  jamais un chiffre sans date+machine (règle d'or).
- **Structure EN/ZH parallèle** (mêmes sections, mêmes chiffres) — la version ZH n'est pas
  une traduction mot à mot mais le même contenu factuel.

## 3. README EN — verdict sur la question du plan

« Vérifier que usage.truncated et encoding_format seront documentés au README EN » →
**OUI, ils le seront : les blocs exacts sont prêts** (`patch-readme-en-v022.md`) et couvrent
les 4 écarts trouvés (Endpoints : encoding_format + truncated + 5 outils MCP ; Roadmap :
statut v0.2.2 honnête ; China launch : résultat local daté + réserve réseau ; Security :
plafonds par tête). Application par le lead au moment du tag (jamais avant), README_ZH
coordonné avec l'autre session.

## 4. Les clics de Thomas (lundi 14/12 matin, ~20 min)

Consolidés dans `checklist-thomas-lundi-14-12.md` : (1) About GitHub — description +
website + 10 topics, textes exacts prêts ; (2) suppression de la note macOS v0.2.1
(« Set as latest » conservé) ; (3) corps de la release v0.2.2 (collage EN — ou lead) ;
(4) changement du mot de passe Gitee (rappel sécurité) ; (5) soumission HelloGitHub
(fichier figé) ; (6) posts OSChina/掘金 avec le pitch v2 ; (7) créneau réponses mandarin
2 semaines. La liste reprend aussi les NON-clics (jamais décocher « Set as latest », un
seul canal HelloGitHub, zéro star-farming).

---

## Fichiers produits (pro/)

| Fichier | Contenu |
|---|---|
| `release-notes-v022-en.md` | Corps de release v0.2.2, prêt à coller (GitHub body) |
| `release-notes-v022-zh.md` | Même contenu factuel en chinois (posts ZH / section README_ZH si retenu) |
| `patch-readme-en-v022.md` | 4 blocs exacts pour documenter encoding_format + truncated + têtes + Chine au README EN |
| `checklist-thomas-lundi-14-12.md` | Les clics du matin, textes à coller inclus |

*Agent design — session Pro, 2026-12-13. Lecture seule hors pro/ respectée.*
