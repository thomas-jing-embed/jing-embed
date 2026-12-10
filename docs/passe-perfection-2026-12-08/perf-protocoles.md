# Passe perfection 2026-12-08 — Axe PERFORMANCE : protocoles exécutables (perf-protocoles)

**Agent :** perf-protocoles (vague 1, statique). **Date :** 2026-12-08 (~23:55+01:00).
**Règle respectée :** agent 100 % statique — lecture seule du code, AUCUN serveur lancé, AUCUNE mesure,
`.bench-lock` jamais touché (ni lu ni écrit par mes commandes). Écritures limitées à
`docs/passe-perfection-2026-12-08/` (ce rapport + `data/`). Aucun fichier existant modifié
(les harnais de nuit et du jour sont copiés/réutilisés, jamais réécrits).
**Chaque fait = date + source.** Les commandes de mesure ci-dessous sont à exécuter par le lead ou
l'agent `perf-comparatif` (vague 2) sous `.bench-lock`, campagne auto-contenue en UN appel pwsh
(règle lead du 2026-12-08), jamais de kill-all java.

**Sources lues (obligatoires, ne rien contredire) :**
`docs/passe-jour-2026-12-08/agent-26-perf-plan.md` (plan ordonné items 0-8, §7 ordre final) ;
`docs/passe-jour-2026-12-08/agent-24-comparatif.md` (1re passe comparative) ;
`docs/audit-nuit-2026-12-07/agent-14.md` (protocole de nuit : 3 reps, warmup 50, open-loop) ;
`docs/audit-nuit-2026-12-07/perf-methode.md` (protocole officiel + bench.js v2) ;
`docs/audit-nuit-2026-12-07/perf-recherche-comparative.md` (dossier concurrentiel, SIGILL AVX-512 TEI, versions épinglées) ;
`scripts/bench.js` (v2, instrument officiel) ; `docs/passe-perfection-2026-12-08/00-plan-de-session.md` (cadre de la passe).
Sources de code vérifiées : `ErrorMappers.java` (l.33 `Retry-After: 5` fixe), `DynamicBatchingEngine.java`
(file 256, wait 60 s, max-batch 64, ouvrier unique), `application.properties` (batching), `agent-33-polish.md` §5.2
(spec 503 à causes), `profil-solo-134ms.md` (agent-25 : item 0 fait).

---

## 1. Synthèse (verdicts courts)

