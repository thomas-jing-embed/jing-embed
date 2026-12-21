# 11 — Backlog priorisé daté (vérification 6 axes, 2026-12-20)

> Consolidé par le lead à partir des rapports 01-07 (perf, scal, secu, design, fonct, plusval, veille)
> du 2026-12-20. Chaque entrée porte sa source (rapport + référence) et sa date. Règle : les
> corrections documentaires P1 s'appliquent sur branche dédiée avant toute communication ;
> les corrections de CODE passent par branche dédiée + tests avant/après + A/B même jour ;
> fusion uniquement sur GO explicite de Thomas. Rien n'est communiqué sans GO.

---

## P1 — avant toute communication (porte « 6 axes »)

### Documentation publique (README.md EN — sauf mention)

| # | Action | Source (rapport §) |
|---|---|---|
| P1-D1 | Roadmap : ajouter l'entrée « v0.2.3 — shipped (2026-12-15) » (texte exact fourni) | design D1 |
| P1-D2 | FAQ VPN : « Yes » → réponse nuancée int8 HF-only (VPN) vs fp32 ModelScope (sans VPN) | design D2 |
| P1-D3 | Ajouter les URLs de téléchargement (GitHub Releases + note miroirs) | design D3 |
| P1-D4 | Exemple Chine EN : SHA 40 hex complet + empreintes épinglées (au lieu de SHA court + allow-unpinned) | design D4 |
| P1-D5 | 503 : « queue_full (7 s) » → dynamique [7,60] s depuis 2026-12-09 (formule) — 3 rapports convergents | scal E1, secu §6, fonct §3.2 |
| P1-D6 | E6 : re-dater « had not been executed as of 2026-12-14 » → 2026-12-20 | scal E2 |
| P1-D7 | Paragraphe encoding_format/truncation : documenter l'écart du binaire PUBLIÉ v0.2.3 (511 vecteurs pour 512 tokens, vecteur EOS nul, `usage.truncated=false` à cette frontière ; main filtre les nuls via C2, cap 511 irréparable) — texte exact fourni | fonct §3.1 |
| P1-D8 | Table de config : ajouter `jingembed.colbert.max-batch` (16) et `jingembed.sparse.max-entries` (2048) | design D7, fonct §3.3 |
| P1-D9 | « no blank entries » : aligner la formulation sur le comportement (REST rejette vide, pas blanc-espace ; MCP rejette les deux) — DÉCISION : wording seul ou alignement code `isBlank` | fonct §3.4 |
| P1-D10 | Précisions de traçabilité perf : tables 30/11 et 06/12 sans JSON bruts (note), attribution du plafond 9,3 t/s (30/11, pas 12-07), tailles de matrices de la paire même-jour 13/12, double valeur 16c 1,9/1,74 s | perf C1-C5 |

### Docs satellites (liées depuis le README)

| # | Action | Source |
|---|---|---|
| P1-P1 | `docs/POSITIONNEMENT.md` : corriger « v0.2.0 ne sert QUE le dense » (faux depuis v0.2.2), miroir ModelScope par défaut (faux), dates périmées — textes exacts fournis | design P1-P4 |
| P1-R1 | `docs/recette-hybride.md` : titre « (v0.3) » → v0.2.2, pied de date, lien depuis le README, §3 renvoyé aux mesures T20 | design R1-R4 |
| P1-L1 | Committer `docs/deploy/nginx-expose.conf` + `docs/passe-lancement/` (ou retirer les références) — 4 liens 404 sur clone | design §4 |
| P1-ZH | `README_ZH.md` : appliquer Z1-Z16 (16 écarts dont 4 affirmations fausses : statut v0.2.1 dense-only, hf-mirror « prévu v0.2.2 », roadmap v0.3/v0.4 futures, TEI « 未实测 ») — textes exacts fournis, **propriété de la session ZH** (working tree déjà modifié par elle) | design §2.2 |
| P1-LC | `docs/LANCEMENT-CHINE.md` : LC1-LC6 (hf-mirror « prévu v0.2.2 », date 14/12 dépassée, 85/85 → 131/131, chiffres v0.2.3) — **propriété de la session stratégie** | design §2.5 |

### Code + CI (branche dédiée, tests avant/après, A/B même jour)

