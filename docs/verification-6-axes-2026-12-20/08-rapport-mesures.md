# 08-rapport-mesures.md — mesures locales 2026-12-20 (agent « mesure », équipe Champion)

Date : 2026-12-20 (soir). Machine : THOMAS, Ryzen 5 7520U / 16 Go / JDK 25 (Adoptium 25.0.3.9) / Windows 10 / CPU only. Port 8858, flags JVM production. Verrou .bench-lock try/finally, un seul serveur à la fois, kill du PID démarré uniquement, hygiène vérifiée après chaque campagne (verrou absent, port libre, 0 java). Chaque chiffre = date + machine + commande, JSON datés sous `data/`.

## Récapitulatif des exécutions

| # | Quoi | Commande (résumé) | Heure | Verdict | Preuve | SHA |
|---|------|-------------------|-------|---------|--------|-----|
| A | Intégrité jars gelés + git | Get-FileHash SHA256 + git log/tag | 22:19 | ✅ INTACT | [00-integrite-2026-12-20.json](data/00-integrite-2026-12-20.json) | launcher f82be2a4 ✓ · app 05f4fd3e ✓ · tag v0.2.3 → 53b3d9c ✓ · main 3ee3168 ✓ · .work-rerank 8383716 ✓ · jar main 1e7b1ee0… ✓ |
| B | Suite de tests main | `mvn -B -ntp -Dmaven.repo.local=.m2repo test` (MAVEN_OPTS user.home=.mvn-home) | 22:24:09 (143,2 s) | ✅ **131/131** (0 fail, 0 error) | [01-mvn-test-main-20261220-222409.log](data/01-mvn-test-main-20261220-222409.log) | jars re-vérifiés après : inchangés ✓ |
| C | S1/S2/S3 binaire GELÉ | campagne S1/S2/S3 (protocole 13/12) | 23:07:45–23:15:30 | ✅ CAMPAGNE-OK | [s123-frozen-2026-12-20T225435/meta.json](data/s123-frozen-2026-12-20T225435/meta.json) | f82be2a4 ✓ (avant/après) |
| D | A/B même jour S1 : gelé vs main | 2× (serveur + pré-chauffe 16c×64 + S1×3) dos à dos | 23:16:54–23:21:53 | ✅ CAMPAGNE-AB-OK | [ab-s1-2026-12-20T231653/meta.json](data/ab-s1-2026-12-20T231653/meta.json) | f82be2a4 ✓ / 1e7b1ee0 ✓ (avant/après) |
| E | Sonde multivector int8 gelé vs main | sonde-multivector.mjs | 23:25:44–23:26:44 | ✅ CAMPAGNE-EF12-OK | [e-f12-2026-12-20T232541/meta.json](data/e-f12-2026-12-20T232541/meta.json) | idem ✓ |
| F1 | usage.truncated via API (float+multivector) | probe-trunc-tokens.mjs | même appel | ✅ | [e-f12-…/meta.json](data/e-f12-2026-12-20T232541/meta.json) | — |
| F2 | usage = vrais comptes de tokens | probe-trunc-tokens.mjs + TokenCounts (DJL local) | même appel | ✅ | idem | — |
| F-SEED+F3+F4+SECU | /v1/models, /v1/health, gzip, CORS×3, 4 Mo, traversée, 405/415, metrics, logs | probes-api.mjs (allow-remote=true + token) | 23:27:11–23:27:49 | ✅ CAMPAGNE-PROBES-OK (2 écarts publiés) | [probes-api-2026-12-20T232710/meta.json](data/probes-api-2026-12-20T232710/meta.json) | idem ✓ |
| 400 tête absente | export fp32 NON renommé, gelé vs main | probe-head-absent.mjs | 23:28:35–23:29:15 | ✅ CAMPAGNE-FP32-OK (messages distincts conformes) | [fp32-2026-12-20T232834/meta.json](data/fp32-2026-12-20T232834/meta.json) | idem ✓ |
| F7a/F7b | cap sparse : contrôle 512 puis 8192 | probe-sparse-cap.mjs (fp32 renommé) | 23:29:15–23:30:14 | ✅ (cap non atteint : 279 puis 1099 entrées) | [fp32-…/meta.json](data/fp32-2026-12-20T232834/meta.json) | idem ✓ |
| MCP (F6/F9/SECU) | initialize 3 origines + tools/call 16 385 chars | probes-mcp.mjs | 23:30:26–23:30:35 | ✅ CAMPAGNE-MCP-OK | [mcp-2026-12-20T233026/meta.json](data/mcp-2026-12-20T233026/meta.json) | f82be2a4 ✓ |
| PERF-64c/16c | tail-latency 64c×512 w50 ×3 + 16c×512 w50 ×3 | camp-perf-extras.ps1 (bench.js) | 23:30:54–23:37:45 | ✅ CAMPAGNE-PERF-OK (solo 0/0 → repris) | [perf-extras-2026-12-20T233054/meta.json](data/perf-extras-2026-12-20T233054/meta.json) | f82be2a4 ✓ |
| PERF-solo | solo pur : 80 req dont 50 warmup → 30 mesurées ×3 | camp-solo.ps1 | 23:38:17–23:39:24 | ✅ CAMPAGNE-SOLO-OK | [solo-2026-12-20T233817/meta.json](data/solo-2026-12-20T233817/meta.json) | f82be2a4 ✓ |
| F10 | mapping JINGEMBED_* (12 runs env) + F5 via env | camp-f10-env.ps1 | 23:39:35–23:42:32 | ✅ CAMPAGNE-F10-OK (9/12 OK directs ; 3 re-vérifiés → corrects) | [f10-env-2026-12-20T233935/meta.json](data/f10-env-2026-12-20T233935/meta.json) | f82be2a4 ✓ |
| F10b | hôte 0.0.0.0 (sans/sans token) + base-url injoignable | camp-f10b.ps1 | 23:43:52–23:44:56 | ✅ CAMPAGNE-F10B-OK (3/3) | [f10b-2026-12-20T234352/meta.json](data/f10b-2026-12-20T234352/meta.json) | f82be2a4 ✓ |
| F7c | cap 2048 via mots distincts (corpus = vecteurs → 0 mot) | camp-f7c.ps1 | 23:42:49–23:43:18 | ✅ mais inopérant (corpus sans texte) | [f7c-2026-12-20T234249/meta.json](data/f7c-2026-12-20T234249/meta.json) | f82be2a4 ✓ |
| F7d | cap 2048 : 12 000 CJK distincts | camp-f7d.ps1 (max-tokens 8192) | 23:45:20–23:47:52 | ✅ (big12000 → 503 wait_timeout : inférence > 60 s) | [f7d-2026-12-20T234520/meta.json](data/f7d-2026-12-20T234520/meta.json) | f82be2a4 ✓ |
| F7e | cap 2048 : 12 000 CJK + wait-ms 300 000 | camp-f7e.ps1 | 23:49:21–23:52:23 | ✅ **CAP PROUVÉ : 2048 entrées exactement** | [f7e-2026-12-20T234921/meta.json](data/f7e-2026-12-20T234921/meta.json) | f82be2a4 ✓ |

