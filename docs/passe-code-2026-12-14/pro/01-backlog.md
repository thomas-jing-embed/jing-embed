# 01 — Backlog de la revue de code (2026-12-14)

**Auteur :** lead (session Pro). **Source :** `00-revue.md` (chaque ID renvoie à son constat).
**Règle :** cette liste est la SEULE liste autorisée pour la session Flash ; on n'y ajoute rien
sans une nouvelle preuve fichier:ligne ou une mesure datée. Rien n'est fait sans test ou mesure.

---

## 1. Constats classés

### P0 — corriger avant le lancement du 22/12
**Aucun.** Énoncé honnête : après lecture intégrale + contrôle des preuves 13/12, aucun défaut
produit/sécurité démontré ne bloque le binaire publié.

### P1 — à traiter dans la session Flash (2)

| ID | Constat (preuve dans 00-revue) | Effort |
|---|---|---|
| C-A2 | `close()` ferme la session ONNX sous le worker en pleine inférence (join 10 s expiré) → arrêt non propre, possible crash natif ; contredit le contrat E6 « bascule douce 0×5xx » | M |
| C-B1 | Attribution mémoire ouverte : 8,69-9,11 Go private au repos, jcmd refusé par le sandbox ; hypothèse n°1 = warmup 64×~512 tokens qui force l'arène ORT pire cas au démarrage | M (mesure) |

### P2 — prochaine fenêtre (idéalement Flash, sinon avant le gel) (8)

| ID | Constat | Effort |
|---|---|---|
| C-A1 | Budget `queue-char-limit` libéré au timeout du client alors que le texte mort reste en file → borne mémoire molle sous saturation | M |
| C-C2 | `input:[1,2,3]` (token array OpenAI) stringifié silencieusement en 3 textes → résultat faux muet | S (décision Q1) |
| C-C3 | Pré-découpage à `maxTokens×8` caractères sans `truncated=true` → troncature silencieuse sur textes répétitifs | S/M |
| C-D1 | 20 reranks concurrents saturent le pool worker Vert.x + CPU → à mesurer (protocole prêt), puis sémaphore dédié | M (mesure) |
| C-E1 | Fichier de modèle corrompu en cache → refus de démarrage permanent, sans purge ni instruction | M (décision Q3) |
| C-G1 | Aucun test automatisé des 5 outils MCP (smoke manuel 14/14 seulement) | M |
| C-I1 | Doublon possible `jvm_gc_pause_seconds` dans /q/metrics → scrape Prometheus rejeté (à confirmer, puis MeterFilter) | S/M |
| C-J1 | `nginx.conf` (référence CI) n'exempte pas `/v1/ready` du rate limiting → sonde de bascule 503 sous flood (incohérent avec fleet/expose) | S/M |

### P3 — dette assumée, après le lancement ou au fil de l'eau (29)

| ID | Constat | Effort |
|---|---|---|
| C-A3 | Admission par caractères non atomique (fusionné avec C-A1) | S |
| C-A4 | Course close/submit : item enfilé après le drain final → 60 s de blocage au lieu de SHUTTING_DOWN | S |
| C-A5 | `dynamicRetryAfter` divise par 64 même pour ColBERT (16) → Retry-After sous-estimé | S |
| C-A6 | Découpage `subList` sans contrôle de taille du résultat moteur | S |
| C-A7 | `inference-slots > 1` avec batching off ⇒ encodes concurrents sur un `HuggingFaceTokenizer` non thread-safe (défaut 1 = sérialisé par le sémaphore) — documenter, pas de code | S (doc) |
| C-B2 | `sparse.max-entries=2048` plafond mort en défaut (borne réelle = 512) — déjà documenté | — |
| C-B3 | `.part-*` laissés sur disque après échecs (documenté) — purge optionnelle | S |
| C-C1 | Message 400 « … for encoding_format null » (dette connue, mesurée) | S |
| C-C4 | `/v1/models.created` = maintenant à chaque appel (OpenAI attend un timestamp stable) | S |
| C-C5 | Mappers 405/415/404/parse-erreurs au format Quarkus, pas OpenAI | M |
| C-C6 | Écho non tronqué de l'`encoding_format` invalide dans le 400 | S |
| C-D2 | `rerank` accepte des documents blank | S |
| C-D3 | `top_k=0` → liste vide (documenter) | S |
| C-D4 | Bump MCP 2.1.0 → 2.1.1 (CVE-2026-149279, gratuit) | S |
| C-F2 | README : lot utile 8-16 pour documents longs (release notes OK) | S (doc) |
| C-F3 | Warmup 50 insuffisant en première passe — règle « pire passe » tenue | — |
| C-G2 | Pas de test HTTP 503 wait_timeout/shutting_down (couvert en unit) | — |
| C-G3 | `usage.truncated=true` non testé en CI (couvert par le smoke réel) | — |
| C-H2 | `hf-mirror.com` non autorisé → int8 inatteignable sans VPN en Chine (décision Q4) | S (décision) |
| C-H3 | `LOG.errorf` MCP sans l'exception → stacktrace perdue | S |
| C-I2 | Stall detector = faux positif pendant un lot long (à trancher par la mesure E6) | — |
| C-I3 | `rss-refresh-seconds` non validé ; `waitFor` sans timeout dans le sampler | S |
| C-I4 | Logs console FR pour un produit China-first (traduction à planifier) | L |
| C-J2 | `release.yml` sans `timeout-minutes` | S |
| C-J3 | URL `Documentation=` du service systemd = 404 | S |
| C-J4 | Dockerfile : base non épinglée (F13), start-period arbitraire | S |
| C-J5 | `scripts/push-public.ps1` périmé (décision Q8 : archiver/supprimer) | S |
| C-J6 | Signature cosign/minisign (après lancement, décision) | M |
| C-J7 | Risque « duplicate zone » si fleet + conf de base cohabitent (ligne de garde) | S |