| # | Action | Source |
|---|---|---|
| P1-C1 | `StartupChecks` : longueur minimale du jeton ≥ 16 + test (hygiène 6.7 du 08/12 toujours ouverte) | secu §6.2 |
| P1-C2 | REST : rejeter les chaînes blanc-espace (`isBlank`) pour tenir « no blank entries » + test — si décision P1-D9 = alignement code | fonct §3.4 |
| P1-C3 | Tests de sécurité manquants : `SecurityHeadersQuarkusTest` (nosniff/no-store, gzip, 413, 405/415 après mappers), `CorsAndOriginQuarkusTest` (CORS + DNS-rebinding Origin étranger → 403), branche `allow-unpinned=true`, nginx-e2e : asserter l'ABSENCE de Retry-After sur les 503 du proxy | secu §6.4 |
| P1-C4 | `.github/workflows/release.yml` : `permissions: read-all` racine (défense en profondeur) | secu §6.3 |
| P1-C5 | `docs/deploy/jing-embed.service` : ajouter `TimeoutStopSec=120` (le défaut systemd 90 s coupe le drain à la limite) | scal E3 |
| P1-C6 | `nginx-fleet-e2e` en CI : la config flotte n'a AUCUNE validation continue (spec agent-28 Annexe B, T1-T7) — si non câblé avant communication, l'écrire dans le rapport comme « validée localement 2026-12-08, CI à câbler » | scal E4 |

---

## P2 — après communication (ne bloque pas le premier contact, visible si regardé)

1. **cosign/minisign des assets + provenance SLSA** (`id-token: write`) — avant la PROCHAINE release (les `.sha256` générés dans le même job que la publication ne prouvent rien contre un runner compromis). Source : secu §5.
2. **Mappers 405/415/404 OpenAI-shaped** + tests. Source : secu §5.
3. **Dockerfile : épingler le digest** de la base au premier build vérifié. Source : secu §5.
4. **E6 — drain réel** : Linux + nginx + SIGTERM sous charge → 0×5xx, temps de recouvrement (protocole agent-28 §2.4 ; valide la valeur 90 s). Source : scal T3.
5. **E4 — N machines** : 2 machines distinctes, somme des débits vs solo (seul chemin vers « N × C »). Source : scal T1.
6. **Campagne GPU datée** (RunPod/Vast.ai, protocole `flash/09-protocole-gpu-runpod-vast.md`) — seul chemin honnête vers « plus rapide du monde ». Source : perf §3.
7. **Worker rerank dédié** (head-of-line ×196,6, T20) — motivation reformulée : servir l'option expérimentale sans famine. Source : mémoire, 05-decision.
8. **Logs FR→EN** (Q7). Source : secu §5.
9. **`duplicate-zone` nginx** : renommer la zone `jingembed` par fichier de conf. Source : secu §5.
10. **Purge des `.part-*` au démarrage** (jugé acceptable pour v0.2.3 : résidus dans le cache local, jamais chargés). Source : secu §5.
11. **`scripts/hybrid.mjs` → importer `scripts/eval/scoring.mjs`** (post-gel 22/12, supprimer les copies locales). Source : fonct §4.
12. **Banc-zh : décision C6-suite** — adopter les 23 groupes (paires 14/16/24 retirées) ou réécrire les 3 paires avec Thomas ; re-dater les agrégats après décision. Source : 07-correctifs.
13. **Test `usage.truncated=true` à travers l'API** (ONNX, dense + multivector) — la promesse « never silent » n'a aucun test HTTP avec `true`. Source : fonct §4.
14. **12 tests/sondes manquants** ([F1]-[F10] + perf) : usage réels tokens ONNX, no-store/nosniff/gzip, 413, slots_full 1 s, max-chars MCP, cap sparse 2048, mapping JINGEMBED_* exhaustif, DNS-rebinding comportemental, blanc-espace REST. Source : fonct §4, secu §4.

## P3 — veille / hygiène (re-dater à chaque cycle)

1. **ORT 1.33** : re-scanner OSV pour zlib CVE-2026-85091 (au 2026-12-20 : aucune vulnérabilité rattachée à onnxruntime 1.32.0 — non corroboré, veille). Source : secu §7.
2. **jvm_gc_pause_seconds** : re-scrape Prometheus (non reproduit au scrape du 14/12 — rétrogradé veille). Source : secu §5.
3. **Bump DJL 0.41.0** ; re-vérifier TEI (PR #1027 ORT Dense), Vespa `colbert-embedder` + bge-m3, mcpproxy-go (porte vectorielle), Xinference route `/v1/assistant/mcp` — à chaque release concurrente. Source : veille §5.
4. **Canal mcpproxy-go à re-démontrer** : #31 fermée Not planned (24/11), mode `embedding_model` disparu de la doc actuelle — grep du code + issue à ouvrir avant de re-miser sur le canal n°1. Source : veille §3.
5. **Reproduction externe invitée** du protocole de bench (README l'invite déjà) ; benchs publics datés (TEI officiel, embeddings.cpp) pour situer Jing hors de la bulle du poste. Source : perf §3.

---

*Backlog consolidé le 2026-12-20 ~23:30 CET par le lead, à partir des 7 rapports d'axe (01-07). Les items P1-C* et P1-D* seront portés sur branches dédiées ; fusion sur GO explicite de Thomas uniquement.*