## A. Intégrité

- Launcher gelé `target/quarkus-app/quarkus-run.jar` : SHA-256 `f82be2a4e2663979366d14f7dbb881298ec86276e3232e9de7cdc5f898ecc9f8` = attendu ✓ (vérifié avant ET après chaque campagne, jamais modifié).
- App jar gelé `target/quarkus-app/app/jing-embed-0.2.0-SNAPSHOT.jar` : `05f4fd3e75d239a31132edea23c1f3dccc279291c5757513e96e86f9306171e8` = attendu ✓.
- `git log -1` = 3ee316822391303a652201a2f60ae30479cddb2a (« C8: commit the hybrid-quality pass folder… ») = main attendu ✓.
- `git rev-parse v0.2.3` = 6ff8289… (objet **tag annoté**) ; commit pointé `v0.2.3^{commit}` = **53b3d9c5f4d31c15fabb77e78c02202406b3901f** = attendu ✓.
- `.work-rerank` : HEAD = 83837169db1f22bd8bc7c156d5369f24f2f5651c ✓, ancêtre de main ✓ (git merge-base).
- Jar main `.work-rerank/target/quarkus-app/quarkus-run.jar` : `1e7b1ee07b5add3dd02dcdad511f836ae5130ca016fd64e9bc8ca0e8e13c6ff0` (64 hex).
  ⚠️ ÉCART DE CONSIGNE : le littéral attendu de la mission (« 1e7b1ee0b07addd0… ») fait **66 hex** = malformé. Le SHA mesuré correspond **exactement** au jar consigné dans le journal du 20/12 à 14:39 pour le commit 8383716. Verdict : jar main correct.

