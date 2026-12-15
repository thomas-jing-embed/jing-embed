# 02 — Plan d'exécution atomique (session Flash, 2026-12-14)

**Auteur :** lead (session Pro). **Destinataire :** session Flash (V4.1 Flash, effort max).
**Source :** `01-backlog.md`. **Contrainte absolue :** 98/98 verts après CHAQUE tâche ;
aucune tâche ne touche un fichier de la liste do-not-touch ; push/docker = approbation,
consignée dans `flash/ETAT.md` puis on continue.

**GATE d'entrée (Flash)** : ce fichier existe ET `pro/ETAT.md` commence par `REVUE-TERMINEE`.
Sinon écrire `EXECUTION-BLOQUEE` dans `flash/ETAT.md` et ne rien exécuter.

**Conventions de commandes** (Windows, depuis la racine `C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie`) :
- Build+tests ciblés : `mvn -B -ntp test -Dtest=<Classe>` ; complet : `mvn -B -ntp package`.
- Serveur réel : port 8858, modèle int8 en cache `.models`, flags production
  `-Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m -XX:MaxMetaspaceSize=256m -XX:+ExitOnOutOfMemoryError -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED`.
- Toute campagne de mesure : verrou `.bench-lock` (try/finally, ne tuer QUE son PID serveur),
  JSON brut + CSV RSS datés, machine consignée ; jamais deux campagnes en parallèle ;
  jamais de build pendant qu'un serveur tourne.
- Chaque mesure publiée : date + machine + commande + JSON ; p99 = 3 reps + warmup 50.

---

## Phase 0 — Mise en place (10 min)

**T0.1 Baseline.** `git status --short` (noter les fichiers des autres sessions, ne pas les
toucher) ; `git log --oneline -1` (attendu `29d8079`) ; `mvn -B -ntp package` → **98/98 vert
AVANT toute modification**. Copier le résumé surefire dans `flash/data/baseline.txt`.
*Acceptation :* exit 0, 98 tests, 0 fail/error/skip.

**T0.2 Journal.** Créer `flash/04-execution-log.md` (une entrée par tâche : id, statut,
preuve commande, test, mesure) et `flash/ETAT.md` (état courant + prochaine action exacte).

---

## Phase 1 — Correctifs unitaires sûrs, indépendants (S, pas de serveur)

Chaque tâche : modifier → `mvn -B -ntp test -Dtest=<Test>` → puis `mvn -B -ntp package` complet
au moins à la fin de la phase. Un commit par tâche OU par groupe cohérent (message + sign-off).

**T1 — C-C1 : message « encoding_format null ».**
- Fichier : `EmbeddingsResource.java` l.87-88 — remplacer `request.encodingFormat()` par
  `request.encodingFormat() == null ? "float" : request.encodingFormat()`.
- Test : étendre `EmbeddingsResourceTest` — lot 65 sans `encoding_format` → message exact
  « … maximum is 64 for encoding_format float … ».
- Acceptation : test vert, message sans « null ».

**T2 — C-C6 : écho tronqué du champ invalide.**
- Fichier : `EmbeddingsRequest.java` l.70-71 — tronquer l'écho à 64 caractères + « …(tronqué) ».
- Test : `EmbeddingsResourceTest` — `encoding_format` de 200 caractères → 400, message ≤ ~100
  caractères.
- Acceptation : test vert.

**T3 — C-C3 : `usage.truncated` vrai dès le pré-découpage.**
- Fichier : `OnnxEmbeddingEngine.java` l.336-338 — poser `truncated[i]=true` quand le
  pré-découpage s'applique ; extraire le seuil `maxTokens * 8` en constante package-private
  `PRE_TRUNC_CHARS_PER_TOKEN = 8` (testable).
- Test unit : nouvelle méthode package-private `preTruncate(String, int maxTokens)` testée sans
  modèle (coupe / ne coupe pas / drapeau) ; test de non-régression RÉEL au smoke (phase 4) :
  16 384 × « a » → `usage.truncated=true`.
- Acceptation : unit vert + smoke (phase 4) vert.

