# Axe Performance — Profilage de la requête solo (~134 ms, 29 tokens) : répartition mesurée, plus aucune « boîte noire session.run »

**Agent :** agent-25 (profileur, axe performance)
**Date des mesures :** 2026-12-08, ~12:44–12:56 (journée CHARGÉE — voir §6)
**Machine :** AMD Ryzen 5 7520U (vérifié : `PROCESSOR_IDENTIFIER=AMD64 Family 23 Model 160` = Zen 2, AVX2, sans AVX-512 ; 4 cœurs physiques / 8 logiques ; `NUMBER_OF_PROCESSORS=8`), 16 Go RAM, Windows 11 10.0, OpenJDK 25.0.3 Temurin (25.0.3+9-LTS)
**Commit produit mesuré :** `a444c70b0150ebf4da893329f0fe16f30f1f343e` (`git rev-parse HEAD`)
**Verrou :** `.bench-lock` tenu du 2026-12-08 12:40:18 au ~12:58, puis retiré ; serveur tué, port 8848 vérifié fermé, aucun processus java résiduel.
**Règle respectée :** zéro modification du code source — deux harnais Java autonomes écrits dans `docs/passe-jour-2026-12-08/data/`, qui rejouent le chemin exact du produit.

---

## 1. Verdict exécutif