---

## 2. Top 10 des changements à plus fort levier

Ordonné par levier (impact × probabilité ÷ risque), chaque item a un test ou une mesure :

1. **C-B1 — Attribution & réduction mémoire (mesure d'abord).** Levier : aujourd'hui, le warmup
   force le pire cas (64 × ~512 tokens) dans l'arène ORT au démarrage → **chaque déploiement paie
   le commit pire cas (~8,7-9,1 Go private), même s'il ne servira que des textes courts.** Un
   warmup réduit diminue le commit AU REPOS tant que le pire cas n'a pas été exercé (le pic après
   un vrai lot long reste inchangé — à dire honnêtement). Tout chiffre public mémoire en dépend.
   Mesure : campagne instrumentée (avant/après warmup) + variante warmup réduit.
2. **C-A2 — Arrêt propre.** Levier : le contrat E6 « bascule douce » devient vrai ; supprime un
   crash natif probabiliste à chaque SIGTERM pendant un lot long. Test : unit moteur lent.
3. **C-A1 (+C-A3) — Comptabilité exacte de la file.** Levier : la borne mémoire promise (64 MiB
   de texte en file) redevient une vraie borne sous saturation adversariale. Test : unit déterministe.
4. **C-C3 — `usage.truncated` honnête.** Levier : tient une promesse produit centrale (« never
   silent ») pour un coût d'une ligne + un smoke.
5. **C-C2 — Rejet des scalaires.** Levier : supprime une classe de résultats faux silencieux pour
   les clients OpenAI. Test : 400 explicite (remplace un test qui codifiait le défaut).
6. **C-I1 — Scrape Prometheus propre.** Levier : l'observabilité de production (jauges file/503/
   mémoire) devient réellement utilisable si le doublon est confirmé. Mesure : grep des familles.
7. **C-J1 — Sonde de bascule exemptée.** Levier : la bascule douce E6 fonctionne sous flood ; la
   config de référence et les deux variantes redeviennent cohérentes. Test : nginx-e2e étendu.
8. **C-E1 — Purge du cache corrompu.** Levier : supprime la panne « démarrage refusé pour
   toujours » sur lien flaky (Chine). Test : unit + scénario corrompu.
9. **C-D4 — Bump MCP 2.1.1.** Levier : défense en profondeur quasi gratuite (une ligne, CVE).
   Test : 98/98 + smoke.
10. **C-G1 — Tests MCP en CI.** Levier : le seul morceau de surface (5 outils) sans filet
    automatique ; sans nouvelle dépendance (JSON-RPC sur /mcp). Test : QuarkusTest.

### Liste « ne pas toucher » (do-not-touch)

**Fichiers d'autres sessions (même en lecture-écriture accidentelle, n'y PAS écrire) :**
- `README_ZH.md` (modifié par la session ZH)
- `docs/STRATEGIE.md` (modifié par une autre session)
- `docs/LANCEMENT-CHINE.md` (modifié par une autre session)
- `docs/deploy/nginx-expose.conf` (non committé, autre session)
- `docs/passe-lancement/`, `docs/cursus/`, `docs/formation-maths/`
- `docs/L-ASCENSION-JING-EMBED.docx`, `docs/build_ascension_docx.py`

**Preuves et artefacts (immutables) :**
- `docs/passe-nuit-excellence-2026-12-13/**` et `docs/passe-jour-excellence-2026-12-13/**`
  (preuves datées de passes terminées)
- `.bench-lock`, `.models/`, `target/` (jamais commités)

**Contrats et versions (gelés sans décision) :**
- Aucune dépendance nouvelle ; `quarkus.version`, `ort.version`, `djl.version`, `netty.version`
  gelés — seule exception pré-approuvée : `mcp.version` 2.1.0 → 2.1.1 (C-D4, P3).
- Aucun changement d'API publique sans décision Thomas (C-C2 et C-C4 changent un comportement
  observable → questions Q1 et inclus dans le plan avec accord).
- Aucun tag, aucune release, aucun push sans décision (règle de la passe).
- Aucune optimisation de performance sans mesure avant/après sur le même protocole (13/12).
- Les flags JVM de production (`-Xms256m -Xmx1g -XX:MaxDirectMemorySize=512m …`) : tout
  changement exige re-mesure S1/S2/S3 + mémoire.

**Hors périmètre (on n'élargit pas) :** frontend/playground, README_ZH, texte de lancement,
GPU, VPS Chine, E4/E6 (protocoles d'une autre passe — sauf si la mesure C-B1/C-A2 les exige,
auquel cas on les exécute tel quel, sans les modifier).

---

*Prochaine étape : 02-plan-execution.md.*
