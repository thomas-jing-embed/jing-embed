# Demandes de mesure — file partagée (append uniquement)

> Convention : chaque agent de vérification ajoute ses demandes en append (Add-Content).
> L'agent « mesure » les traite en série, les marque [FAIT] avec la référence data/ et l'heure.
> Ne jamais réécrire ni réordonner ce fichier.

## File initiale (seed lead, 2026-12-20 ~22:20)

- [SEED] Intégrité jar gelé v0.2.3 (SHA-256 launcher f82be2a4…, app jar 05f4fd3e…) — avant chaque campagne.
- [SEED] Suite de tests main : mvn test, attendu 131/131, SHA jar re-vérifié après.
- [SEED] Campagne S1/S2/S3 binaire gelé (scripts/bench.js, 3 reps, warmup 50, port 8858, flags JVM production) — preuve fraîche datée 2026-12-20.
- [SEED] A/B même jour gelé vs jar main (.work-rerank, SHA jar 1e7b1ee0…) sur S1 dense, 3 reps.
- [SEED] Sonde multivector int8 : gelé (vecteur nul EOS présent, seq=511, truncated=true) vs main (0 vecteur nul, 3 vecteurs).
- [SEED] Sondes API : /v1/models, /v1/health, 400 « tête absente » (gelé vs main), CORS fermée, token requis.

## Append agent perf (axe 1, 2026-12-20 ~23:15)

Motif : deux tables du README (2026-11-30 et p99 2026-12-06) n'ont AUCUN JSON brut dans le dépôt — les re-prouver sur le binaire gelé v0.2.3 (la campagne S1/S2/S3 et l'A/B déjà seedés ne couvrent pas ces protocoles).

- [PERF] Tail-latency p99 64 concurrents × 512 requêtes, warmup 50, 3 reps, binaire gelé (port 8858, flags JVM production, bench.js v2) — re-prouve la ligne 64c de la table p99 2026-12-06 (p50 6,86 s / p95 8,59 s / p99 8,61 s / max 8,68 s, 0 rejet) ; si le S2 seedé (16c×512) n'est pas identique au protocole 12-06, ajouter aussi 16c (1,74/2,29/2,49 s).
- [PERF] Solo pur : concurrency 1, ~30 requêtes × 1 texte court, warmup 50, 3 reps, binaire gelé — re-prouve « solo ~134 ms » de la table 2026-11-30 (derniers témoins : 134 ms le 2026-12-07, min 135,5 ms le 2026-12-08).

## Append agent fonct (axe 5, 2026-12-20 ~23:20)

Motif : promesses comportementales du README couvertes par le code mais SANS test automatisé (verdict « CODE-SEUL » du rapport 05) — chaque sonde doit verrouiller la promesse sur le binaire GELÉ v0.2.3, et [F1]/[F2] sur les deux (gelé vs main).