1. **M1 livré et validé** : `data/bench-mixte-tokens.mjs` = copie corrigée du harnais de nuit avec export
   de `usage.prompt_tokens` réel (anomalie n°3 d'agent-26 §6). Validé par un RUN RÉEL minimal
   (2026-12-08T23:52:38+01:00, serveur absent → 2× ECONNREFUSED propres, module chargé, imports ESM OK,
   parsing OK, JSON complet, exit 0). Validation HTTP complète : pendant la campagne (règle : pas de serveur ici).
2. **M2 livré** : `data/capture-503-retry.mjs` (drain open-loop N=800 à 12 req/s, capture par-requête de
   `Retry-After` + corps 503 + retentée docile unique). `scripts/bench.js` v2 **ne capture pas les en-têtes**
   (vérifié : `sendOne` lit statut+corps, jamais `res.headers` — bench.js l.75-96) ; le harnais du jour
   `agent-26-svc.mjs --mode drain` ne garde que les valeurs distinctes, sans corps ni retry → harnais dédié justifié.
   Validé par run réel (3× ECONNREFUSED propres, exit 0) après correction d'un bug du chemin d'erreur trouvé
   PAR cette validation (`drainAfterLastEmissionS` négatif quand aucune réponse n'arrive).
3. **M3 rédigé** : protocole avant/après complet de la segmentation (calibration des tokens réels, lot mixte
   T3a, preuve F11 T3b, équité/aging T3c, contre-validation ±5 %, porte de régression c16/c64 ±5 %).
   Point d'implémentation décisif explicité : **les buckets doivent opérer au niveau TEXTE** (une requête
   mixte voit ses textes répartis entre lots) — sinon le critère p50(7,1) ≤ 1,5×p50(8,0) est inatteignable.
4. **M4 vérifié sur place** (2026-12-08T23:48-23:51) : zip Ollama v0.40.21 présent, 1 742 541 101 o, SHA-256
   = digest officiel GitHub ✔ ; fastembed 0.9.1 en pydeps local (pas en pip), modèle NON téléchargé, et
   **« Qdrant/bge-m3 » = 404 sur HF à cette date** (point bloquant à trancher en vague 2) ; checkpoint torch
   partiel (1 072 484 626 / 2 271 145 830 o = 47,2 %) ; export ONNX fp32 BAAI DÉJÀ complet en cache
   `.models/BAAI-bge-m3/` (4 SHA-256 recalculés ce soir, cohérents avec la nuit) ; `wsl -l -v` →
   E_ACCESSDENIED depuis le sandbox (à revérifier hors sandbox) ; Docker Desktop présent.
5. **M5** : item 0 FAIT (agent-25) ; items 1 et 3 = protocoles prêts ici ; items 2/5/6/7 = doc + petits
   correctifs au lead ; items 4/8 = après item 0 (détail §6).

---

## 2. M1 — Harnais mixte corrigé : `data/bench-mixte-tokens.mjs` (fait + validé)

**Quoi.** Copie de `docs/audit-nuit-2026-12-07/data/bench-mixte.mjs` (SHA de nuit `b0a6579c…b53f916`,
agent-14 §10) vers `docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs`, avec :

- **export de `usage.prompt_tokens` réel** (anomalie n°3 d'agent-26 §6) : champs JSON
  `usage.promptTokensTotal`, `usage.promptTokensFirstLot`, `usage.promptTokensDistinct`,
  `usage.promptTokensCoherent` (doit être `true` : tous les lots sont identiques par construction) ;
- **libellés neutres** : le court n'est plus étiqueté « 28t » — avec la révision épinglée il fait
  **29 tokens réels** (agent-26 F20, mesuré 2026-12-08) ; le long (2048 caractères) doit être
  **recalibré** car le tokenizer a changé avec l'épinglage (la nuit mesurait 37 pour le court) ;
- `mix: { court, long }` au lieu de `short28t/long512t`.

Sémantique inchangée (boucle fermée, latence APRÈS lecture du corps, p50/p90/p95/p99/max, `--mix`,
`--requests`, `--concurrency`, `--warmup`, `--timeout`, `--json`). ESM pur : `import os from 'node:os'`,
**aucun require** (leçon mémoire : require + top-level await = `ERR_AMBIGUOUS_MODULE_SYNTAX` au run).

**Validation (2026-12-08T23:52:38+01:00, machine consignée, serveur volontairement absent).**
```powershell
node --check docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs          # exit 0 (syntaxe seule)
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 8,0 --requests 2 --concurrency 1 --warmup 0 --timeout 3000 --json
# → exit 0 ; JSON complet ; measuredOk 0 ; errors 2 (« ECONNREFUSED » attendu) ; usage.* vides mais présents ;
#   parsing de --mix 8,0 correct (mix {court:8, long:0})
```
Preuve brute : `data/m1-validation-run.json` + `data/m1-validation-run.stderr.txt`. **La validation
HTTP complète (200 + usage réel) se fera pendant la campagne comparative** — un harnais se valide par
exécution, pas par `--check` (leçon 2026-12-07) ; sans serveur, l'échec-propre réseau est la seule
exécution honnête possible.

**Commande de calibration à jouer dès le premier serveur de campagne :**
```powershell
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 1,0 --requests 1 --warmup 0 --json
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 0,1 --requests 1 --warmup 0 --json
# → lire usage.promptTokensFirstLot : court attendu 29 ; long attendu 512 ± 2 (sinon ajuster LONG
#   à ~4 car./token avant toute mesure de segmentation).
```

---

## 3. M2 — Protocole Retry-After A/B (item 1 d'agent-26, avant jour J)

**Base de vérité (datée).** Vidange réelle à 12 req/s : **31-34 s** (nuit 2026-12-07, 3 passes stables,
agent-14 §3 ; agent-26 F14). `Retry-After: 5` fixe aujourd'hui (`ErrorMappers.java` l.33, vérifié
2026-12-08). Service d'un lot plein de 64 textes : **8,89 s mesurés le jour** (agent-26 F3) / 7-8,5 s la nuit.

**Ce que le correctif du lead doit produire (ancrages code, vérifiés aujourd'hui) :**
`InferenceBusyException` (3 points d'émission : `DynamicBatchingEngine.java` l.94-98 file pleine/char-limit/!running,
l.101-103 wait-timeout, l.194+l.205 erreur ouvrier/arrêt) doit porter une **cause** (`queue_full` /
`wait_timeout` / `shutting_down`, nommage agent-33 §5.2) et une valeur
`Retry-After = max(5, ceil((queuedTexts + inflight) / maxBatch) × batchServiceRecent)` **bornée 60 s**
— il faut donc exposer la profondeur de file en TEXTES + un service récent par lot (EWMA) depuis
`DynamicBatchingEngine` (la file expose `size()` en requêtes, pas en textes — compteur à ajouter).
`ErrorMappers.busy` (l.30-40) mappe la cause vers le corps `{"error":{"message","type","code"}}`
(`code` = cause, `type: server_error` conservé — agent-33 T503.5). Le 503 du rate-limit nginx reste
SANS `Retry-After` (discriminateur client, agent-33 §5.2 point 7).

**Harnais dédié** (bench.js ne capture pas les en-têtes — vérifié) :
`docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs`
— émetteur open-loop découplé à `--rate`, par requête : statut, `Retry-After` (ou null), corps 503
tronqué (cause), latence depuis l'instant prévu ; vidange après dernière émission ; `--retry-docile` =
une retentée unique par 503 après le délai annoncé (parse secondes OU date HTTP ; en-tête absent →
repli 5 s signalé `absent-5s-fallback`). Validé par run réel 2026-12-08T23:52:49 (3× ECONNREFUSED
propres, exit 0) — le chemin 503+retry ne s'exerce qu'en campagne.

**Pas-à-pas (à exécuter AVANT l'implémentation, puis rejouer APRÈS) :**

```powershell
# 0) Campagne auto-contenue : verrou + serveur + mesures + kill de SON PID + libération (règle lead).
#    Commandes exactes du protocole (perf-methode.md §7, mises à jour règle « tuer SON pid ») :
#    while (Test-Path '.bench-lock') { Start-Sleep 5 }; New-Item -ItemType File .bench-lock | Out-Null
#    java --% -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -Djingembed.model.dir=C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models -jar target\quarkus-app\quarkus-run.jar
#    … attendre GET /v1/healthz = 200, puis warmup serveur :
node scripts/bench.js --concurrency 16 --requests 50 --warmup 0 --json     # chauffe JIT (p99 fiable)

# 1) R0a — drain PUR, ×3 (sans retry : comparable à la vidange nuit 31-34 s)
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --json > docs/passe-perfection-2026-12-08/data/m2-r0a-drain-rep1.json
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --json > docs/passe-perfection-2026-12-08/data/m2-r0a-drain-rep2.json
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --json > docs/passe-perfection-2026-12-08/data/m2-r0a-drain-rep3.json

# 2) R0b — drain AVEC retentée docile, ×3
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --retry-docile --json > docs/passe-perfection-2026-12-08/data/m2-r0b-retry-rep1.json
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --retry-docile --json > docs/passe-perfection-2026-12-08/data/m2-r0b-retry-rep2.json
node docs/passe-perfection-2026-12-08/data/capture-503-retry.mjs --rate 12 --requests 800 --retry-docile --json > docs/passe-perfection-2026-12-08/data/m2-r0b-retry-rep3.json

# 3) Cross-check facultatif avec le harnais du jour (valeurs distinctes + vidange) :
node docs/passe-jour-2026-12-08/data/agent-26-svc.mjs --mode drain --rate 12 --requests 800 --json > docs/passe-perfection-2026-12-08/data/m2-r0c-crosscheck.json
```

**Ce qu'on extrait du JSON (champs exacts de `capture-503-retry.mjs`) :**

| Champ | AVANT correctif (attendu) | APRÈS correctif (critère) |
|---|---|---|
| `statusCounts["503"]` | > 0 obligatoire (N=800 : la file 256 se remplit ; 0 rejet = run invalide → monter N à 1200) | > 0 (même exigence) |
| `retryAfterValues` | `["5"]` partout | toutes ∈ [5, 60] ; cohérentes avec la formule (file pleine ≈ ceil(320/64)=5 × 8,89 s ≈ **44 s**) |
| `causes503` (corps) | `{"error":{"code":"overloaded",…}}` | `code` = `queue_full` (majorité) / `wait_timeout` / `shutting_down` |
| `drainAfterLastEmissionS` (R0a) | **31-34 s** (base de vérité nuit) | 31-34 s ± 5 % (le correctif ne doit pas changer la capacité) |
| `retryDocileSummary` (R0b) | `retriesOk ≈ 0` (5 s ≪ vidange → re-503 massif : c'est l'incohérence à documenter) | **`retries > 0` ET `retriesFailed == 0`** |

**Critère de succès (le critère du lead, 00-plan-de-session) : « 100 % des retentées dociles réussissent
après le délai annoncé »** = `retryDocileSummary.retriesFailed == 0` avec `retries > 0`, sur les 3 reps.
Plus : bornes [5, 60] tenues, vidange inchangée ±5 %, causes distinguées (queue_full en e2e ;
wait_timeout/shutting_down couverts par les tests unitaires T503.2-T503.4 d'agent-33 — déclencher
wait_timeout en e2e exigerait ~60 s d'attente, inutile). Budget : 6 runs × ~110-140 s + warmup ≈ 15 min.
Rappels de protocole : 3 reps (CV 70 % sous le genou), machine + commande + JSON brut par chiffre,
`maxDriftMs < 50 ms` pour tout run open-loop publié.

---

## 4. M3 — Protocole segmentation (item 3 d'agent-26, après lancement ; le gros gain)

**Ce que l'implémentation doit produire (ancrages, vérifiés 2026-12-08) :** dans
`DynamicBatchingEngine.runLoop` (l.125-208) : (1) `max-batch-tokens` (ex. **1024**, borne le travail
d'un lot en TOKENS — borne le padding et l'arène du run, aujourd'hui 64×512=32 768 possibles) ;
(2) **buckets de longueur {≤64, ≤128, ≤256, ≤512} au niveau TEXTE** : au drainage, l'ouvrier groupe les
textes d'un même bucket ; les incompatibles attendent le tour suivant (généralise le `spillover` l.130) ;
(3) **anti-starvation aging 250 ms** : un texte attendu > 250 ms rejoint n'importe quel lot ; FIFO
intra-bucket, aging inter-bucket. ⚠ **Conséquence d'implémentation décisive : les buckets opèrent au
niveau TEXTE, pas requête** — une requête mixte (7 courts + 1 long) voit ses textes répartis entre lots
et sa future se complète quand TOUS ses textes sont servis. Sans cela, le critère p50(7,1) ≤ 1,5×p50(8,0)
est inatteignable (le lot mixte resterait dans le bucket long et paierait le padding ×13,6).
(4) Option produit recommandée (agent-26 item 3 point 3) : troncature 512 t NON silencieuse
(`usage.truncated` / log WARN) — le harnais M1 la rend visible (tout compte < attendu = troncature).

**Pas-à-pas (AVANT implémentation, puis rejouer APRÈS, mêmes commandes) :**

```powershell
# P3 — calibration (obligatoire, le tokenizer a changé avec l'épinglage — F20) :
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 1,0 --requests 1 --warmup 0 --json
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 0,1 --requests 1 --warmup 0 --json
#    → court = 29 t attendu ; long = 512 t ± 2 (sinon ajuster LONG avant tout).

# S1 — lot mixte, ×3 reps (ordre intercalé pour décorréler la dérive thermique) :
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 8,0 --requests 20 --concurrency 4 --warmup 5 --json > docs/passe-perfection-2026-12-08/data/m3-s1-mix80-repN.json
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 7,1 --requests 20 --concurrency 4 --warmup 5 --json > docs/passe-perfection-2026-12-08/data/m3-s1-mix71-repN.json
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 4,4 --requests 20 --concurrency 4 --warmup 5 --json > docs/passe-perfection-2026-12-08/data/m3-s1-mix44-repN.json
node docs/passe-perfection-2026-12-08/data/bench-mixte-tokens.mjs --mix 0,8 --requests 20 --concurrency 4 --warmup 5 --json > docs/passe-perfection-2026-12-08/data/m3-s1-mix08-repN.json

# S1c — contre-validation de l'instrument (même serveur, même moment, ×3) :
node scripts/bench.js --batch 8 --requests 20 --concurrency 4 --warmup 5 --json

# S2 — preuve F11 (requêtes SÉPARÉES, harnais du jour réutilisé tel quel) :
node docs/passe-jour-2026-12-08/data/agent-26-seg.mjs --mode solo7  --pairs 4 --json
node docs/passe-jour-2026-12-08/data/agent-26-seg.mjs --mode solo1  --pairs 4 --json
node docs/passe-jour-2026-12-08/data/agent-26-seg.mjs --mode merged --pairs 4 --json
node docs/passe-jour-2026-12-08/data/agent-26-seg.mjs --mode offset --offset-ms 100 --pairs 4 --json
#    ×3 reps (solo7/solo1 = références ; merged = le scénario qui fusionne 3/4 aujourd'hui).

# S3 — porte de régression (max-batch-tokens peut réduire les lots de courts :
#      64×29 = 1856 > 1024 → lots de ~35 courts) :
node scripts/bench.js --concurrency 16 --requests 512 --warmup 50 --json   # ×3 avant ET après
node scripts/bench.js --concurrency 64 --requests 512 --warmup 50 --json   # ×3 avant ET après
```

**Critères chiffrés (après implémentation, chiffres de référence datés 2026-12-08 jour / nuit) :**

1. **T3a (agent-26 item 3)** : p50(7,1) ≤ **1,5 ×** p50(8,0) — objectif mur ≈ **5,9 s** (le mur
   mesuré vaut 25,4 s le jour, 56,9 s la nuit) ; p50(0,8) après ≤ **1,2 ×** p50(0,8) avant (les longs
   purs ne régressent pas) ; `usage.promptTokensCoherent: true` sur tous les runs.
2. **T3b (preuve F11, équité)** : p50 courts `merged` ≤ **1,5 ×** p50 courts `solo7` (réf. jour 1488 ms
   → ≤ 2232 ms) ; p50 long `merged` ≤ **1,2 ×** p50 long `solo1` (réf. jour 4400 ms → ≤ 5280 ms) ;
   mur `merged` ≤ 6 s ; `offset 100` stable ≈ 5,9 s.
3. **T3c (aging)** : tests unitaires aging ≤ 250 ms exigés à l'implémentation ; en e2e, le critère
   « long ≤ 1,2× » du point 2 EST la preuve d'absence de famine.
4. **Contre-validation** : médianes poolées sur 3 reps de `bench.js --batch 8` vs `bench-mixte 8,0`
   dans **±5 %** (nuit : ratio 0,91 — hors ±5 % strict mais dans la variance inter-reps ±10 % ;
   publier le ratio tel quel, cible ±5 %).
5. **Porte de régression** : c16/c64 après ≤ **1,05 ×** avant. Si c64 dégrade > 5 %, re-tuner
   `max-batch-tokens` (1024 → 1536 → 2048) et rejouer S1+S3.

Budget : ~20 runs ≈ 25-35 min. Rappels : 3 reps (CV 70 %), warmup 50 pour tout p99, machine calme
consignée, JSON brut par run, `.bench-lock` en UN appel pwsh.

---

## 5. M4 — État des lieux des outils de la comparative (vérifié localement, 2026-12-08T23:48-23:51+01:00)

Toutes les commandes et sorties datées sont dans `data/perf-protocoles-outils.json`. Résumé :

| Outil | État vérifié le 2026-12-08 | Preuve |
|---|---|---|
| **Ollama v0.40.21** (zip portable) | ✅ présent : 1 742 541 101 o ; **SHA-256 = digest officiel GitHub** `fa72024c5e…264130` (API releases, fetch 23:51) | Get-FileHash 23:48:37 |
| **fastembed 0.9.1** | wheel local (150 228 o, SHA `95042ac7…`) + installé en **pydeps local** `data/pydeps/fastembed` (PYTHONPATH) ; NI dans le python système 3.13.1 (`C:\Python313`) NI en pip du python bundled DSH 3.12.14 ; **modèle NON téléchargé** (aucun cache fastembed/HF) | Get-Command python, pip show, listing cache 23:48-23:49 |
| **« Qdrant/bge-m3 »** | ⛔ **404 sur HF** (23:50) et **aucune entrée bge-m3 intégrée** dans fastembed 0.9.1 (grep source) → le plan d'agent-24 (« modèle Qdrant 2,1 Go ») est bloqué | web_fetch + grep pydeps |
| **Export ONNX fp32 BAAI/bge-m3** | ✅ **DÉJÀ complet en cache** `.models/BAAI-bge-m3/` : model.onnx 724 923 o `F8425123…`, model.onnx_data 2 266 820 608 o `1EEBFB28…`, tokenizer.json 17 098 108 o `21106B6D…`, sentencepiece.bpe.model 5 069 051 o `CFC8146A…` (cohérents avec agent-14 §6.1) — réutilisable pour fastembed | Get-FileHash 23:50:17 |
| **Checkpoint torch fp32** | ⚠ PARTIEL : pytorch_model.bin 1 072 484 626 / **2 271 145 830 o (47,2 %)**, dernière écriture 21:28:54 ; colbert/sparse/config absents ; script de reprise `data/scripts/download-torch.mjs` (re-vérifie SHA) | listing + pointer LFS (23:50) |
| **WSL2** | `wsl.exe` présent ; **`wsl -l -v` → « Accès refusé » Wsl/E_ACCESSDENIED** depuis le sandbox DSH (23:48:46) → distributions NON listables ici, à revérifier hors sandbox | commande + sortie transcrite |
| **Docker Desktop** | ✅ présent (`C:\Program Files\Docker\Docker\Docker Desktop.exe`, docker.exe dans le PATH) — voie TEI CPU | Test-Path 23:48:46 |

**Liste EXACTE des téléchargements restants (pour `perf-comparatif`, vague 2) :**

1. **Modèle Ollama bge-m3** (F16, dense seul, 8K) : ≈ 1,2 Go — pas d'URL directe (registry, blobs
   SHA-256 internes) → `ollama pull bge-m3` après dézip ; vérifier les SHAs post-pull.
2. **pytorch_model.bin** (fin) : restant ≈ 1 198 661 204 o — URL
   `https://huggingface.co/BAAI/bge-m3/resolve/main/pytorch_model.bin`, oid LFS
   `sha256:b5e0ce3470abf5ef3831aa1bd5553b486803e83251590ab7ff35a117cf6aad38`, taille 2 271 145 830 o.
3. **colbert_linear.pt** (2 100 674 o, `sha256:19bfbae3…5f9abb`) + **sparse_linear.pt** (3 516 o,
   `sha256:45c93804…3595ad9`) + config.json + onnx/config.json (non-LFS, sans SHA vérifié).
4. **Modèle fastembed** : « Qdrant/bge-m3 » 404 → préférer **BAAI/bge-m3** (fichiers ONNX déjà locaux,
   SHA ci-dessus) ou un export quantisé épinglé ; si re-téléchargement : ≈ 2,11 Go.
5. **Image TEI CPU** `ghcr.io/huggingface/text-embeddings-inference:cpu-1.10` : ≈ 3-4 Go au pull
   (épingler le DIGEST au premier pull) + `-e MKL_ENABLE_INSTRUCTIONS=AVX2` obligatoire (pas d'AVX-512
   sur ce CPU — risque SIGILL documenté perf-recherche-comparative §2.1) ; Docker Desktop présent.

---

## 6. M5 — Tableau de synthèse : items 0-8 d'agent-26, état au 2026-12-08

| # | Item (agent-26) | État au 2026-12-08 | Qui / quand | Protocole / test |
|---|---|---|---|---|
| 0 | Profilage du solo | **FAIT** (agent-25, jour) : `session.run` = 87,3 % du solo HTTP, tokenisation 0,2 %, HTTP+Jackson ~12 % (profil-solo-134ms.md) | lead : exploiter pour items 4/8 | — |
| 1 | Retry-After dynamique + sous-codes + nginx | **PROTOCOLE PRÊT** (§3) ; à implémenter | lead, **avant jour J** (14/12) | **§3 (M2)** + `data/capture-503-retry.mjs` |
| 2 | Warmup étendu (lot + 512 t) | à faire (petit) | lead, avant jour J | test agent-26 item 2 : `scripts/bench.js --concurrency 16 --requests 50 --warmup 0 --json` ×3 immédiatement après healthz, objectif p50 ≤ 500 ms (réf. froid 3352 ms) |
| 3 | Segmentation : max-batch-tokens + buckets + aging 250 ms | **PROTOCOLE PRÊT** (§4) ; à implémenter (moyen-gros) | lead, après lancement (ordre 4) | **§4 (M3)** + `data/bench-mixte-tokens.mjs` + `agent-26-seg.mjs` |
| 4 | Fenêtre : défaut 2 ms conservé + window-max-ms optionnelle | à faire (petit-moyen) | lead, après item 0 | harnais gap existant : `agent-26-svc.mjs --mode gap --gap-ms 3/10/30`, machine calme (drift émetteur < 50 ms), critère : fusion des rafales sans hausse du solo |
| 5 | Compression : documenter ratio 2,34× + coût ~2,5 % | à faire (doc, nul) | lead, avant jour J | harnais `agent-26-compress.mjs` (déjà exécuté, F15) — ne publier que le ratio 1 vecteur (artefact textes identiques signalé) |
| 6 | Keep-alive : documenter ~60 ms/req | à faire (doc, nul) | lead, avant jour J | harnais `agent-26-keepalive.mjs` (déjà exécuté, F16) |
| 7 | Re-arbitrage équité + chiffres README honnêtes (29 t inclus) | à faire (doc) | lead, jour J | relire README EN/ZH + EXIGENCES contre F1-F20 d'agent-26 ; remplacer « 9,3-9,4 » par la paire capacité open-loop 5,3 t/s + plafond boucle fermée 7,2-9,3 t/s datés |
| 8 | (option) intra-op threads configurable (4/6/7) | à faire (petit), optionnel | lead, après item 0 | A/B 3 reps débit + p99 (agent-26 item 8) |

---

## 7. Blocages / questions

1. **Divergence de spec Retry-After entre agent-26 et agent-33** : agent-26 item 1 propose la FORMULE
   dynamique bornée 60 s ; agent-33 §5.2 propose des valeurs FIXES par cause (queue_full 7 s,
   wait_timeout 15 s, shutting_down 120 s, slots_full 1 s). Le plan de session retient « ITEM 1 d'agent-26
   + causes (spec agent-33 §5.2) » → j'ai rédigé le protocole sur la FORMULE + sous-codes (ma mission) ;
   les valeurs fixes d'agent-33 restent le repli de calibration si le lead renonce à la formule.
   **Décision du lead requise avant implémentation.**
2. **`wsl -l -v` → E_ACCESSDENIED depuis le sandbox DSH** : impossible de lister les distributions WSL
   ici ; la voie TEI (Docker Desktop présent) doit être vérifiée en vague 2 (`docker info` : moteur
   démarré ?) — sinon, lancer la vérification WSL hors sandbox. Je n'affirme RIEN sur l'état des
   distributions (zéro hallucination).
3. **« Qdrant/bge-m3 » = 404 sur HF (2026-12-08)** : le plan fastembed d'agent-24 est à corriger —
   alternative recommandée : BAAI/bge-m3 (fichiers ONNX déjà locaux, SHA vérifiés) ou un export
   quantisé épinglé ; à trancher en vague 2.
4. **Recalibration du texte long obligatoire** : le tokenizer a changé avec l'épinglage (court 37→29 t,
   F20) ; le « long » 2048 chars doit être revérifié à 512 t réels via `--mix 0,1` avant toute mesure M3.
5. **Risque de régression c64 avec max-batch-tokens=1024** (lots de courts plafonnés à ~35 textes) :
   la porte S3 ±5 % est intégrée au protocole M3 ; le knob 1024/1536/2048 est le levier de re-tuning.
6. **Validation HTTP complète des deux harnais reportée à la campagne** (règle : aucun serveur ici) —
   le chemin 503+retry n'est exercé qu'en campagne ; les validations d'échec-propre prouvent
   chargement + parsing + chemins d'erreur (datées dans `data/m*-validation-run.json`).
7. **Contre-validation ±5 % jamais tenue strictement la nuit** (ratio 0,91) : critère retenu =
   médianes poolées 3 reps, ratio publié, ±5 % visé (tolérance documentée).

## 8. Fichiers produits (tous sous `docs/passe-perfection-2026-12-08/`)

- `perf-protocoles.md` — ce rapport.
- `data/bench-mixte-tokens.mjs` — harnais mixte corrigé (M1), export `usage.prompt_tokens` réel.
- `data/capture-503-retry.mjs` — harnais drain/capture en-têtes/retry docile (M2).
- `data/perf-protocoles-outils.json` — vérifications M4 brutes, datées (commandes + sorties).
- `data/m1-validation-run.json` + `data/m1-validation-run.stderr.txt` — preuve du run réel M1.
- `data/m2-validation-run.json` + `data/m2-validation-run.stderr.txt` — preuve du run réel M2 (après
  correction du bug `drainAfterLastEmissionS` détecté par cette validation).
