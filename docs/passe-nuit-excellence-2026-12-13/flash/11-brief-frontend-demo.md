# 11 — Brief frontend : playground de démonstration local (Jing-Embed)

**Rédigé :** 2026-12-13 (v2, enrichi de la vision « frontend parfait »). **Statut :** brief +
prompt GPT prêts ; intégration et critique visuelle dans la passe de jour (cible : 21/12,
lancement 22/12).
**Modèle cible de la délégation :** **GPT-6.3 Astra** (OpenAI, livré le 2026-12-11 — vérifier
le nom exact dans le compte de Thomas ; sources : release notes OpenAI du 11/12/2026, presse
du 12/12). Le harnais DSH n'expose que DeepSeek : la génération se fait **hors DSH**, dans
ChatGPT ; l'intégration se fait ici.
**Décision de périmètre :** ce que Thomas appelle « frontend » = **une page de démonstration
locale**, pas une UI produit multi-utilisateurs.

## 1. Périmètre exact

**C'est :** une page unique, servie par le binaire à `/demo/`, qui montre les trois têtes
bge-m3 (dense / sparse / ColBERT) et la fusion RRF sur une requête + 4 documents, avec les
latences et tailles de charge utiles **mesurées en direct**.

**Ce n'est pas :** une interface d'administration, un mode équipe (clés, profils, stats), un
site hébergé, une page d'authentification, un dashboard de métriques. Ces sujets-là restent
des produits séparés (v0.4+), à décider sur signaux réels.

## 2. Contraintes techniques qui décident du résultat

1. **Même origine obligatoire.** La page sera servie par Quarkus depuis
   `src/main/resources/META-INF/resources/demo/index.html` → `http://127.0.0.1:8848/demo/`.
   Elle appelle **des URLs relatives** (`/v1/embeddings`). Ouverte en `file://`, elle
   échouerait : l'origine `null` est refusée par la liste CORS fermée du serveur.
2. **Zéro ressource externe.** Pas de CDN, pas de Google Fonts, pas d'image distante, pas
   d'analytics. SVG inline uniquement. La page doit fonctionner dans un réseau chinois sans
   accès à Google.
3. **Pas de mots dans sparse/ColBERT.** L'API renvoie des **indices de vocabulaire** pour
   sparse et des **vecteurs par position de token** pour ColBERT — jamais les chaînes de
   tokens. La visualisation honnête est donc : « empreinte » (poids × indice de vocabulaire)
   et heatmap (positions de tokens). Ne jamais inventer des mots.
4. **Charges ColBERT énormes.** Un document de 512 tokens = **6,48 Mo de JSON** (mesuré le
   13/12). La démo limite les documents à ~160 caractères et affiche la taille réelle de
   chaque réponse.
5. **La démo est aussi un mini-banc.** Latence et payload réels affichés par tête :
   cohérent avec la doctrine « mesuré, pas promis ».

## 3. Contrat d'API exact (à donner tel quel au générateur)

| Endpoint | Corps | Réponse |
|---|---|---|
| `GET /v1/health` | — | `{"status":"ok","model":"…","dimension":1024}` |
| `POST /v1/embeddings` | `{"model":"bge-m3","input":["…"],"encoding_format":"float"\|"sparse"\|"multivector"}` | voir ci-dessous |
| dense (`float`, défaut) | — | `data[i].embedding` = 1024 floats ; `usage.prompt_tokens/total_tokens/truncated` |
| sparse | — | `data[i].sparse` = `[{"index":int,"value":float}, …]` indices croissants, valeurs > 0 |
| ColBERT (`multivector`) | — | `data[i].colbert` = `[[1024 floats], …]` ; `data[i].tokens` = K |
| Limites | ≤ 64 entrées dense/sparse, ≤ 16 ColBERT ; texte ≤ 16 384 car. ; 512 tokens max (flag `truncated`) | 400 `invalid_input` |
| Surcharge | — | 503 `overloaded` + `Retry-After` ; corps `{"error":{"code","message","type"}}` |

**Formules (identiques à `scripts/hybrid.mjs`, vérifiées par selftest) :**
- dense : cosinus = produit scalaire (vecteurs L2-normalisés) ;
- sparse : produit scalaire des couples partagés (score **non borné**) ;
- ColBERT : MaxSim = somme sur les tokens de requête du max des produits scalaires avec les
  tokens du document ;
