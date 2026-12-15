# 05 — Contre-revue (passe adversariale du Pro sur ses propres constats)

**Auteur :** lead (session Pro). **Méthode :** attaque systématique de chaque P1/P2 du
`01-backlog.md` et du plan `02-plan-execution.md` — hypothèse alternative, vérification de la
preuve, test de la conséquence. Les attaques qui ont modifié un livrable sont marquées
**[CORRIGÉ]**. Rien n'entre au go/no-go sans avoir survécu à cette passe.

---

## 1. Attaques sur les constats

### A1. « C-A2 est-il vraiment P1 ? » — OUI, et la contre-revue a trouvé un 2e défaut du même contrat.
- Attaque : le processus s'arrête de toute façon ; un crash à l'arrêt ne perd rien (stateless) ;
  le 5xx client pendant un lot de 60 s est inévitable (nginx `proxy_read_timeout` 65 s).
- Réponse : la sévérité ne tient pas au 5xx, mais au **contrat E6 déclaré** (« bascule douce,
  0×5xx », protocole prêt, jamais exécuté) : le code actuel ne peut PAS le tenir — fermeture de
  session sous `session.run` actif. P1 maintenu.
- **[CORRIGÉ]** Découverte en attaquant : même un `close()` parfait ne suffit pas —
  `quarkus.shutdown.timeout` = 30 s par défaut < lot pire cas 60,09 s mesuré → Quarkus force
  l'arrêt avant la fin du drain. Ajouté à 00-revue C-A2 et à T13 (config ≥ 90 s, documentée,
  valeur à valider par la mesure E6).

### A2. « Le warmup est-il vraiment le suspect n°1 de la mémoire ? » — Suspect oui, MAIS le gain doit être énoncé honnêtement.
- Attaque : l'arène ORT grandit de toute façon au premier lot long et ne rétrécit pas → réduire
  le warmup ne change PAS le pic ; le gain « −6-7 Go » serait un mensonge.
- Réponse : exact pour le PIC. Le vrai levier est ailleurs : **aujourd'hui, chaque déploiement
  paie le commit pire cas dès le démarrage, même s'il ne servira que des textes courts** (le
  warmup force 64 × ~512 tokens). **[CORRIGÉ]** : formulation du Top 10 et de Q2 refaite —
  « commit AU REPOS réduit tant que le pire cas n'a pas été exercé ; pic inchangé ». La mesure
  T18 tranche l'hypothèse elle-même (jcmd refusé par le sandbox le 13/12 → l'argument statique
  « JVM ≤ 1,8 Go par flags, le reste est natif » reste le seul disponible avant la campagne).

### A3. « C-C3 : 16 384 caractères répétitifs peuvent-ils vraiment tokeniser ≤ 512 après la coupe ? »
- Attaque : jamais mesuré → l'affirmation « usage.truncated=false mensonger » est spéculative.
- Réponse : la preuve fichier:ligne est le MÉCANISME (pré-coupe sans drapeau, l.336-346) ; la
  démonstration empirique est le smoke T19 (une requête, une ligne). Le constat est rédigé
  « possible/à confirmer », pas « prouvé » — et le correctif (poser le drapeau dès la pré-coupe)
  est correct dans TOUS les cas, que le cas dégénéré se produise ou non. P2 maintenu.

### A4. « C-A1 est-il un trou illimité ? » — Non, borné, donc P2 et pas P1.
- Attaque : si le compteur sous-compte les items morts, la file peut-elle déborder sans fin ?
- Réponse : non — la file reste bornée par `queue-size` (256) ; le dépassement de budget est
  ≤ ~2× la limite de caractères (items morts non comptés + nouvelles admissions), jamais plus.
  **[CORRIGÉ]** : impact précisé dans 00-revue (« jusqu'à ~2× le budget, borné par la capacité »).
  P2 maintenu (borne molle ≠ borne absente).

### A5. « C-C2 : qui envoie des token arrays à un serveur local ? »
- Attaque : pattern client rare → P3.
- Réponse : la sévérité vient de la **contradiction interne** : le README l.427-428 promet
  « no token arrays » rejetés, le code stringifie les tableaux plats d'entiers. Un contrat
  public non tenu avec résultat faux SILENCIEUX vaut P2, quelle que soit la fréquence.
  **[CORRIGÉ]** : la contradiction README est citée dans 00-revue. Le correctif change un
  comportement observable → question Q1 avec repli « préparer sans committer ».

### A6. « C-I1 : le conflit jvm_gc_pause_seconds existe-t-il vraiment ? »
- Attaque : aucun rapport ne l'a observé ; le test `metricsShape` passe en CI.
- Réponse : `metricsShape` prouve la PRÉSENCE de familles, pas l'absence de doublons (le serveur
  Prometheus, pas /q/metrics, échoue sur les familles dupliquées). Micrometer 1.17.1 a retiré
  l'ancien JvmGcMetrics — le doublon est donc possible mais non démontrable statiquement. Le
  plan est honnête : « mesure d'abord (T17, 5 min), fix seulement si confirmé ». P2-à-vérifier,
  pas P2-affirmé.

### A7. « C-J1 : /v1/ready est-il vraiment rate-limité dans la config de référence ? »
- Vérification : `nginx.conf` n'a de `location =` que pour `/v1/health` et `/v1/healthz`
  (l.73-79) ; `/v1/ready` tombe dans `location /` avec `limit_req`. Confirmé par lecture.
  La sonde de bascule sous flood reçoit 503 nginx SANS Retry-After — exactement le signal que la
  doctrine réserve au rate-limiter, pas au serveur. P2 confirmé.