## B. Suite de tests

`mvn -B -ntp "-Dmaven.repo.local=…\.m2repo" test` (MAVEN_OPTS `-Duser.home=…\.mvn-home`), 22:24:09, 143,2 s → **Tests run: 131, Failures: 0, Errors: 0, Skipped: 0** ✓ (détail par classe dans le log). SHA des jars gelés re-vérifiés après : inchangés ✓. 0 processus java, verrou libéré.

## C. Campagne S1/S2/S3 binaire gelé (23:07–23:15)

Commande : `java -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED -Djingembed.model.dir=<repo>\.models -Dquarkus.http.port=8858 -jar target\quarkus-app\quarkus-run.jar` ; pré-chauffe 16c×64 (warmup 0) ; bench.js ×3 reps, drift ≤ 50 ms (retry).

| Scénario | rep1 p50 / p99 | rep2 p50 / p99 | rep3 p50 / p99 |
|---|---|---|---|
| S1 open-loop 3/s ×120 | 203,7 / 479,0 ms | 185,2 / 419,0 ms | 202,6 / 584,4 ms |
| S2 fermé 16c ×512 | 2164,6 / 3291,1 ms | 2247,2 / 2675,5 ms | 2276,2 / 3035,2 ms |
| S3 open-loop 6/s ×180 | 701,5 / 1923,3 ms | 929,8 / 1766,4 ms | 569,1 / 1777,6 ms |