- hybride : RRF **k = 60**, score = 1/(60 + rang_dense) + 1/(60 + rang_sparse), rangs 1-indexés,
  départage déterministe ; rerank ColBERT optionnel du top-K (jusqu'à 20 documents).

## 4. Ma vision d'un frontend « parfait » (à valider par Thomas)

**Principe :** la page est un **instrument de mesure**, pas une brochure. Elle rend visible
l'invisible : trois façons de lire le sens. La beauté naît de la clarté et de la tension,
jamais de la décoration.

**Concept : « le sonar des trois têtes ».** Hero calme en eau profonde : fond bleu nuit, une
ligne d'horizon fine, une baleine en trait continu (SVG inline), trois arcs de sonar étiquetés
dense / sparse / ColBERT. Parallaxe pointeur ≤ 4 px. Aucune image externe.

**Composition éditoriale, pas dashboard :** colonne gauche 38 % = requête + 4 documents
(cartes « spécimens ») ; droite 62 % = les panneaux de signal. Grand serif d'affichage pour le
titre (« Jing-Embed », « 鲸维 »), sans pour l'UI. Un sceau vertical « 鲸维 » en haut à droite.
Blancs généreux, grille fine, bordures 1 px avec un liseré interne.

**Les quatre visualisations (le cœur) :**
1. **Dense — jauge de profondeur :** une colonne fine par document qui se remplit ; le gagnant
   luit ; le score compte vers le haut.
2. **Sparse — constellation :** x = indice de vocabulaire (échelle log), y = poids ; les termes
   partagés requête↔document sont reliés par des lignes lumineuses. **Aucun mot affiché**
   (l'API ne les renvoie pas) — étiquette « vocabulary index ».
3. **ColBERT — heatmap de positions :** lignes = tokens de requête, colonnes = tokens du
   document ; le chemin max-sim est tracé en polyligne lumineuse ; survol = score. Au-delà de
   128 tokens, agrégation en blocs avec une note.
4. **RRF — cartes de classement :** chaque carte montre les contributions par tête (petites
   barres empilées) ; le classement se réordonne avec une animation FLIP quand on active ou
   désactive le rerank ColBERT.

**Les animations qui ont un sens (oui, mais signées) :**
- **pulsation sonar** au lancement du calcul (une seule, ~700 ms) ;
- **ligne de scan** qui balaie la heatmap pendant le calcul ;
- **croissance des barres** avec un léger ressort (une seule fois) ;
- **count-up** des scores et des latences ;
- **FLIP** sur les cartes RRF au changement de rerank ;
- **halo de consensus** quand les trois têtes placent le même document en tête (et marqueur
  « désaccord » sinon) — c'est l'animation qui explique le produit.
Règles : 180-260 ms pour l'UI, 600-900 ms pour les révélations, stagger 60 ms,
`cubic-bezier(0.22,1,0.36,1)` ; transform/opacity/filter uniquement ; 60 fps ;
`prefers-reduced-motion` = états instantanés + fondus ≤ 120 ms. **Une animation qui
n'explique rien est un défaut.**

**Interaction :** Entrée = lancer, 1/2/3 = basculer les têtes, R = relancer, L = langue.
Mobile : onglets Dense/Sparse/ColBERT + bouton « Run » collant. Desktop : côte à côte.

**États :** repos, calcul, serveur éteint (commande exacte pour le démarrer), 400 (modèle sans
têtes), 503 (compte à rebours Retry-After), entrée vide. Microcopie honnête : « unbounded
score », « vocabulary indices », « measured 2026-12-13 · 135 ms · 1.0 KB ».

**Le test « parfait vs joli » :** les chiffres correspondent à l'API ; le classement correspond
à `scripts/hybrid.mjs` ; la page fonctionne hors ligne ; zéro erreur console ; clavier OK ;
375 px sans débordement ; elle reste belle **sans animation** et **sans serveur** (état
d'erreur soigné). C'est ça, la qualité.

**À éviter absolument :** dashboard SaaS à cartes arrondies, dégradés violets, emoji-icônes,
« AI sparkles », barres de chargement factices, confettis, parallaxe gratuite, glassmorphism
à outrance, données inventées, mots affichés pour sparse/ColBERT.

## 5. Processus de délégation (génération GPT → intégration ici)

1. **Thomas** colle le prompt §6 dans **GPT-6.3 Astra** (ChatGPT). Objectif : **un fichier HTML
   complet**. (Le harnais DSH n'expose que DeepSeek ; voir `12-integration-gpt-dsh.md` pour un
   usage de GPT *dans* DSH via Codex — non nécessaire pour le frontend.)
2. **Ici** : j'intègre à `src/main/resources/META-INF/resources/demo/index.html`, je construis,
   je sers `/demo/`, et je **capture des screenshots** (Chrome/Edge headless, installés) aux
   largeurs 375 / 768 / 1440, avec `?sample=1` pour l'auto-exécution.
3. **Boucle de critique visuelle** : je regarde les captures, je liste les défauts (hiérarchie,
   contraste, densité, alignements, états d'erreur), je renvoie un correctif ciblé — 2 à 3
   itérations maximum, timebox 3 h.
4. **Filet de sécurité** : je peux produire une V0 moi-même si GPT est indisponible ou si le
   rendu déçoit ; le brief et les tests restent les mêmes.
5. **Gel** : page validée, build + tests, tag v0.2.3 si embarquée dans le jar, mention
   « local playground at /demo/ » dans les notes de release.

**Critères d'acceptation (mesurables) :**
- aucun `http://`/`https://`/`//cdn` dans le fichier (grep = 0) ;
- page servie à `/demo/` → 200 ; 3 têtes + RRF calculés sur la requête + 4 documents ;
- chiffres cohérents avec `scripts/hybrid.mjs` sur les mêmes textes (même classement RRF) ;
- captures 375/768/1440 sans scroll horizontal ; contraste AA ; navigation clavier ;
- états erreur testés : serveur éteint, 400, 503 ;
- `?selftest=1` → PASS sur cosinus, RRF, MaxSim (fixtures calculées à la main) ;
- aucun appel réseau hors localhost (la page fonctionne serveur coupé pour l'UI, erreurs
  propres) ; aucun texte utilisateur persisté.

## 6. Prompt GPT prêt à coller (GPT-6.3 Astra)

```text
ROLE
You are a senior product designer and front-end engineer. Deliver ONE self-contained HTML
file for a local demo page. Design quality is criterion #1; exact API behaviour is #2; no
build step, no framework, no external request.

PRODUCT
Jing-Embed 鲸维 is a local embedding server (bge-m3 int8, 1024 dims) with an
OpenAI-compatible REST API and three output heads:
- dense: semantic similarity (cosine);
- sparse: lexical weights (dot product, unbounded score);
- ColBERT/multivector: one 1024-d vector per token, MaxSim late interaction.
It runs at http://127.0.0.1:8848. Your page will be served by the same app at /demo/ and
must call RELATIVE URLs (/v1/...). It must work fully offline: zero external requests (no
CDN, no Google Fonts, no remote images, no analytics). Inline SVG only.

CONCEPT
"The sonar of three heads": the page is a scientific instrument, not a SaaS dashboard.
Deep-ink ocean, one continuous-line whale (inline SVG), three sonar arcs labelled
dense / sparse / ColBERT. Calm, precise, luminous. Beauty through clarity and tension.

ART DIRECTION
- Palette: bg #070b14; panel #0d1524; text #e6edf7; muted #8aa0b8; dense = cyan #38bdf8;
  sparse = amber #fbbf24; colbert = rose #fb7185; hybrid = teal #2dd4bf.
- Type: system stack including "Noto Sans SC", "Microsoft YaHei", "PingFang SC"; a display
  serif (Georgia fallback) for the hero. No webfonts.
- Layout: editorial asymmetry — left 38% query + 4 specimen cards, right 62% signal panels;
  hero above; a vertical 鲸维 seal top-right; generous whitespace, thin grid, 1px luminous
  borders. Mobile stacked; tabs for the three heads; sticky Run bar.
- Responsive at 375/768/1440; no horizontal scroll.
- Accessibility: semantic HTML, labels, focus-visible, AA contrast, keyboard, ARIA text
  alternatives for charts.
- Performance: < 250 KB, no layout shift, AbortController, cleanup.

API (exact; do not invent fields)
GET /v1/health -> {"status":"ok","model":"...","dimension":1024}
POST /v1/embeddings, body {"model":"bge-m3","input":["..."],"encoding_format":"float"|
"sparse"|"multivector"}:
  float: data[i].embedding = 1024 floats; usage {prompt_tokens,total_tokens,truncated}
  sparse: data[i].sparse = [{"index":int,"value":float}, ...] ascending, values > 0
  multivector: data[i].colbert = [[1024 floats], ...], data[i].tokens = K
  limits: 64 entries (float/sparse), 16 (multivector); texts <= 16384 chars; 512 max tokens
  (truncated flag); errors {"error":{"code","message","type"}}; 503 may include Retry-After.
  ColBERT responses are large: keep demo docs <= 160 characters; display the payload size.

DEMO BEHAVIOUR
- Pre-filled: 1 query + 4 docs, multilingual (FR query, EN/ZH docs) illustrating: exact
  model/reference match (sparse wins), semantic paraphrase (dense wins), near-miss, unrelated.
- Run: fetch float for query+docs in one batch, then sparse, then multivector (batch <= 16);
  compute client-side: dense cosine; sparse dot (label "unbounded"); ColBERT MaxSim = sum
  over query tokens of max dot with doc tokens; hybrid RRF k=60 over dense and sparse ranks
  (1/(60+rank)), optional ColBERT rerank toggle.
- Visualizations:
  dense: depth-gauge columns per document, winner glows, score counts up;
  sparse: constellation (x = vocabulary index log scale, y = weight), shared terms linked
  between query and doc — NO word labels, label it "vocabulary index";
  ColBERT: token-position heatmap (query rows x doc columns) with the max-sim path drawn as
  a luminous polyline; above 128 tokens aggregate into blocks with a note;
  hybrid: ranking cards with per-head contribution bars; cards reorder with a FLIP animation
  when the ColBERT rerank is toggled.
- Show measured per-head latency (ms) and payload size (KB) from the actual calls; model
  name; truncated flags. Footer: "measured, not promised".
- States: idle, loading, server-offline (show the exact start command), 400 (model without
  heads), 503 with Retry-After countdown, empty input.
- URL params: ?sample=1 auto-runs (for screenshots); ?selftest=1 runs 3 hand-computed
  fixtures for cosine/RRF/MaxSim and prints PASS/FAIL in the page.
- EN/ZH language toggle (FR optional), in-memory only; no localStorage of user text; no
  analytics.

MOTION (signed, not decorative)
- One sonar pulse when a run starts (~700 ms); a scan line sweeping the heatmap while
  computing; bars grow once with a tiny spring; scores and latencies count up; FLIP reorder
  of the ranking cards; a "consensus halo" when all three heads agree on the top document
  (and a "disagreement" marker otherwise) — this animation explains the product.
- Timing: 180-260 ms UI, 600-900 ms reveals, 60 ms stagger, cubic-bezier(0.22,1,0.36,1);
  animate transform/opacity/filter only; 60 fps.
- prefers-reduced-motion: instant states + fades <= 120 ms. The page must still look perfect
  with animations disabled — that is a hard requirement.

AVOID
SaaS dashboard cards, purple gradients, emoji icons, "AI sparkles", fake loading bars,
confetti, gratuitous parallax, glassmorphism overload, invented data, word labels for
sparse/ColBERT.

DELIVERABLE
- ONE complete HTML file in a single code block (inline CSS + JS, inline SVG only), plus a
  5-line design rationale. No prose outside the code block.
- Quality bar: looks like a $10k product page; consistent spacing scale; legible charts with
  titles and units; no console errors; graceful with 0-4 docs; beautiful without animation.
```

## 7. Ce qui reste à décider par Thomas

- Valider ou corriger la direction artistique (§4) avant de lancer GPT-6.3 Astra.
- Confirmer que la page est **embarquée dans le binaire** (`/demo/`) et non servie séparément.
- Confirmer que le playground est **local uniquement** (pas de vitrine publique au lancement).