1. **La répartition du solo est maintenant mesurée, phase par phase.** En moyenne aujourd'hui (machine chargée) : `session.run` = **252,6 ms = 87,3 %** du total HTTP ; « reste » (HTTP + Jackson + fenêtre de batching + parsing client) = **36,0 ms = 12,4 %** ; tokenisation = 0,52 ms (0,2 %) ; création des tenseurs = 0,14 ms ; post-traitement (extraction + normalisation L2) = 0,16 ms. En p50 : run = 90,4 % du total. L'affirmation « l'essentiel est dans session.run » est remplacée par des **parts mesurées**.
2. **L'intérieur de session.run est décomposé aussi** (sans toucher au produit, via le profiling ORT) : les multiplications matricielles = **65,5 %** du run (`DynamicQuantizeMatMul` 1 097 µs/appel, `MatMulIntegerToFloat` 803 µs/appel), Transpose + DynamicQuantizeLinear ≈ 9 %, Gelu + SkipLayerNormalization ≈ 5 %, le reste en petits élémentaires (Gather/Reshape/Add/Mul/Shape…).
3. **Le « ~134 ms solo » historique est le PLANCHER, pas le régime établi.** Aujourd'hui : min = 135,5 ms (HTTP) / 132,0 ms (run in-process) — fidèle au 134 ms historique — mais p50 = 260,5 ms, moyenne = 289,4 ms, p99 = 693,4 ms. La campagne de référence était un **audit de NUIT** (machine quasi vide) ; aujourd'hui la machine est chargée (Docker Desktop, 2× DeepSeek Harness, 3× node, chrome — §6). L'ancre boucle fermée c16 le confirme : **4,56 t/s aujourd'hui vs 9,3-9,4 t/s de nuit**. Aucune régression produit détectée (le plancher colle au chiffre historique) ; c'est la **charge machine** qui diffère.
4. **Verdict profiling ORT Java 1.32.0 : OUI, l'API l'expose et ça marche au runtime.** `OrtSession.SessionOptions.enableProfiling(String)` / `disableProfiling()` (prouvé par `javap`), fichier de profil produit (57,5 Mo, 51 252 événements, nom `<préfixe>_<date>_<heure>_<pid>.json` dans le CWD). Coût mesuré du profiling : **+16 %** sur le run (292,7 ms profilé vs 252,6 ms non profilé) → outil de diagnostic uniquement, jamais en production.
5. Détail honnête : le texte du bench fait **29 tokens réels**, pas 28 (le commentaire de `scripts/bench.js` dit « ~28 » — à corriger dans le commentaire, c'est une ligne de doc).

---

## 2. Méthode — zéro modification du code source

Deux harnais Java autonomes, compilés et exécutés depuis `docs/passe-jour-2026-12-08/data/` contre les jars de `.m2repo` :

| Harnais | Rôle | Fidélité au produit |
|---|---|---|
| `Profileur134.java` | (a) 1 000 encodages chronométrés du payload exact de bench.js (warmup 200) ; (b) pipeline complet rejoué 400× (warmup 50) avec chronométrage séparé de 4 phases | Mêmes options de session que `OnnxEmbeddingEngine.load` : `ALL_OPT`, intra-op = cœurs−1 = **7**, inter-op = **1** ; même modèle (`gpahal-bge-m3-onnx-int8`, `model_quantized.onnx`, SHA épinglé vérifié par le serveur) ; même tokenizer (`tokenizer.json`, DJL HuggingFaceTokenizer 0.40.0) ; chemin copié fidèlement : `encode → getIds/getAttentionMask → pad → createTensor(long[][])×2 → session.run(Map, Set.of("dense_vecs")) → getFloatBuffer → readPooledRows(1,1024) → l2Normalize` (copie exacte de `Vectors.l2Normalize`) ; fermeture des ressources dans le même ordre que le try-with-resources du produit |
| `OrtProfilingProbe.java` | verdict API + effet runtime du profiling, puis parse du fichier de profil (mode `parse`) en top opérations | Mêmes options + `enableProfiling("profil-ort")` avant `createSession` ; 50 inférences 1×28 |

JVM du harnais identique au protocole serveur : `-Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true` (+ `-Dai.djl.offline=true` et `DJL_CACHE_DIR` vers le dossier data pour respecter le sandbox — sans effet sur la mesure, extraction faite avant le warmup).

Serveur mesuré au bench : **commande exacte du protocole** `java --% -Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true -Djingembed.model.dir=C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models -jar target\quarkus-app\quarkus-run.jar` — démarrage 10,7 s, warmup ONNX **157 ms** (log), santé OK en ~4,5 s.

---

## 3. Mesures brutes (2026-12-08, journée chargée)

### 3.1 Tokenisation (1 000 encodages du payload de bench.js, 29 tokens vérifiés)

| | mean | p50 | p95 | p99 | max |
|---|---|---|---|---|---|
| encode (texte fixe du bench) | **0,138 ms** | 0,115 ms | 0,242 ms | 0,495 ms | 1,27 ms |

Variante « textes distincts » : **repli documenté** (`fallbackUsed=true`) — le mot « sémantique » est multi-token, donc AUCUN candidat de remplacement n'a produit exactement 29 tokens (le filtre de vérification a tout rejeté) ; la mesure est restée sur le texte fixe (mean 0,137 ms). La tokenisation d'un texte de 29 tokens coûte **≈ 0,1–0,5 ms**.

### 3.2 Pipeline in-process (400 itérations, warmup 50) — chemin exact du produit

| Phase | mean | p50 | p95 | p99 | min | max |
|---|---|---|---|---|---|---|
| encode | 0,52 ms | 0,34 ms | 0,98 ms | 3,85 ms | 0,27 ms | 13,5 ms |
| pad + createTensor ×2 | 0,14 ms | 0,09 ms | 0,36 ms | 0,98 ms | 0,04 ms | 3,5 ms |
| **session.run (1×29)** | **252,61 ms** | **235,50 ms** | 422,95 ms | 630,30 ms | **132,01 ms** | 671,61 ms |
| extraction + L2 | 0,16 ms | 0,08 ms | 0,28 ms | 1,06 ms | 0,06 ms | 16,6 ms |
| **total in-process** | **253,43 ms** | 236,36 ms | 425,28 ms | 631,00 ms | 132,54 ms | 674,55 ms |

Somme des moyennes = 253,43 ms = total moyen (cohérence interne parfaite). `normAfterNormalize = 1,0` (exécution fidèle).

### 3.3 HTTP solo — bench.js v2 (concurrence 1, 200 requêtes, warmup 50, 0 erreur)

| min | p50 | p90 | p95 | p99 | max | moyenne |
|---|---|---|---|---|---|---|
| 135,5 ms | 260,5 ms | 468,5 ms | 551,3 ms | 693,4 ms | 829,3 ms | **289,4 ms** |

### 3.4 Ancre sanité — boucle fermée c16 (192 requêtes, warmup 32, 0 erreur)

**4,56 t/s** (p50 2 811,6 ms, p99 4 456,0 ms) — à comparer aux **9,3-9,4 t/s** de l'audit de nuit 2026-12-07 : facteur ≈ 2×, voir §6.

### 3.5 Intérieur de session.run — session PROFILEE (50 inférences 1×28, entrée factice, répartition indicative)

| Opération (op_name) | appels | total (50 runs) | µs/appel |
|---|---|---|---|
| DynamicQuantizeMatMul | 6 100 | 6 690,9 ms | 1 096,9 |
| MatMulIntegerToFloat | 3 600 | 2 889,8 ms | 802,7 |
| Transpose | 4 800 | 532,9 ms | 111,0 |
| DynamicQuantizeLinear | 3 600 | 457,9 ms | 127,2 |
| Gelu | 1 200 | 382,7 ms | 318,9 |
| SkipLayerNormalization | 1 200 | 366,7 ms | 305,6 |
| Reshape | 4 900 | 351,5 ms | 71,7 |
| Gather | 4 000 | 264,0 ms | 66,0 |
| Mul / Add / Unsqueeze / Shape / LayerNormalization / Softmax / Sqrt | — | 236,2 / 236,2 / 199,3 / 167,7 / 165,1 / 152,5 / 150,2 ms | 62–132 |

**MatMuls (2 premières lignes) = 9 580,7 ms / 14 633,0 ms (`SequentialExecutor::Execute`) = 65,5 % du run profilé.** Les 15 opérations dominantes totalisent ≈ 265 ms/run — cohérent avec le run non profilé à 252,6 ms (l'écart = surcoût du profiling).

---

## 4. La répartition demandée (bilan)

Moyennes (additives) — données : `data/profil-solo-134ms-bilan.json` :

| Part | ms | % du total HTTP moyen (289,4 ms) |
|---|---|---|
| Tokenisation (encode) | 0,52 | 0,2 % |
| Création des tenseurs | 0,14 | < 0,1 % |
| **session.run** | **252,61** | **87,3 %** |
| Post-traitement (extraction + L2) | 0,16 | < 0,1 % |
| **Reste** (HTTP/Vert.x + Jackson requête+réponse ~12 Ko + fenêtre dynamic-batching 2 ms + file/sémaphore + parsing client node) | **35,99** | **12,4 %** |

Base p50 : run 235,50 ms / total 260,52 ms → **90,4 %** ; reste p50 ≈ 25,0 ms.

**Le « reste » (25–36 ms) dépasse la fenêtre de batching (2 ms) d'un facteur 10** : il contient de la marge non identifiée (pile HTTP + sérialisation Jackson + GC serveur sous charge). Le décomposer exigerait d'instrumenter la couche REST = modification du code → hors de mon périmètre ; correctif proposé au §8.

---

## 5. Verdict API ORT 1.32.0 — profiling

- **Exposé : OUI.** `javap -classpath onnxruntime-1.32.0.jar 'ai.onnxruntime.OrtSession$SessionOptions'` montre `enableProfiling(String) throws OrtException` et `disableProfiling()` (2026-12-08).
- **Fonctionnel : OUI, vérifié au runtime.** `enableProfiling("profil-ort")` avant `createSession` → au `session.close()`, un fichier `<préfixe>_<date>_<heure>_<pid>.json` est écrit dans le CWD (ici 57 494 012 octets, 51 252 événements trace, `cat:"Node"` avec `op_name`, `dur` en µs, formes d'entrée/sortie, stats de threads et mémoire par nœud — extrêmement riche).
- **Coût :** run profilé moyen ≈ 292,7 ms vs 252,6 ms non profilé → **+16 %**. Diagnostic uniquement.
- **Format :** un événement JSON par ligne (pas un objet JSON unique) — piège pour les parseurs naïfs (mon premier parseur nom→dur a échoué car l'ordre réel des champs est `cat,pid,tid,dur,ts,ph,name,args`).

---

## 6. Le « mystère 134 ms » — résolu par la mesure

- Le **plancher** d'aujourd'hui colle exactement au chiffre historique : min HTTP 135,5 ms, min run 132,0 ms, warmup serveur 157 ms. **Le produit n'a pas régressé.**
- Mais la **moyenne** aujourd'hui (289 ms) et la **variance** (p99 693 ms, max 829 ms) n'ont rien à voir avec un « 134 ms » stable : la distribution s'étale de 135 à 830 ms.
- **Cause probable identifiée : la charge machine.** Inventaire des processus au moment des mesures (CPU cumulé depuis le démarrage) : `Docker Desktop` (251 s CPU — VM WSL2 active), 2× `DeepSeek Harness` (1 131 s + 459 s), 3× `node` (dont un à 1,7 Go WS), 4× `chrome`, `msedgewebview2` — sur **4 cœurs physiques**. Le plan d'alimentation est « Utilisation normale » (pas le mode économie). `Get-Counter` refusé par le sandbox (documenté, pas contourné).
- La campagne de référence (9,3-9,4 t/s, « 134 ms solo ») était l'**audit de NUIT** (2026-12-07) : machine quasi vide. Aujourd'hui : 4,56 t/s en c16, soit ≈ 2× plus lent — même facteur que run 252,6 ms vs plancher 132 ms, et que 8,7 ms/token aujourd'hui vs 4,6 ms/token de nuit. Tout est cohérent avec un facteur de charge ≈ 2×.
- **Conséquence pour le projet :** tout chiffre officiel doit être re-mesuré en conditions contrôlées (nuit ou machine dédiée) ET accompagné de l'inventaire des processus au moment du run. Les chiffres d'aujourd'hui restent valides pour la **répartition** (toutes les parts mesurées dans les mêmes conditions), pas pour les absolus du README.

---

## 7. Limites

1. « Reste » (12,4 %) non décomposé — exige d'instrumenter la couche REST (modification du code, hors périmètre ; proposition au §8).
2. Profiling sur session dédiée avec entrée factice 1×28 (ids 1..100) : valeurs arbitraires, répartition interne indicative uniquement (les poids ne dépendent pas des valeurs, mais les chemins de quantisation dynamique peuvent varier légèrement avec la distribution réelle des activations).
3. Textes distincts : repli documenté (cf. §3.1) — la mesure d'encodage porte sur le texte unique du bench.
4. Split calculé sur les moyennes (additives) ; les p50 ne s'additionnent pas — les deux bases sont données.
5. Absolus du jour ≠ chiffres de référence du README (charge machine, §6).

---

## 8. Recommandations

1. **Re-mesurer de nuit** (machine déchargée) pour les chiffres officiels : attendre un run moyen ≈ 135–160 ms et c16 ≈ 9,3 t/s ; publier min/p50/moyenne/p99 + inventaire processus.
2. **Correctif produit proposé (jamais appliqué par moi)** : timer optionnel par phase (encode / run / post / sérialisation) activable par propriété `jingembed.debug.phase-timing=true`, loggé en DEBUG par requête — validerait ce split in situ, dans le vrai serveur, sans harnais.
3. **Profiling ORT réutilisable** : `enableProfiling(prefix)` + le mode `parse` de `OrtProfilingProbe.java` (top opérations par temps cumulé) — à sortir pour tout diagnostic perf futur.
4. **Doc à corriger** : `scripts/bench.js` ligne 46-47 dit « ~28 tokens » → mesuré **29** (et l'état du projet dit « 28 tokens » pour le solo).
5. **Optimisation suivante** : 65 % du run = MatMuls int8 (marge faible sans changer de moteur) ; les vrais leviers mesurés restent le batching (marginal ≈ 107 ms/texte au lot, ×13,6 déjà mesuré) et la **réduction de variance** (p99 = 693 ms aujourd'hui — creuser GC serveur, plan d'alimentation, contention machine).

---

## 9. Fichiers produits (docs/passe-jour-2026-12-08/)

| Fichier | Contenu |
|---|---|
| `profil-solo-134ms.md` | ce rapport |
| `data/Profileur134.java` | harnais de phases (réutilisable) |
| `data/OrtProfilingProbe.java` | sonde profiling ORT + parseur de profil (réutilisable) |
| `data/profil-solo-134ms-parts.json` | mesures brutes des phases in-process + tokenisation |
| `data/profil-solo-134ms-http.json` | bench.js brut solo (distribution complète, 150 latences) |
| `data/profil-solo-134ms-http-c16.json` | bench.js brut c16 (ancre sanité) |
| `data/profil-solo-134ms-bilan.json` | le split calculé (parts, %, base p50) |
| `data/profil-solo-134ms-ort-profiling.json` | verdict API profiling (premier run) |
| `data/profil-solo-134ms-ort-profile-brut.json` | profil ORT brut (57,5 Mo, 51 252 événements) |
| `data/profil-solo-134ms-ort-topnodes.json` | top opérations/nœuds du profil |
| `data/profil-solo-134ms-server.log` / `.err` / `.pid` | logs et PID du serveur de bench |

*Rapport généré par l'agent profileur (agent-25) de la passe-jour 2026-12-08. Aucune ligne du code source produit n'a été modifiée ; le serveur a été arrêté et le verrou `.bench-lock` libéré (vérifié).*