Pré-chauffe 64/64, p50 1960,4 ms. Ready 20 s. Référence 13/12 S1 : p50 133,69–153,87 ms → ce soir S1 p50 185–204 ms (écart ≈ +25–35 %, machine le soir, variance ~30 % documentée ; A/B même jour en §D pour l'interprétation).
⚠️ ÉCART DE CONSIGNE : la mission disait « warmup 50 » ; le protocole historique Jing exact (13/12 campagne.ps1 mode dense + 14/12 t21-s1.ps1) est **warmup 0 + pré-chauffe 16c×64** (« warmup 50 » appartient aux campagnes TEI). J'ai appliqué le protocole historique exact — consigné dans meta.json.
⚠️ Horodatage : l'appel a été lancé 22:54:35 mais le job d'arrière-plan n'a réellement démarré qu'à 23:07:45 (file d'attente du sandbox) — les heures ci-dessus sont les heures réelles des logs.

## D. A/B même jour S1 dense : gelé vs main (23:16–23:22, dos à dos)

Protocole identique des deux côtés (pré-chauffe 16c×64, S1 open-loop 3/s ×120 warmup 0, 3 reps, drift ≤ 50 ms) :

| Jambe | rep1 p50 / p99 | rep2 p50 / p99 | rep3 p50 / p99 | ready |
|---|---|---|---|---|
| **gelé** v0.2.3 (f82be2a4) | 148,3 / 412,3 ms | 154,4 / 293,1 ms | 167,1 / 352,5 ms | 9,5 s |
| **main** 8383716 (1e7b1ee0) | 170,2 / 373,7 ms | 166,3 / 286,5 ms | 167,0 / 307,6 ms | 9,2 s |

**Recouvrement confirmé** (chemin dense inchangé) : plages gelé 148–167 ms vs main 166–170 ms, même heure, écart ≤ ~15 % — dans la variance machine documentée (~30 %). Jars intacts avant/après ✓.

## E. Sonde multivector int8 (23:25–23:26)

| Échantillon | gelé v0.2.3 | main |
|---|---|---|
| « 测试 » (2 car.) | 4 vecteurs, **1 vecteur nul (EOS)** | **3 vecteurs, 0 nul** ✓ |
| requête (13 car.) | 14 vecteurs, 1 nul (EOS) | 13 vecteurs, 0 nul ✓ |
| long (4500 car.) | 511 vecteurs, 0 nul, usage.truncated=true | 511 vecteurs, 0 nul, usage.truncated=true |

Conforme à l'attendu SEED : gelé = vecteur nul terminal (EOS) sur textes courts, seq=511 pour 512 tokens, truncated=true ; main = 0 vecteur nul, « 测试 » = 3 vecteurs (filtre C2 actif).

## F1/F2. usage.truncated et comptes de tokens (gelé ET main, identiques)

**F1** (texte 4500 car. = 3001 tokens réels au tokenizer local) : float → 200, `usage = {prompt_tokens:512, total_tokens:512, truncated:true}` ✓ ; multivector → 200, same usage, 511 vecteurs servis.
⚠️ ÉCART vs attendu fonct : « 511 gelé avec EOS nul, 510 main » — mesuré **511/511, 0 vecteur nul des DEUX côtés**. Explication mesurée : la troncature à 512 tokens coupe l'EOS (le vecteur nul EOS n'existe que sur textes courts, cf. §E) → le filtre C2 n'a rien à filtrer sur ce texte. La différence gelé/main (EOS nul) est bien visible sur textes courts (§E).

**F2** — comptes exacts au tokenizer (même lib DJL 0.40.0 + même tokenizer.json que le serveur, outil `TokenCounts` local) :

| Texte | mots | tokens tokenizer (avec <s>/</s>) | usage.prompt_tokens mesuré | verdict |
|---|---|---|---|---|
| « a » | 1 | 3 | **3** ✓ | pas un comptage de mots |
| 29× « a » | 29 | 31 | **31** ✓ | idem |
| 512× « a » | 512 | 514 → tronqué 512 | **512 + truncated=true** ✓ | idem |
| « pneumono…coniosis » (1 mot, 45 car.) | **1** | 16 | **16** ✓ | **discriminateur : mot=1, tokens=16** |

usage = Σ ids ONNX post-troncature (spéciaux inclus), jamais un comptage de mots. ✓

## F-SEED + F3 + F4 + SECU (sondes API, allow-remote=true + api-token, gelé puis main — résultats identiques)

- GET /v1/models → 200, `X-Content-Type-Options: nosniff`, `Cache-Control: no-store` ✓ ; GET /v1/health → 200, mêmes en-têtes ✓.
- POST dense avec `Accept-Encoding: gzip` → 200, `Content-Encoding: gzip` ✓ (gunzip vérifié, 5518 octets).
- CORS : POST Origin `http://evil.example` → **403, pas d'ACAO** ✓ ; OPTIONS Origin `http://localhost:5173` → **200 + ACAO écho + Allow-Methods POST** ✓ ; OPTIONS Origin hostile → **403, pas d'ACAO** ✓.
- Corps 4,1 Mo → **413**, corps vide, serveur vivant ensuite ✓ (F4 + SECU).
- Token : `/q/metrics` sans Authorization → **401** JSON `invalid_api_key` ✓ (code exact consigné) ; avec → 200. POST embeddings sans token → 401 ; avec → 200.
- Traversée : `/v1/embeddings%2F..%2F..%2Fetc%2Fpasswd` → **404** ✓ ; `/v1%2F..%2Fmodels` → **404** ✓ ; `/mcp/../v1/models` → **200 (corps /v1/models)** ⚠️ ; `/%2e%2e/%2e%2e/v1/health` → **200 (corps /v1/health)** ⚠️. Voir anomalies §5.
- 405 : PUT /v1/embeddings → 405 ; DELETE /v1/models → 405 ; POST text/plain → 415. Corps **vides (0 octet)** — attendu SECU « NON OpenAI-shaped (backlog mappers) » → mesuré : corps vide (voir anomalies).
- Logs : texte unique « SECU-SONDE-UNIQUE-42 » envoyé, grep des logs console (out+err) : **0 occurrence du texte, 0 occurrence du token** ✓.
- /q/metrics (avec token) : **79 familles # TYPE, 0 doublon** ✓ ; `jvm_gc_pause_seconds` = 1 ligne # TYPE, **0 série** (famille déclarée, aucun échantillon émis) — critère « une seule famille, 0 doublon » ✓.

## 400 « tête absente » (export fp32 NON renommé, gelé vs main)

- **Gelé v0.2.3** : `POST /v1/embeddings` sparse/multivector → 400 `« encoding_format … is not available in this model — available heads: [DENSE] (the official fp32 BAAI/bge-m3 serves dense only) »` ✓ message v0.2.3 attendu ; float → 200 (DENSE servi).
- **Main** : 400 `« available heads: [DENSE] — model outputs: [dense, sparse, colbert] (a head is served only when the graph exposes dense_vecs / sparse_vecs / colbert_vecs) »` ✓ C3 : liste des sorties réelles du graphe. float → 200.
- /v1/models → 200 des deux côtés (contenu identique ; seul l'ordre de sérialisation des clés JSON diffère, cf. anomalies).

## PERF (agent perf 23:15) — binaire gelé

**64c × 512, warmup 50, 3 reps** (462/462 mesurées, 0 rejet) :

| rep | p50 | p95 | p99 | max |
|---|---|---|---|---|
| 1 | 7,80 s | 9,68 s | 9,70 s | 9,74 s |
| 2 | 7,21 s | 7,48 s | 7,51 s | 7,54 s |
| 3 | 6,99 s | 7,11 s | 7,37 s | 7,38 s |

Référence table p99 2026-12-06 : p50 6,86 / p95 8,59 / p99 8,61 / max 8,68 s, 0 rejet → **re-produit** (rep3 p50 +2 % ; p95/p99/max inférieurs ; 0 rejet ✓).

**16c × 512, warmup 50, 3 reps** (462/462) : p50 1,997 / 2,101 / 1,953 s ; p95 2,257 / 2,568 / 2,357 s ; p99 2,277 / 3,123 / 2,684 s. Référence 12-06 : 1,74 / 2,29 / 2,49 s → p50 +12–21 % (bande de variance), p95 ≈ 2,29 ✓.

**Solo pur** (30 mesurées après 50 de chauffe, ×3) : p50 **145,3 / 156,5 / 201,5 ms**, p99 210 / 317 / 369 ms. Référence 2026-11-30 « ~134 ms » (témoins 134 ms le 07/12, 135,5 ms le 08/12) → rep1 à +8 %, dérive sur rep2-3 (charge machine du soir) — publié tel quel.
⚠️ Le premier run solo avait `--requests 30 --warmup 50` → 0/0 mesuré (la chauffe a absorbé les 30 requêtes) ; repris avec `--requests 80 --warmup 50`.

## MCP (F6 + F9 + SECU) — binaire gelé, config par défaut

- POST /mcp initialize, Origin `https://evil.example` → **403**, aucune session créée ✓ (protection dns-rebinding intégrée de quarkus-mcp-server-http, sans config Jing-Embed).
- Origin `http://localhost:5173` → **200** + session ✓ ; sans Origin → **200** + session ✓.
- tools/call embed, text 16 385 caractères → `{"error":"text too long (max 16384 characters)"}` en **116 ms** — identique à la latence du témoin court (115 ms) → **aucun appel moteur** ✓.
- Témoin embed court → 200, embedding 1024 dims servi ✓.

## F5. 503 slots_full = 1 s (canal env, r8)

`JINGEMBED_BATCHING_ENABLED=false` + `JINGEMBED_INFERENCE_SLOTS=1` : requête longue (3001 tokens) puis seconde concurrente → **503, `Retry-After: 1`, `error.cause: slots_full`** ✓ (body `{"error":{"message":"server busy, retry shortly","cause":"slots_full","type":"server_error","code":"overloaded"}}`).

## F7. Cap sparse 2048 (binaire gelé, export fp32 renommé)

| Leg | fenêtre | texte | entrées servies | verdict |
|---|---|---|---|---|
| f7a | max-tokens 512 (défaut) | 2500 CJK distincts | **279** (512 tokens, truncated=true) | cap **non exercable** à la config par défaut |
| f7b | max-tokens 8192 | 2500 CJK distincts | **1099** (1779 tokens) | cap non atteint |
| f7d | max-tokens 8192 | 12 000 CJK distincts | — | **503 wait_timeout** : l'inférence fp32 8192 tokens dépasse les 60 s par défaut (publié tel quel) |
| f7e | max-tokens 8192 + wait-ms 300 000 | 12 000 CJK distincts | **2048 exactement** ✓ (7319 tokens, truncated=false) | **cap prouvé** |

Critères sur les 2048 entrées : **index strictement croissants** (premiers 562, 1173, 1189, 1378, 1589…, dernier 250000) ✓, **valeurs ≥ 0** ✓. Témoin 100 car. → 16 entrées (sous le cap) ✓.

## F10. Mapping JINGEMBED_* (canal env uniquement — celui du binaire packagé, aucun -D de config)

| run | clé(s) | valeur | preuve observée | verdict |
|---|---|---|---|---|
| r1 | JINGEMBED_ENGINE | hash | /v1/models → id `hash-512` | ✅ |
| r2 | JINGEMBED_DIM | 384 | /v1/models → id `hash-384` | ✅ |
| r3 | JINGEMBED_MAX_BATCH | 2 | 3 textes → 400 « maximum is 2 (jingembed.max-batch) » | ✅ |
| r4 | JINGEMBED_MAX_CHARS | 100 | 101 car. → 400 « maximum is 100 (jingembed.max-chars) » | ✅ |
| r5 | JINGEMBED_MAX_TOKENS | 64 | usage = 64 + truncated=true | ✅ |
| r6 | JINGEMBED_ALLOW_REMOTE | true (sans token, hôte loopback) | **démarre SANS refus** (voir anomalies §5) | ⚠️ |
| r6b | QUARKUS_HTTP_HOST + ALLOW_REMOTE | 0.0.0.0 + true sans token | refus exact « jingembed.allow-remote=true requires jingembed.api-token » | ✅ |
| r6c | QUARKUS_HTTP_HOST | 0.0.0.0 seul | refus exact « would expose the server on the network WITHOUT authentication » | ✅ |
| r7 | JINGEMBED_API_TOKEN (+ALLOW_REMOTE) | token de sonde | /q/metrics 401 sans / 200 avec ; embeddings 401/200 | ✅ |
| r8 | BATCHING_ENABLED + INFERENCE_SLOTS | false + 1 | 503 slots_full, Retry-After: 1 (F5) | ✅ |
| r9 | JINGEMBED_EXECUTION_PROVIDER | cuda | fail-fast exact « CUDA is unavailable. Available providers: [CPU, AZURE]… » | ✅ |
| r10 | MODEL_REPO/REVISION/FILE/EXTRA_FILES/EXPECTED_SHA256 (bloc couplé) | fp32 renommé | modèle fp32 chargé, sparse 200 | ✅ |
| r11 | JINGEMBED_MODEL_EXPECTED_SHA256 | sha faux | refus exact « Integrity violation … fingerprint ≠ deadbeef… » | ✅ |
| r12 | JINGEMBED_MODEL_BASE_URL | repo invalide | refus « jingembed.model.repo non valide » (validation AVANT download) | ✅ (clé lue) |
| r12b | JINGEMBED_MODEL_BASE_URL | http://127.0.0.1:9, repo valide, dir vide | « Downloading model_quantized.onnx from http://127.0.0.1:9/… » + retries | ✅ |

JINGEMBED_MODEL_DIR et QUARKUS_HTTP_PORT : appliqués via env dans tous les runs (le canal env est prouvé sur l'ensemble).

## F8 / discriminateur nginx — NON EXÉCUTÉ localement

`nginx` est absent du poste (`Get-Command nginx` → introuvable) : le protocole « flood via nginx.conf comme CI nginx-e2e » n'est pas reproductible localement ce soir. Couvert par le workflow CI nginx-e2e ; le discriminateur serveur (503 **avec** Retry-After + cause, cf. F5 et f7d) a été mesuré côté serveur.

## 5. Anomalies et écarts vs attendu (publiés tels quels)

1. **Consigne « warmup 50 »** (S1/S2/S3) : le protocole historique Jing est warmup 0 + pré-chauffe 16c×64 ; appliqué = historique (documenté en meta).
2. **SHA jar main malformé dans la consigne** (66 hex) : SHA réel 64 hex, identique au log du 20/12 14:39.
3. **F1 multivector** : 511 vecteurs / 0 nul des deux côtés (et non « 511 gelé avec EOS nul / 510 main ») — la troncature coupe l'EOS ; l'écart gelé/main se mesure sur textes courts (sonde E) où l'attendu SEED est confirmé.
4. **Traversée `..` normalisée** : `/mcp/../v1/models` et `/%2e%2e/%2e%2e/v1/health` → 200 avec les corps de ces routes légitimes (Undertow normalise les dot-segments AVANT routage). Attendu SECU 404/400 → écart mesuré. Aucun contenu de fichier servi (les variantes `%2F` → 404 ; aucun serveur de fichiers n'existe). À faire remonter à l'agent secu pour arbitrage (durcir = rejeter les dot-segments au proxy/filtre).
5. **405/415 : corps vides** (0 octet) — attendu SECU « NON OpenAI-shaped (backlog mappers) » : en réalité pas de corps du tout. Consigner dans le backlog mappers.
6. **/v1/models gelé vs main** : contenu identique (mêmes clés), seul l'ordre de sérialisation des clés JSON diffère (gelé : `data` en premier ; main : `object` en premier). Aucune différence sémantique mesurée.
7. **F10 r6** : allow-remote=true sans token sur **hôte loopback** démarre sans refus — `StartupChecks` ne vérifie qu'à partir d'un hôte NON loopback (r6b : refus exact sur 0.0.0.0). Le README (« requires api-token, otherwise startup refuses ») est plus fort que le comportement mesuré sur loopback — et sans token, les filtres 401 sont désactivés (token vide → filtre passant) : risque nul en loopback, mais l'écriture README mérite clarification.
8. **F7d** : 503 wait_timeout — l'inférence fp32 8192 tokens dépasse wait-ms 60 s (coût réel mesuré > 2 min sur ce CPU). Le cap 2048 est prouvé en f7e (wait-ms 300 s).
9. **F7c** : le corpus local (jing-corpus.json / crisp-corpus.json du 12-08) ne contient que des **vecteurs**, pas de textes → extraction de mots = 0 ; méthode remplacée par 12 000 caractères CJK distincts.
10. **PERF solo (1er run)** : 0/0 mesuré (warmup 50 a absorbé 30 requêtes) → repris en 80 requêtes.
11. **Horodatage C** : l'appel lancé 22:54:35 a été exécuté 23:07:45 (file d'attente des jobs d'arrière-plan du sandbox) — les heures publiées sont les heures réelles des logs.
12. **jvm_gc_pause_seconds** : 1 famille déclarée, 0 échantillon émis — conforme au critère « 1 famille, 0 doublon », mais la métrique reste sans série (connu).

## 6. Hygiène

Après CHAQUE campagne : verrou .bench-lock absent, port 8858 libre (Get-NetTCPConnection), 0 processus java (Get-Process) — vérifié dans chaque log de campagne (champ hygiene) et dans les STATUT FINAL. Jars gelés SHA-256 re-vérifiés avant/après chaque campagne : toujours f82be2a4… / 05f4fd3e… ✓. Aucun build lancé dans le dépôt principal (mvn test uniquement — phase test sans effet sur target/quarkus-app, SHA re-vérifiés après).

## 7. Outils créés (sous data/campagne/)

fetch-helper.mjs · camp-s123-frozen.ps1 · camp-ab-s1.ps1 · camp-e-f12.ps1 · probe-trunc-tokens.mjs · TokenCounts.java/.class (tokenizer DJL local, compilé UTF-8) · probes-api.mjs · camp-probes.ps1 · probe-head-absent.mjs · probe-sparse-cap.mjs · camp-fp32.ps1 · probes-mcp.mjs · camp-mcp.ps1 · camp-perf-extras.ps1 · camp-solo.ps1 · camp-f10-env.ps1 · probe-env.mjs · camp-f10b.ps1 · camp-f7c.ps1 · camp-f7d.ps1 · camp-f7e.ps1.
