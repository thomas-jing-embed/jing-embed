# 10 — Protocoles scalabilité (E4, E6, systemd/Dockerfile Linux, CI nginx expose)

**Rédigé :** 2026-12-13 (session FLASH). **Statut :** protocoles prêts, **non exécutés**
(sauf le smoke Dockerfile local tenté cette nuit — voir §4). Chaque protocole indique ce
qui est mesuré, le piège qui invaliderait la mesure, et le critère d'acceptation.

## 1. E4 — Linéarité 2 machines (le seul scaling de débit qui compte)

**Question :** deux instances sur **deux machines distinctes** derrière nginx donnent-elles
2× le débit ? La linéarité *même machine* est déjà **réfutée** (duo ≈ 1,0× le solo,
2026-12-07) : E4 teste la multiplication par les machines, pas par les processus.

**Piège n°1 (à ne pas répéter) :** `limit_req zone=jingembed burst=30 nodelay` du
`nginx.fleet.conf` limite **par IP à 10 req/s**. Un client de test unique sature cette
limite et les 503 comptés seraient ceux de nginx, pas du serveur → **pour E4 uniquement,
lever la limite** (config de test avec `rate=500r/s` ou `limit_req` commenté) et le
documenter ; la config de production, elle, ne change pas.

**Piège n°2 :** mesurer aussi le trajet **direct** de chaque instance (sans nginx) comme
baseline : sinon on attribue à la flotte un coût de proxy.

