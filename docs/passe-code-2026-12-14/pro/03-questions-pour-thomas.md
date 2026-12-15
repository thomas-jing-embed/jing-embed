# 03 — Questions pour Thomas (décisions humaines, 2026-12-14)

**Auteur :** lead (session Pro). **Règle :** chaque question porte une recommandation, le coût
de la décision, et un **comportement par défaut** si Thomas n'est pas disponible au moment où la
session Flash en a besoin (la passe ne doit pas bloquer sur une approbation).

---

## Q1 — Rejeter les scalaires dans `input` (C-C2, P2)

**Fait :** aujourd'hui `{"input":[42,true]}` renvoie 200 avec les embeddings de « 42 », « true » ;
`{"input":[1,2,3]}` (un token array OpenAI légitime) produit 3 vecteurs de « 1 », « 2 », « 3 » —
résultat faux silencieux. Le test `embeddingsAcceptScalarEntries` codifie ce comportement.

**Proposition :** rejeter toute entrée non-chaîne avec un 400 explicite (comme les tableaux de
tokens imbriqués le sont déjà). Alignement OpenAI, coût : un test à remplacer.

**Décision :** (a) rejeter (recommandé) ; (b) conserver la stringification et la documenter.

**Par défaut (si pas de réponse) :** la session Flash PRÉPARE le correctif sur une branche de
travail mais ne le committe pas ; le reste avance.

---

## Q2 — Réduire le warmup pour la mémoire au repos (C-B1, P1)

**Fait :** le warmup exécute un lot de 64 textes dont 32 × ~512 tokens avant la première
requête ; hypothèse n°1 (à mesurer) : c'est lui qui force l'arène ONNX au pire cas dès le
démarrage (≈ 8,7-9,1 Go de commit privé au repos, dont ~7,3 Go natifs — la JVM est bornée à
~1,8 Go par les flags). Conséquence : **chaque déploiement paie ce commit même s'il ne servira
que des textes courts.**

**Proposition :** mesurer (protocole T18), puis si l'hypothèse se confirme : warmup minimal
(1 texte court) → commit AU REPOS réduit tant que le pire cas n'a pas été exercé (le pic après
un vrai lot long reste inchangé — dit honnêtement) + cold start plus court, au prix d'une
première requête dense longue plus lente (à mesurer ; les requêtes suivantes ne changent pas).

**Décision :** (a) committer le warmup réduit si les mesures le justifient (recommandé, après
chiffres) ; (b) garder le warmup plein (latence de la 1re requête prévisible, mémoire élevée).

**Par défaut :** sans réponse, la session Flash mesure et PUBLIE les chiffres mais ne committe
rien.

---

## Q3 — Purge automatique d'un modèle corrompu en cache (C-E1, P2)

**Fait :** si un fichier de modèle en cache échoue au SHA-256 (lien flaky, fichier tronqué), le
serveur refuse de démarrer pour toujours : pas de re-téléchargement, pas d'instruction de purge.

**Proposition :** au refus d'intégrité d'un fichier DÉJÀ en cache : supprimer le fichier fautif +
re-télécharger + re-vérifier le SHA avant chargement (fail-closed conservé, une seule boucle) ;
a minima, un message d'erreur nommant le fichier et la commande de purge exacte.

**Décision :** (a) purge + re-téléchargement automatiques (recommandé — le SHA épinglé reste la
garantie) ; (b) message seul, purge manuelle par l'utilisateur.

**Par défaut :** message d'erreur enrichi seul (option b), sans re-téléchargement automatique.

---

## Q4 — Autoriser `hf-mirror.com` comme hôte de téléchargement (C-H2, P3)

**Fait :** l'int8 (modèle par défaut) n'existe que sur HuggingFace ; la Chine sans VPN ne peut
pas l'atteindre. `hf-mirror.com` est le miroir communautaire usuel, mais c'est un TIERS non
officiel — la chaîne de confiance passe de HuggingFace à un inconnu (atténué : SHA-256 épinglés,
un fichier altéré ne charge pas).

**Décision :** (a) autoriser `hf-mirror.com` dans l'allowlist (l'int8 devient accessible en
Chine) ; (b) refuser et documenter « int8 = HuggingFace + VPN ; sans VPN, fp32 via ModelScope ».

**Par défaut :** (b) — aucun nouveau tiers dans la chaîne de confiance sans décision explicite.

---

## Q5 — Borne d'arrêt pendant un lot long (C-A2, P1)

**Fait :** le correctif C-A2 fait attendre l'arrêt jusqu'à la fin du lot courant (jusqu'à
~60-90 s pire cas mesuré) pour garantir un arrêt propre (pas de session ONNX fermée sous le
worker). C'est le prix du contrat E6 « 0×5xx à la bascule ».

**Décision :** (a) attente illimitée du lot courant (recommandé — arrêt propre garanti, la
bascule douce attend de toute façon) ; (b) plafonner (ex. 30 s puis fermeture forcée — retombe
dans le risque de crash natif que C-A2 supprime).

**Par défaut :** (a).

---

## Q6 — Sémaphore du rerank MCP (C-D1, P2 — après mesure)

**Fait :** 20 reranks concurrents (512 tokens × 20 docs) peuvent saturer les 20 threads worker
Vert.x et le CPU ; la mesure T20 donnera la dégradation réelle du témoin `embed`.

**Décision attendue APRÈS les chiffres :** valeur du sémaphore dédié (proposition : 2-4
exécutions MaxSim concurrentes) — ou rien si la dégradation mesurée est acceptable.

**Par défaut :** sans réponse, rien n'est committé ; la valeur proposée est consignée.

---

## Q7 — Traduire les logs console en anglais (C-I4, P3)

**Fait :** ~65 messages LOG sont en français (ex. « Aucune empreinte SHA-256 épinglée pour… ») ;
pour un produit China-first, des logs FR sont un frein au diagnostic des utilisateurs.

**Décision :** (a) traduire en EN avant le 22/12 (½ journée) ; (b) après le lancement (v0.2.3).

**Par défaut :** (b).

---

## Q8 — Sort du script périmé `scripts/push-public.ps1` (C-J5, P3)

**Fait :** le script date d'avant la publication (il re-pousserait origin et le tag v0.2.0) ;
son commentaire parle de « master » alors que la branche est `main`. Il est trompeur s'il reste.

**Décision :** (a) supprimer ; (b) archiver sous `docs/` avec une note ; (c) garder tel quel.

**Par défaut :** (b) — archivage avec note, jamais de suppression sans accord.

---

## Notes annexes (pas des blocages)

- **C-C4** (`/v1/models.created` fixe au lieu de « maintenant ») : changement observable
  d'alignement OpenAI, inclus dans le plan ; à signaler, pas à décider (si objection, revert en
  une ligne).
- **C-J6** (signature cosign/minisign) : à décider APRÈS le lancement — non prioritaire.
- **C-C2/C-C4** sont les seuls changements de comportement observable du plan ; tous les autres
  sont internes ou strictement correctifs.
- Rappel hors code (checklist existante) : mot de passe Gitee à changer (affiché en captures),
  HelloGitHub à envoyer, About/topics déjà faits.

---

*Prochaine étape : passe adversariale (05-contre-revue.md) puis REVUE-TERMINEE.*