**T4 — C-C4 : `created` stable.**
- Fichier : `EmbeddingsResource.java` l.158 — `System.currentTimeMillis()/1000` → champ
  `private final long modelCreated = …` (instant du bean).
- Test : deux appels `/v1/models` successifs → même `created` (nouveau test).
- Acceptation : test vert. (Comportement observable changé — noté dans le journal pour Q1bis :
  sans objection, alignement OpenAI.)

**T5 — C-A5 : Retry-After par tête.**
- Fichier : `DynamicBatchingEngine.java` — `dynamicRetryAfter()` → `dynamicRetryAfter(OutputHeads)`
  divisant par `maxBatchFor(head)` ; appels l.162-163, l.168-169 avec la tête de `submit`.
- Test : `DynamicBatchingEngineTest` — SlowEngine, file de têtes COLBERT → retryAfter ≥ valeur
  attendue (16/batch), et dense inchangé.
- Acceptation : tests verts.

**T6 — C-A6 : contrôle de taille avant découpage.**
- Fichier : `DynamicBatchingEngine.java` `completeDense`/`completeHeads` — si
  `result.*().size() != allTexts.size()` → compléter TOUTES les futures en exception
  `IllegalStateException("engine result size mismatch")` (jamais de tranches mal alignées).
- Test : unit — moteur qui renvoie n−1 vecteurs → tout le lot échoue proprement.
- Acceptation : test vert.

**T7 — C-A4 : double-check `running` après `offer`.**
- Fichier : `DynamicBatchingEngine.java` `submit` — après `queue.offer`, si `!running` :
  `queue.remove(pending)` + décompte chars + lever `SHUTTING_DOWN`.
- Test : unit — boucle 500× close/submit concurrent (threads virtuels), assertion : aucun appel
  ne bloque > 2 s et la cause est toujours `SHUTTING_DOWN` ou `WAIT_TIMEOUT`, jamais silence.
- Acceptation : test vert, pas de flake (3 runs).

**T8 — C-H3 : exceptions dans les logs MCP.**
- Fichier : `EmbeddingMcpTools.java` (5 sites) — `LOG.errorf("…: %s", e.getMessage())` →
  `LOG.errorf(e, "…")`.
- Test : aucun changement de comportement — `mvn -B -ntp package` vert.
- Acceptation : vert.

**T9 — C-I3 : validation + timeout du sampler RSS.**
- Fichiers : `DelegatingEmbeddingEngine.java` (validation `jingembed.metrics.rss-refresh-seconds ≥ 1`
  à côté des autres) ; `WindowsRssProbe.java` (`p.waitFor(30, SECONDS)` sinon `destroyForcibly`).
- Tests : `StartupChecksTest`-like pour la validation (nouvelle assertion dans un test existant
  du profil) ; `WindowsRssProbeTest` inchangé vert.
- Acceptation : vert.

**T10 — C-D4 : bump MCP 2.1.1.**
- Fichier : `pom.xml` l.40 — `mcp.version` 2.1.0 → 2.1.1. Rien d'autre (même série stable,
  aucune API touchée — vérifié par la passe Pro sécurité du 13/12).
- Test : `mvn -B -ntp package` complet ; `git diff` du pom limité à la ligne de version.
- Acceptation : 98/98 + smoke MCP de la phase 4 (14/14).

**T11 — C-J2 : `timeout-minutes` sur les jobs CI.**
- Fichier : `.github/workflows/release.yml` — `timeout-minutes: 45` sur `build-test`,
  `build-gpu`, `nginx-e2e` ; `timeout-minutes: 120` sur `release`.
- Test : validation YAML locale (yq si dispo, sinon relecture) ; la CI du push validera.
- Acceptation : syntaxe valide (le run CI sur le commit en est la preuve).

**T12 — C-J3 : URL de doc systemd.**
- Fichier : `docs/deploy/jing-embed.service` l.21 — `github.com/jing-embed/jing-embed` →
  `github.com/thomas-jing-embed/jing-embed`.
- Acceptation : une ligne, relecture.

**Fin de phase 1 : `mvn -B -ntp package` → 98/98 (ou 98+nouveaux) verts, commit(s).**