**Montage :** 2 VPS Linux x64 (≥ 8 Go RAM : pic natif ORT mesuré 4,43 Go sur 16 Go ;
≥ 4 vCPU), même version `v0.2.2`, modèle int8 en cache local, une instance par machine,
nginx `least_conn` sur le LB (nginx.fleet.conf, 2 lignes d'IP privées).

**Charge :** `scripts/bench.js` v2 inchangé, texte du protocole, batch 1.
- B1 : instance seule, direct `--concurrency 16 --requests 512 --warmup 50` (3 reps).
- B2 : flotte 2 machines via nginx, même charge (3 reps).
- B3 : `--open-loop --rate 6 --requests 180` sur la flotte (3 reps), pour la latence en
  régime réel.

**Mesures :** goodput textes/s, p50/p99, 0 rejet hors rate-limit ; `upstream_addr` nginx
(répartition) ; CPU/instance ; mémoire (WS/private).

**Critère d'acceptation :** ratio = débit(B2)/débit(B1) ≥ **1,8** (10 % de coût LB admis),
p99(B2) ≤ 1,5 × p99(B1), 0×5xx client. Tout ratio < 1,8 doit être expliqué (client saturé,
nginx single-thread, réseau) avant toute publication.

**Commandes (sur le client, même réseau que les machines) :**
```bash
node scripts/bench.js --url http://10.0.0.11:8848/v1/embeddings --concurrency 16 --requests 512 --warmup 50 --json > e4-direct-m1.json
node scripts/bench.js --url http://10.0.0.11:8848/v1/embeddings --open-loop --rate 6 --requests 180 --warmup 50 --json > e4-open-m1.json
node scripts/bench.js --url http://10.0.0.10/v1/embeddings   --concurrency 16 --requests 512 --warmup 50 --json > e4-fleet-2m.json
```
(sur le LB : `access_log logs/jingembed-fleet.log jingembed_fleet;` pour prouver la
répartition ; sur chaque instance : `curl -s 127.0.0.1:8848/v1/ready`).

## 2. E6 — Bascule douce (kill -TERM sous charge, 0×5xx visible)

**Question :** un arrêt gracieux (`systemctl stop`, SIGTERM) ou un crash (`kill -9`) d'une
instance sous charge produit-il des erreurs **visibles côté client** ?

**Comportement codé (source, v0.2.2) :** à l'arrêt, `DynamicBatchingEngine` marque l'état
`SHUTTING_DOWN` ; les requêtes encore **en file** reçoivent un **503 + `Retry-After: 120`**
(cause `shutting_down`), les lots **en vol** finissent ; le worker s'arrête proprement.
**Inconnue à mesurer :** le délai de drain effectif de Quarkus (`quarkus.shutdown.timeout`
non fixé dans `application.properties`) et le comportement Vert.x des requêtes en cours.

**Montage :** la flotte E4 (2 machines, nginx.fleet.conf) ; charge open-loop 6 req/s × 180
(3 reps) — reste **sous** la limite 10 r/s pour que les 503 éventuels soient ceux du
serveur, jamais de `limit_req`.
- A : SIGTERM pendant la charge (`systemctl stop jing-embed` = `kill -TERM`), client
  observateur = `bench.js` (compte 200/503/timeouts et `Retry-After`).
- B : crash brutal `kill -9` (le cas non gracieux, éjection `max_fails`).
- C : redémarrage, `/v1/ready` 200, trafic repris (3 cycles).

**Mesures :** distribution des statuts client, p99, **fenêtre de bascule** (ms entre
SIGTERM et reprise 100 % sur l'autre nœud), preuve `upstream_addr`/`upstream_status` dans
le log nginx, lignes serveur `shutting down`, temps de drain.

**Critère d'acceptation :** **0×5xx client** sur le trafic (hors 503 nginx de rate-limit
qui ne doit pas apparaître ici), bascule ≤ 2 s en loopback / ≤ `proxy_connect_timeout` en
réseau, 0 requête perdue ; en cas de 502 résiduel, il doit être **prouvé et daté** (le
contrat documenté dit : le client rejoue, le POST embeddings étant une fonction pure).

**Piège :** ne pas conclure depuis un test local Windows — le signal SIGTERM, `systemd` et
`TimeoutStopSec` n'existent pas à l'identique. E6 se mesure **sur Linux**.

## 3. Smoke systemd sur Linux réel (jamais exécuté)

**Cible :** Ubuntu 24.04 x64, ≥ 8 Go RAM, accès réseau à huggingface.co (téléchargement du
modèle au premier démarrage). **Acceptation :** service `active (running)`, `/v1/health`
200, `/v1/healthz` 200, modèle dans `/var/lib/jing-embed/models`, `kill -9` → redémarrage
automatique `Restart=on-failure`, port loopback uniquement.

```bash
# 1) app-image depuis la release v0.2.2 (vérifier le .sha256 publié)
curl -L -o jing-embed-linux-x64.zip https://github.com/thomas-jing-embed/jing-embed/releases/download/v0.2.2/jing-embed-linux-x64.zip
curl -L -o jing-embed-linux-x64.zip.sha256 https://github.com/thomas-jing-embed/jing-embed/releases/download/v0.2.2/jing-embed-linux-x64.zip.sha256
sha256sum -c jing-embed-linux-x64.zip.sha256
sudo unzip -q jing-embed-linux-x64.zip -d /opt/jing-embed-tmp && sudo mv /opt/jing-embed-tmp/jing-embed /opt/jing-embed
# 2) unité
sudo cp docs/deploy/jing-embed.service /etc/systemd/system/jing-embed.service
sudo systemctl daemon-reload && sudo systemctl enable --now jing-embed
# 3) preuves
systemctl --no-pager status jing-embed
curl -sf http://127.0.0.1:8848/v1/healthz && echo OK
sudo ls -la /var/lib/jing-embed/models
# 4) crash -> redemarrage (attendu : Restart=on-failure, StartLimitIntervalSec=0)
sudo kill -9 $(systemctl show -p MainPID --value jing-embed); sleep 8; systemctl --no-pager status jing-embed | head -20
# 5) SIGTERM propre -> 0 erreur, arret
sudo systemctl stop jing-embed
journalctl -u jing-embed --no-pager -n 40
```
**Marquer « à vérifier » :** le mapping `JINGEMBED_MODEL_DIR` → `jingembed.model.dir`
(SmallRye) n'a jamais été confirmé sur Linux ; si le modèle n'apparaît pas dans
`/var/lib/jing-embed/models`, le repli documenté est
`JAVA_TOOL_OPTIONS="-Djingembed.model.dir=/var/lib/jing-embed/models"` dans l'unité.

## 4. Smoke Dockerfile (local, cette nuit) + VPS

**But :** le `docs/deploy/Dockerfile` n'avait jamais été construit ni exécuté.
**Exécution locale réelle (Linux conteneur, Docker Desktop) :** construction depuis
`target/quarkus-app`, modèle int8 monté depuis `.models`, moteur onnx, port 8849.
Critères : image construit, `/v1/health` 200, `/v1/embeddings` 200, **sans**
`JINGEMBED_ALLOW_REMOTE` le conteneur écoute `127.0.0.1` (injoignable de l'hôte → attendu),
**avec** `JINGEMBED_ALLOW_REMOTE=true` mais **sans** jeton → **refus de démarrer**, avec
jeton → 200 avec `Authorization: Bearer`.
Statut et preuves : voir `flash/11-smoke-docker-linux.md` (résultat daté).

**Sur VPS (à faire) :**
```bash
unzip jing-embed-jar-linux-x64.zip -d /tmp/jingapp   # contenu = quarkus-app
cd /tmp/jingapp && docker build -f <repo>/docs/deploy/Dockerfile -t jing-embed:0.2.2 .
docker volume create jingembed-models
docker run -d --name jing -p 8848:8848 -v jingembed-models:/models jing-embed:0.2.2
sleep 5; docker ps --format '{{.Names}} {{.Status}}'   # HEALTHCHECK : start-period 600 s
curl -sf http://127.0.0.1:8848/v1/healthz
docker exec jing curl -sf http://127.0.0.1:8848/v1/healthz
```
**Pièges connus :** la base `eclipse-temurin:21-jre-noble` est flottante (épingler un
digest au premier build vérifié) ; le HEALTHCHECK attend 600 s (premier téléchargement du
modèle) ; le conteneur tourne uid 10001 et `/models` doit rester inscriptible.

## 5. Job CI « nginx expose » (jamais câblé)

La config `docs/deploy/nginx-expose.conf` (TLS + auth_basic obligatoire + real_ip) est
livrée mais **aucune CI ne la valide** — gate de vitrine publique. Job prêt à coller dans
`.github/workflows/release.yml` : `flash/scripts/ci-nginx-expose-job.yml`.

Ce qu'il prouve : `nginx -t` avec la config réelle ; HTTP→HTTPS 301 ; 401 sans
authentification ; 200 health + 200 embeddings avec auth ; flood → 503 du rate-limiter ;
arrêt propre. **Dépendance bloquante :** `docs/deploy/nginx-expose.conf` est encore un
fichier non committé d'une autre session — le job ne peut être câblé qu'après son commit
(et un `git mv`/commit ne peut pas être fait par cette session, périmètre `flash/`).