- [F1] usage.truncated=true à travers l'API — protocole : POST /v1/embeddings, texte ~600 tokens, encoding_format=float puis multivector, gelé puis main ; critère : 200, usage.truncated=true, prompt_tokens=total_tokens= tokens réellement consommés (≤512) ; multivector : compter les vecteurs servis (attendu 511 gelé avec EOS nul, 510 main après filtre C2) — verrouille « never silent ».
- [F2] usage = vrais comptes de tokens ONNX — protocole : 3 textes de longueurs connues (ex. 1 / 29 / 512 tokens, longueurs vérifiées au tokenizer) ; critère : usage.prompt_tokens = Σ ids post-troncature, jamais un comptage de mots.
- [F3] En-têtes durcis + gzip — protocole : GET /v1/models, /v1/health, POST /v1/embeddings avec Accept-Encoding: gzip ; critère : Cache-Control: no-store et X-Content-Type-Options: nosniff sur toutes les réponses applicatives ; Content-Encoding: gzip sur une réponse dense volumineuse.
- [F4] Corps 4 Mo — protocole : POST /v1/embeddings avec input ≈ 4,1 Mo ; critère : refus HTTP (413/400) explicite, serveur vivant ensuite, aucun texte journalisé.
- [F5] 503 slots_full = 1 s — protocole : batching.enabled=false + inference-slots=1, requête longue (512 tokens) puis seconde requête concurrente ; critère : la seconde reçoit 503, Retry-After: 1, error.cause=slots_full.
- [F6] max-chars 16 K sur MCP — protocole : tools/call embed, text de 16 385 caractères ; critère : erreur explicite « text too long », aucun appel moteur (pas de latence d'inférence).
- [F7] Sparse cap 2048 — protocole : texte long varié produisant > 2048 entrées lexicales ; critère : exactement 2048 paires servies, index strictement croissants, valeurs ≥ 0.
- [F8] Discriminateur 503 nginx vs serveur — protocole : flood via nginx.conf (comme CI nginx-e2e) en capturant les en-têtes ; critère : 503 nginx SANS Retry-After ni error.cause ; 503 serveur AVEC les deux.
- [F9] DNS-rebinding MCP (promesse README « Origin validation ») — protocole : POST /mcp avec en-tête Origin étranger + Accept: text/event-stream ; critère : refus (403) par la protection intégrée de quarkus-mcp-server-http (dns-rebinding-check.enabled=true par défaut), aucune session créée — confirme que le défaut de l'extension suffit sans config Jing-Embed.
- [F10] Mapping JINGEMBED_* exhaustif — protocole : binaire packagé (launcher sans -D), une variable à la fois parmi les ~20 clés de la table README ; critère : la valeur est effectivement appliquée (logs de démarrage ou comportement observable).

## Append secu (2026-12-20 ~23:20, axe sécurité)

- [SECU] Path traversal → 404 : GET /v1/embeddings%2F..%2F..%2Fetc%2Fpasswd, GET /v1%2F..%2Fmodels, GET /mcp/../v1/models, GET /%2e%2e/%2e%2e/v1/health — attendu 404/400, jamais 200 ni corps de fichier.
- [SECU] Body > 4 MB → 413 : POST /v1/embeddings avec corps JSON > 4 Mo (padding dans "input") — attendu 413, pas 400 ni 200.
- [SECU] Mauvaise méthode → 405 : PUT /v1/embeddings, DELETE /v1/models ; mauvais content-type → 415 : POST /v1/embeddings en text/plain — noter le corps de la réponse (attendu : NON OpenAI-shaped aujourd'hui — backlog mappers).
- [SECU] DNS-rebinding MCP : POST /mcp (initialize) avec header Origin: https://evil.example → 403 "Invalid origin" ; Origin: http://localhost:5173 → pas 403 ; sans Origin → pas 403. Faire les 3 cas en config par défaut (loopback, sans jeton).
- [SECU] CORS : OPTIONS /v1/embeddings avec Origin: http://localhost:5173 → 200 + Access-Control-Allow-Origin écho ; Origin: https://evil.example → pas d'ACAO (403 CORS).
- [SECU] En-têtes : GET /v1/models → vérifier X-Content-Type-Options: nosniff et Cache-Control: no-store présents ; POST /v1/embeddings avec Accept-Encoding: gzip → Content-Encoding: gzip.
- [SECU] Discriminateur nginx : pendant le flood CI-style, vérifier que les 503 renvoyés par nginx n'ont PAS de header Retry-After (vs 503 serveur = Retry-After présent).
- [SECU] Logs : démarrer avec jingembed.api-token et envoyer des textes de test uniques (ex. "SECU-SONDE-UNIQUE-42") → grep des logs console : 0 occurrence du texte ni du token.
- [SECU] /q/metrics : vérifier jvm_gc_pause_seconds = UNE seule famille (0 doublon de tags) + aucune famille # TYPE dupliquée.

## Marques [FAIT] (agent mesure, 2026-12-20 ~23:55)

- [FAIT 22:19] [SEED] Integrite jar gele -> data/00-integrite-2026-12-20.json (launcher f82be2a4 + app 05f4fd3e OK, tag v0.2.3=53b3d9c, main=3ee3168, jar main 1e7b1ee0)
- [FAIT 22:24] [SEED] Suite de tests main -> data/01-mvn-test-main-20261220-222409.log (131/131 verts, SHA jars inchangee apres)
- [FAIT 23:07-23:15] [SEED] Campagne S1/S2/S3 gele -> data/s123-frozen-2026-12-20T225435/ (S1 p50 185-204 ms, S2 2165-2276 ms, S3 569-930 ms ; protocole historique = warmup 0 + prechauffe 16c x64, pas warmup 50 - ecart consigne consigne)
- [FAIT 23:16-23:22] [SEED] A/B meme jour S1 gele vs main -> data/ab-s1-2026-12-20T231653/ (gele 148-167 ms vs main 166-170 ms : recouvrement confirme)
- [FAIT 23:25-23:26] [SEED] Sonde multivector int8 -> data/e-f12-2026-12-20T232541/ (gele : vecteur nul EOS sur textes courts, 511 vecteurs, truncated=true ; main : 0 nul, 3 vecteurs pour 测试)
- [FAIT 23:27-23:28] [SEED] Sondes API (models/health/CORS/token/400 tete absente) -> data/probes-api-2026-12-20T232710/ + data/fp32-2026-12-20T232834/ (400 v0.2.3 « available heads: [DENSE] (the official fp32 BAAI…) » vs main « model outputs: [dense, sparse, colbert] » ; CORS hostile 403 sans ACAO ; /q/metrics sans token = 401 exact)
- [FAIT 23:30-23:38] [PERF] Tail-latency 64c x512 w50 x3 + 16c x512 w50 x3 -> data/perf-extras-2026-12-20T233054/ (64c p50 6,99-7,80 s p99 7,37-9,70 s, 0 rejet ; 16c p50 1,95-2,10 s ; re-produit les tables 12-06)
- [FAIT 23:38-23:39] [PERF] Solo pur -> data/solo-2026-12-20T233817/ (p50 145,3/156,5/201,5 ms vs reference ~134 ms ; 1er run 0/0 car warmup 50 absorbait 30 req -> repris en 80 req)
- [FAIT 23:25-23:26] [F1] usage.truncated via API gelé+main -> data/e-f12-2026-12-20T232541/ (200, truncated=true, 512/512 ; multivector 511 vecteurs, 0 nul des deux cotes : la troncature coupe l EOS - ecart vs « 511/510 », cf. rapport §F1)
- [FAIT 23:25-23:26] [F2] usage = vrais comptes de tokens -> data/e-f12-2026-12-20T232541/ (TokenCounts DJL local : 3/31/512/16 = exact ; discriminateur 1 mot = 16 tokens)
- [FAIT 23:27] [F3] En-tetes durcis + gzip -> data/probes-api-2026-12-20T232710/ (nosniff + no-store sur models/health/POST ; Content-Encoding: gzip verifie)
- [FAIT 23:27] [F4] Corps 4 Mo -> data/probes-api-2026-12-20T232710/ (413, corps vide, serveur vivant apres)
- [FAIT 23:41] [F5] 503 slots_full = 1 s -> data/f10-env-2026-12-20T233935/ r8 (503, Retry-After: 1, cause slots_full, via env JINGEMBED_BATCHING_ENABLED=false)
- [FAIT 23:30] [F6] max-chars 16 K sur MCP -> data/mcp-2026-12-20T233026/ (« text too long (max 16384 characters) » en 116 ms = 0 inference)
- [FAIT 23:52] [F7] Sparse cap 2048 -> data/f7e-2026-12-20T234921/ (2048 entrees EXACTEMENT, index croissants, valeurs >= 0 ; non exercable a la config par defaut : 512 tokens -> max 279 entrees ; 8192-tokens fp32 > 60 s -> 503 wait_timeout par defaut, prouve avec wait-ms 300 s)
- [FAIT non executé localement] [F8] Discriminateur 503 nginx vs serveur -> nginx absent du poste (couvert par CI nginx-e2e) ; cote serveur mesure : 503 AVEC Retry-After + cause (F5, f7d)
- [FAIT 23:30] [F9] DNS-rebinding MCP -> data/mcp-2026-12-20T233026/ (Origin evil -> 403 sans session ; localhost:5173 -> 200 ; protection integrée de l extension suffit)
- [FAIT 23:39-23:44] [F10] Mapping JINGEMBED_* -> data/f10-env-2026-12-20T233935/ + data/f10b-2026-12-20T234352/ (15 clés prouvées appliquées via env ; allow-remote sans token demarre en loopback (controle = hors loopback uniquement), refuse sur 0.0.0.0)
- [FAIT 23:27] [SECU] Path traversal -> data/probes-api-2026-12-20T232710/ (%2F -> 404 ; mais /mcp/../v1/models et /%2e%2e/%2e%2e/v1/health -> 200 normalises vers les routes legitimes, jamais de fichier - ecart vs 404/400 attendu, cf. rapport §5.4)
- [FAIT 23:27] [SECU] Body > 4 MB -> data/probes-api-2026-12-20T232710/ (413)
- [FAIT 23:27] [SECU] Mauvaise methode 405 / mauvais content-type 415 -> data/probes-api-2026-12-20T232710/ (405/405/415, corps VIDES - ecart vs « NON OpenAI-shaped », cf. rapport §5.5)
- [FAIT 23:30] [SECU] DNS-rebinding MCP -> data/mcp-2026-12-20T233026/ (403 evil / 200 localhost / 200 sans Origin)
- [FAIT 23:27] [SECU] CORS OPTIONS -> data/probes-api-2026-12-20T232710/ (localhost:5173 -> 200 + ACAO echo ; evil -> 403 sans ACAO)
- [FAIT 23:27] [SECU] En-tetes -> data/probes-api-2026-12-20T232710/ (nosniff + no-store presents ; gzip OK)
- [FAIT non executé localement] [SECU] Discriminateur nginx -> nginx absent du poste (CI nginx-e2e)
- [FAIT 23:27] [SECU] Logs -> data/probes-api-2026-12-20T232710/ (0 occurrence du texte unique ni du token dans les logs console)
- [FAIT 23:27] [SECU] /q/metrics -> data/probes-api-2026-12-20T232710/ (jvm_gc_pause_seconds = 1 famille, 0 doublon, 79 familles, 0 # TYPE dupliquée)

Rapport complet : docs/verification-6-axes-2026-12-20/08-rapport-mesures.md