---

## Phase 2 — Correctifs de concurrence plus profonds (M, toujours unit)

**T13 — C-A2 : fermeture après le worker.**
- Fichier : `DynamicBatchingEngine.java` `close()` l.506-527 :
  ```java
  running = false;
  worker.interrupt();                 // débloque take/poll
  try { worker.join(); }              // attend la fin du lot courant (sans timeout)
  catch (InterruptedException e) { Thread.currentThread().interrupt(); }
  // fermer le délégué SEULEMENT maintenant (workerAlive == false)
  ```
  (la boucle vérifie `running` partout : le worker sort après son lot courant ; l'interrupt ne
  touche pas un `session.run` natif en cours, exactement comme un SIGTERM réel).
- Test unit : moteur « ONNX-like » qui ignore les interrupts pendant 5 s puis répond ;
  `AtomicBoolean delegateClosed` ; assertions : `close()` ne revient pas avant la fin du lot,
  les futures du lot sont complétées (succès), `delegateClosed` vrai APRÈS le worker.
  Conserver le test existant `closeUnblocksPendingAndRejectsNew` vert.
- Risque : borne d'arrêt = durée du lot courant (≤ ~60-90 s pire cas mesuré). Documenter dans
  le journal + question Q5 (acceptation de cette borne, ou plafond + kill).
- Complément (contre-revue) : documenter/valider `quarkus.shutdown.timeout` ≥ 90 s dans
  `application.properties` (commenté, avec la justification mesurée) et dans le README § systemd
  — sans cela, Quarkus force l'arrêt à 30 s et annule le drain quoi qu'on fasse dans `close()`.
  Pas de changement de valeur par défaut sans mesure E6 (le protocole existe).
- Acceptation : tests verts ×3 (pas de flake).

**T14 — C-A1 + C-A3 : comptabilité exacte de la file.**
- Fichier : `DynamicBatchingEngine.java` :
  - `Pending` stocke `chars` (l.75-80) ;
  - admission atomique : `queuedChars.accumulateAndGet(chars, …)` → si > limite : rollback +
    `QUEUE_FULL` (remplace le check-then-act l.159-164) ;
  - sur timeout client (`WAIT_TIMEOUT`), le client ne décompte PAS : c'est l'ouvrier qui
    décompte au moment où il écarte l'item annulé (4 sites du runLoop, cf. C-A1) ;
  - invariant documenté en commentaire : « tout caractère en file est compté, rien deux fois,
    file vide ⇒ compteur 0 ».