### A8. « C-E1 : "refus de démarrer pour toujours" est-il exact ? »
- Vérification : fichier présent → pas de re-téléchargement (l.163) → SHA faux → exception
  (l.166-173) ; au démarrage suivant, même chemin. Seule issue : purge manuelle, non documentée.
  Confirmé. Le pire cas réaliste (Chine, lien flaky, EOF propre sans erreur) rend la panne
  plausible. P2 confirmé.

### A9. Les P3 ont-ils tous un test ou une mesure ? 
- Vérifiés un par un : C-C1/C-C6/C-C4/C-A5/C-A6/C-A4/C-I3/C-J2/C-J3 ont des tests unit ou des
  validations explicites ; C-D2/C-D3/C-H3 des tests légers ; C-D4 = 98/98 + smoke ; C-B3/C-F2/
  C-H2/C-I4/C-J4/C-J5/C-J6/C-J7 = doc/décision, pas de code — énoncés comme tels.

## 2. Attaques sur le plan

### A10. « T13 peut-il créer un interblocage à l'arrêt ? »
- Réponse : non — l'ouvrier termine son lot courant (borné par les entrées : ≤ 64 × 512 tokens
  ≈ 60 s mesuré) puis sort de la boucle (`running=false` contrôlé partout). Le seul coût est la
  LATENCE d'arrêt, documentée (Q5). Si le run natif pendait, le processus serait mort de toute
  façon. Accepté.

### A11. « T14 risque-t-il un double décompte des caractères ? »
- Réponse : protocole à deux mains disjointes — le client décompte sur le chemin SUCCÈS et sur
  les rejets précoces (item jamais en file) ; l'ouvrier décompte quand il écarte un item
  annulé ; le chemin timeout client ne décompte plus. Invariant écrit dans le plan
  (« file vide ⇒ compteur 0 ») + test 2 de T14 le vérifie. Accepté.

### A12. « T15 : le MCP acceptera-t-il des tools/call sans initialize ? »
- Réponse : le mode stateless de quarkus-mcp-server 2.1.x traite chaque requête
  indépendamment (c'est la doctrine STRATEGIE §6, déjà vérifiée au bytecode le 2026-12-07) ; le
  smoke 14/14 du 13/12 en est la preuve empirique et sert de référence de protocole au plan
  (sans nouvelle dépendance). Risque résiduel : détails d'en-têtes — le plan ordonne de copier
  le client du smoke existant. Accepté.

### A13. « Le plan respecte-t-il les do-not-touch ? »
- Vérification fichier par fichier : T16 touche `docs/deploy/nginx.conf` (committé, périmètre
  de la revue, PAS dans la liste d'exclusion — seul `nginx-expose.conf` l'est) ; T11 touche
  `release.yml` (committé) ; T12 `jing-embed.service` (committé). Aucun des fichiers
  `README_ZH.md` / `STRATEGIE.md` / `LANCEMENT-CHINE.md` / `passe-lancement/` / `cursus/` /
  `formation-maths/` / `nginx-expose.conf` / `.docx` n'est modifié par le plan. Accepté.

### A14. « T10 (MCP 2.1.1) viole-t-il "aucune nouvelle dépendance" ? »
- Réponse : non — c'est un bump de patch du MÊME artefact, dans la même série stable,
  pré-recommandé par la passe sécurité du 13/12 (CVE-2026-149279). Aucun artefact ajouté.
  Accepté.

### A15. « Le plan tient-il dans une session Flash ? »
- Réponse : oui PAR CONSTRUCTION — 5 points de repli (fin de chaque phase), chaque phase est
  verte et committable ; la phase 1 seule (12 tâches S, zéro serveur) est déjà une livraison
  complète des P1/P2 unitaires hors mesures. **[CORRIGÉ]** : ajout du point 5 « Points de
  repli » dans 02-plan-execution.

### A16. « Ai-je raté quelque chose de gros ? » — Contrôles de complétude faits en contre-revue :
- Re-vérifié : sémaphore `inferenceSlots` (couvre tokenize+run quand batching off) ; DJL
  tokenizer non thread-safe en encode concurrent → risque SEULEMENT si `inference-slots > 1` avec
  batching off (config non défaut, non documentée) → noté P3 implicite : à documenter
  (« tokenisation sérialisée par le sémaphore »), pas de code.
- Re-vérifié : `HashMap` sparse, tris, bornes `SparseVector` — rien d'exploitable.
- Re-vérifié : les courses `running`/offer (T7), les 4 sites d'écart des items annulés (T14),
  le drain final (l.333-342) — tous couverts.
- Re-vérifié : aucun appel réseau hors téléchargement ; aucun log de texte utilisateur (les
  `LOG.debugf` de troncature ne loggent pas le contenu) ; secrets 0 hit.
- Pas trouvé de P0 manquant ; la hiérarchie P1/P2/P3 tient après attaque.

## 3. Verdict de la contre-revue

- **2 P1 maintenus** (C-A2 renforcé d'un 2e défaut E6, C-B1 reformulé honnêtement).
- **8 P2 maintenus**, dont 2 reformulés (C-A1 borné, C-C2 contradiction README).
- **Aucun constat rétrogradé pour complaisance, aucun promu pour effet de liste.**
- Le plan est exécutable, chaque tâche a un test/mesure, et les variantes expérimentales
  (warmup, sémaphore) ne peuvent pas fuiter dans un commit sans décision.

*Prochaine étape : ETAT.md → REVUE-TERMINEE.*
