# 06-corrections-proposees.md — Correctifs et évolutions issus de la mission (gel 22/12 respecté)

> **Auteur :** lead (fil « Champion »), 2026-12-19 21:15 Europe/Paris.
> **Règle tenue :** le binaire v0.2.3 reste GELÉ jusqu'au 22/12 — les correctifs de code
> ci-dessous sont PRÉPARÉS et datés, PAS appliqués. Les seules corrections appliquées
> aujourd'hui sont celles de la section 1 (dossier de mission uniquement).

---

## 1. Appliquées aujourd'hui (2026-12-19 soir, périmètre mission)

| # | Correction | Preuve / validation |
|---|---|---|
| A1 | `campagne/sonde-multivector.mjs` : le drapeau `truncation512` (test exact `==512`) MASQUAIT la troncature int8 à 511 tokens → renommé `truncated` avec seuil `>= 511` (511 int8 / 512 fp32 = deux valeurs d'une même troncature). | `node --check` OK + re-application du nouveau test aux deux sondes réelles sauvegardées : int8 → [false, false, **true**] (511) ; fp32 → [false, false, **true**] (512) — comportement correct sur données mesurées. |
| A2 | `04-rejeu-variantes.md` §8.3 : ajout d'un pointeur « CORRIGÉ le jour même par le §9 » (le constat « dense-only » était une mauvaise lecture du 400, pas une propriété de l'export). | Édition datée, historique du §8 conservé. |
| A3 | `.tmp/` (reliquat pip) : diagnostic de permissions exécuté (script ACL dédié) — verdict **NOT_THIS_CLASS** : permissions saines (FullControl de l'utilisateur sur toute la chaîne, aucune entrée de paquetage étrangère), le refus de suppression vient de la restriction d'effacement du sandbox DSH (attendue). | Rapport JSONL consigné `data/acl-recovery/`. À supprimer à la main dans l'Explorateur Windows (hors DSH), sans urgence. |

---

## 2. Proposées pour après le gel (22/12, avec ton GO) — code serveur

### C1 — Rendre visible la troncature multivector (spéc v03 Q8, confirmée par la mission)
- **Preuve (datée) :** sonde 13:47 (int8) : 4 500 caractères → **511** tokens servis, HTTP 200, zéro avertissement ; sonde 20:09 (fp32) : **512** tokens, idem.
- **Fix proposé :** champ `usage.truncated` (le compteur `tokenCounts` existe déjà) sur `encoding_format=multivector`, comme prévu par la spec v03 Q8 — ou 400 explicite au-delà du plafond si on préfère la stricte ; au minimum, le documenter au README.

### C2 — Vecteur nul terminal servi en int8 (textes courts)
- **Preuve :** sonde 13:47 : sur 4 et 14 tokens, le dernier vecteur servi est **nul** (norme 0), int8 seulement ; le fp32 n'en a pas. Effet de classement mesuré sur banc-zh : **nul** (dropZ ≡ raw) — c'est de la propreté de surface, pas une urgence qualité.
- **Fix proposé :** resserrer la découpe des tokens réels au masque d'attention exact (le slot de padding/EOS ne doit pas être servi comme vecteur).

### C3 — Message 400 « available heads » trompeur
- **Preuve :** 19:58, binaire gelé + export a-ivanovitch : 400 « available heads: [DENSE] (the official fp32 BAAI/bge-m3 serves dense only) » alors que le graphe contenait bien `dense`/`sparse`/`colbert` (coût réel : ~40 min d'analyse pour comprendre que c'était un écart de NOMS).
- **Fix proposé :** lister dans le message les noms de sorties RÉELS du graphe (ex. « available heads: [DENSE] — model outputs: dense, sparse, colbert ») ; le texte « the official fp32 BAAI… » est hors sujet quand le modèle chargé n'est pas BAAI.

### C4 — Crash client des outils de campagne sur réponse 400
- **Preuve :** phase 5 (19:58) : après le 400 sparse, le processus node d'`eval-zh.mjs` s'arrête sur une assertion libuv (exit 0xC0000409) au lieu d'une sortie propre.
- **Fix proposé (outils, pas binaire) :** sortie propre avec le corps du 400 en stderr + code de sortie 2 ; et `campagne-fp32.ps1` : écrire la méta MÊME en échec (la phase 5 n'a laissé aucune méta).

---

## 3. Proposées pour après le gel — qualité de code / outils

### C5 — Factoriser le scoring partagé
- **Constats :** `maxSim`/`sparseDot`/`denseDot`/`rankBy` sont dupliqués entre `scripts/hybrid.mjs`, `campagne/eval-zh.mjs` et `campagne/eval-zh-variants.mjs` (3 copies). La mission a dû vérifier manuellement que les copies restaient identiques (contrôle meanq).
- **Fix proposé :** un module unique (ex. `scripts/eval/scoring.mjs`) importé par les trois, avec le même selftest qu'aujourd'hui — supprime le risque de divergence silencieuse.

### C6 — Banc-zh : solder les 3 paires non conformes au protocole §6
- **Preuve (datée) :** paire 10 confirmée par Thomas ; paires **14 et 16 non tranchées** (« je ne sais pas », 2 tours, 2026-12-19) ; paire **24 contestée** (Thomas maintient que le doc 71 répond — le label 70 du banc est contredit).
- **Fix proposé (protocole banc-zh.md §6.6 : « au-delà d'un aller-retour, on fige ce qui est confirmé et on retire ce qui ne l'est pas ») :** retirer ou réécrire les paires 14, 16, 24 du `banc-zh.json` ; re-mesurer les agrégats après correction (les chiffres 23/26 · 26/26 · 22-23/26 seront alors à re-dater) ; la décision 05 reste valable dans son raisonnement mais les réserves §8 deviendraient caduques.

---

## 4. Proposées pour après le gel — documentation & git

### C7 — Appliquer les deux textes d'avertissement du 05-decision §7
`docs/recette-hybride.md` §7 (Limites honnêtes) + README EN/ZH : « le rerank ColBERT MaxSim est expérimental — mesuré 22/26 (int8) et 23/26 (fp32) contre 26/26 pour le RRF k=60, le 2026-12-19 » + lien vers le rapport. Textes exacts déjà rédigés au §7 du 05.

### C8 — Committer `docs/passe-qualite-hybride-2026-12/`
Le dossier est non suivi ; dès que C7 renvoie vers lui depuis le README, il DOIT être committé (sinon 404 sur un clone — même piège que `docs/passe-code-2026-12-14/`, toujours non committé au 19/12 : à solder dans la même fournée).

### C9 — Rappels hors de mon périmètre
- `README_ZH.md` lignes 42-46 (hf-mirror « prévu v0.2.2 ») et 250-251 (mémoire 1,1-1,3 Go) : session ZH, avant le gel 21/12.
- Chantier « worker rerank dédié » (head-of-line, T20) : maintenu, motivation reformulée par la décision 05 (« option expérimentale sans famine », plus « promesse de qualité »).

---

## 5. Délibérément NON modifié (et pourquoi)

| Élément | Raison |
|---|---|
| `scripts/hybrid.mjs` (formule MaxSim) | La recette est la formule du papier (ColBERT v1/v2, littérature 03 §1-2) ; aucune des 12 variantes mesurées ne la bat sur l'int8 livré. |
| Binaire v0.2.3 / tout `src/` | Gel jusqu'au 22/12 (mission + mémoire projet). |
| `banc-zh.json` (labels 14/16/24) | Gel + exigence de re-jugement (C6 propose la suite, pas l'application). |
| Rapports 01-04 (contenu historique) | Règle du projet : les preuves datées ne se réécrivent pas — seuls les pointeurs de correction (A2) s'ajoutent. |