- Tests unit (déterministes, gate/latches comme l'existant) :
  1. item timeout pendant un lot long → un nouvel item qui ferait dépasser le budget est
     refusé (preuve que le texte mort compte encore) ;
  2. après vidange par l'ouvrier, `queuedChars() == 0` et `queueDepth() == 0` ;
  3. admission concurrente : 16 threads, budget 1000, textes 100 → total admis ≤ 1000 chars
     (jamais de dépassement) ;
  4. non-régression : `charLimitRejetteLesTextesTropLongs`, `charLimitEstCompteeAvecLaBonneCause`
     restent verts.
- Risque : cœur du chemin chaud — re-mesurer S1 après (phase 4) pour prouver zéro régression
  (l'objectif est ≤ +2 % p50, sinon réexaminer).
- Acceptation : tests verts + S1 comparable.

**Fin de phase 2 : `mvn -B -ntp package` vert + commit.**

---

## Phase 3 — Tests MCP + nginx (M, sans nouveau serveur)

**T15 — C-G1 : tests MCP en CI (aucune dépendance nouvelle).**
- Fichier : nouveau `src/test/java/io/jingembed/McpToolsQuarkusTest.java` (QuarkusTest, moteur
  hash via `src/test/resources`) — client JSON-RPC Streamable HTTP en rest-assured pur :
  `POST /mcp` avec `Accept: application/json, text/event-stream`, corps
  `{"jsonrpc":"2.0","id":N,"method":"tools/list"|"tools/call","params":{…}}`.
  Assertions (≥ 8) : `tools/list` contient les 5 outils ; `embed("bonjour")` → `model`,
  `dimension`, `embedding[512]` ; `similarity` → `similarity` ∈ [0,1] ; `embed_sparse` →
  erreur explicite « available: float » (hash) ; `rerank` 21 docs → « too many documents » ;
  `rerank` query blank → erreur ; `embed` blank → erreur ; `similarity_sparse` → erreur explicite.
- Risque : le protocole Streamable HTTP (stateless) peut exiger un `initialize` préalable ou un
  header `mcp-session-id` — le smoke `flash/scripts/smoke-v022.mjs` de la passe 13/12 contient
  le client de référence : le copier pour les détails exacts (c'est une PREUVE existante, pas
  une nouvelle source).
- Acceptation : test vert + 98/98 global.

**T16 — C-J1 : sonde de bascule exemptée dans la config de référence + CI.**
- Fichiers :
  1. `docs/deploy/nginx.conf` — ajouter (aligné sur fleet/expose, modèles existants l.171/l.101) :
     ```nginx
     location = /v1/ready { proxy_pass http://jingembed; }
     location = /q/health/live { proxy_pass http://jingembed; }
     location = /q/health/ready { proxy_pass http://jingembed; }
     ```
  2. `.github/workflows/release.yml` job `nginx-e2e` — nouveau pas « sondes exemptées du rate
     limiting » : lancer le flood de 60 requêtes en arrière-plan, et DANS le même temps
     `curl -sf http://127.0.0.1:8080/v1/ready | grep -q '"status":"ok"'` ×3 et
     `curl -sf http://127.0.0.1:8080/q/health/live` → 200, sinon échec du job.
- Test local : `nginx -t` (si nginx Windows dispo, cf. passe-jour) sinon validation CI.
- Acceptation : `nginx-e2e` vert au push (preuve end-to-end : sous flood, la sonde passe).

**Fin de phase 3 : `mvn -B -ntp package` vert + commit.**

---

## Phase 4 — Mesures sur serveur réel (campagnes auto-contenues, verrou)

**T17 — C-I1 : vérifier le doublon `jvm_gc_pause_seconds`.**
- Commande : serveur hash (`java -Djingembed.engine=hash -jar target/quarkus-app/quarkus-run.jar`,
  port 8858, kill de SON PID en finally) puis
  `curl -s http://127.0.0.1:8858/q/metrics > flash/data/metrics-scrape.txt` ;
  `Select-String -Path … -Pattern '^# TYPE' | Group-Object` — toute famille émise deux fois =
  doublon.
- Si doublon : ajouter un bean `MeterFilter` (deny de la famille dupliquée — garder les
  `_bucket`/`_count` de la nouvelle), re-mesurer, test unit (`JingMetricsTest`).
- Acceptation : une seule famille par nom dans le scrape + `metricsShape` vert.

**T18 — C-B1 : protocole d'attribution mémoire (le livrable de mesure de la passe).**
- Campagne 1 (référence, 2 runs) : lancer le serveur int8 avec les flags production ; échantillon
  toutes les 2 s (PID du `java`) : `WorkingSet64`, `PrivateMemorySize64`, `VirtualMemorySize64`
  (Get-Process) + horodatage ; corréler avec les lignes console (« ONNX warmup done », « ready »).
  Après ready : attendre 30 s (repos), puis une requête dense 64 × 512 tokens, échantillonner
  pendant, puis 30 s après. Sortie : CSV + tableau des paliers (avant warmup / après warmup /
  repos / pic / après).
- Campagne 2 (variante expérimentale, NON committée sans décision) : patcher `warmup()` en
  lot minimal (1 texte court, garder le long ×1 si nécessaire), rebuild, rejouer la campagne 1.
- Conclusion écrite attendue : « au repos, commit = X Go avec warmup plein / Y Go avec warmup
  réduit ; 1re requête après warmup réduit = Z ms (vs référence) ; pic = W Go » → question Q2
  (commit ou non du warmup réduit).
- NOTE (important) : la variante est un brouillon local dans le working tree de la session
  Flash — la REVERTIR en fin de campagne si la décision est « non » ; ne jamais la mélanger aux
  commits des phases 1-3.

**T19 — C-C3 (smoke réel) + T10 (smoke MCP) : rejouer `flash/scripts/smoke-v022.mjs` augmenté.**
- Ajouts au smoke (nouveau fichier de la session, ne pas modifier l'original de la passe 13/12) :
  (1) `{"input":"a"×16384}` → 200 + `usage.truncated=true` ; (2) les 5 outils MCP → 14/14 comme
  le 13/12 (preuve de non-régression après T10/T15).
- Acceptation : toutes les assertions PASS, JSON daté dans `flash/data/`.

**T20 — C-D1 : saturation rerank MCP (protocole securite-agent §3.5).**
- Campagne : rerank 512 tokens + 20 docs × 512 tokens, concurrence 1/5/10/20 ; témoin `embed`
  1 texte pendant la saturation (p50/p99) ; JSON datés.
- Si dégradation mesurée du témoin (> 2× le p50 de repos) : préparer (sans committer) un
  sémaphore dédié `RERANK_MAX_CONCURRENT = 2` dans `EmbeddingMcpTools` + re-mesure — la valeur
  finale et le commit relèvent de la décision Q6.
- Acceptation : rapport daté « coût pire cas = X s ; dégradation témoin = Y % à N concurrents ».

**T21 — Référence de performance post-changements (garde-fou final).**
- `campagne.ps1 -Mode dense -Artifact quarkus -Scenarios s1` (3 reps, warmup 50, drift < 50 ms) :
  comparer p50 au 13/12 (133,7-153,9 ms) — écart ≤ +5 % attendu (même machine, mêmes flags).
- Acceptation : JSON daté + écart documenté (si > +5 % : bisecter entre T13/T14, ne rien
  committer de la phase 2 sans explication).

**T22 — Clôture Flash.**
- `mvn -B -ntp package` final vert ; `git status` : seuls les fichiers de la passe + les
  fichiers préexistants des autres sessions (jamais les leurs) ; `flash/ETAT.md` →
  `EXECUTION-TERMINEE` (ou `EXECUTION-BLOQUEE` si un GATE a échoué) ; push uniquement avec
  approbation (sinon consigné).

---

## 5. Ordre imposé et raisons

1. **T0** (baseline) → **Phase 1** (T1-T12 : unit, zéro serveur, zéro risque système) →
   **Phase 2** (T13-T14 : concurrence, tests déterministes AVANT toute mesure) →
   **Phase 3** (T15-T16 : tests MCP/CI) → **Phase 4** (T17-T21 : mesures, serveurs, verrou) →
   **T22**.
2. Les mesures (T17-T21) viennent APRÈS tous les correctifs : une seule campagne de référence
   finale couvre tout, et chaque campagne peut être bisectée si une régression apparaît.
3. Rien de la phase 2 n'est committé sans le S1 comparable (T21).
4. Les variantes expérimentales (warmup T18, sémaphore T20) ne sont JAMAIS dans les commits des
   phases 1-3 : branches locales de mesure, revertées si décision négative.
5. **Points de repli** : chaque phase se termine verte et committable — si le temps manque, la
   phase 1 seule est déjà une livraison valable (les P2 de la phase 2-3 sont alors reportés avec
   leur état exact consigné dans `flash/ETAT.md`) ; la phase 4 (mesures) est indépendante et peut
   être reprise plus tard sans casser quoi que ce soit.

## 6. Critères d'acceptation globaux

- 98/98 (ou 98 + nouveaux tests) verts à chaque étape, et verts en fin de session.
- Chaque P1/P2 traité a « avant / après » (test qui échouait puis passe, ou mesure datée).
- Aucune régression S1 > +5 % et aucun changement de mémoire > marge de bruit, documenté.
- Aucun contrat API/MCP modifié sans décision Thomas ; aucune dépendance nouvelle ;
  aucun fichier d'une autre session touché ; aucun tag/release.
- `flash/04-execution-log.md` complet (une entrée par tâche) + `flash/ETAT.md` = EXECUTION-TERMINEE.

---

*Prochaine étape : 03-questions-pour-thomas.md.*
