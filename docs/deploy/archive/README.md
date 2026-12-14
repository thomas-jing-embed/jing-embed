# Archive — `push-public.ps1`

**Archivé le 2026-12-14** (passe code 2026-12-14, question Q8 — option (b) retenue par défaut :
archiver sous `docs/` avec une note, jamais supprimer sans accord).

## Pourquoi

`push-public.ps1` date d'avant la publication du repo. Il :

- attache `origin` vers `https://github.com/<pseudo>/jing-embed`,
- pousse la branche courante,
- pose et pousse un tag **`v0.2.0`**.

Or le dépôt public `https://github.com/thomas-jing-embed/jing-embed` existe déjà, `main` y est
poussée, et les releases `v0.2.1` et `v0.2.2` ont été publiées (dernière : `v0.2.2`, 2026-12-13).
Le script est donc **périmé** (son commentaire parle aussi de « master » alors que la branche
est `main`) ; l'exécuter re-pousserait `origin` et reposerait un tag `v0.2.0` obsolète.

## Usage

**Ne pas exécuter.** Ce fichier est conservé pour l'historique uniquement. Toute publication
future (tag, release, push) se fait avec l'accord explicite du mainteneur.

Référence périmée connue : `docs/lancement/MESSAGE-NOUVELLE-DISCUSSION.md` mentionne encore
`scripts/push-public.ps1` — c'est un message historique (non modifié par cette passe).
