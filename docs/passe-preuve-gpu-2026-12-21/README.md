# passe-preuve-gpu-2026-12-21 — chantier « preuve élargie »

**Dossier daté 2026-12-21 (Europe/Paris).** **Statut : aucun résultat GPU à ce jour — campagne
préparée, exécution en attente de l'accord de dépense de Thomas.** Ce dossier prépare une
campagne de mesure GPU ; il ne contient **aucun résultat**, **aucune promesse de performance
GPU**, et rien n'en sort sans GO explicite de Thomas (porte de communication fermée).

Budget de principe accordé : **10-40 €** — la campagne complète (RunPod A5000) coûte ≈ 1-2 $
pour 4 h (calcul re-fait le 2026-12-21 avec les prix du jour). Les comptes RunPod/Vast.ai et le
paiement de Thomas sont hors périmètre : le livrable fait qu'il n'a qu'à louer et coller.

## Contenu

- **`01-protocole-gpu-revalide-2026-12-21.md`** — le protocole GPU revalidé le 2026-12-21 :
  remplace le 09 du 13/12 (référencé, non modifié), tableau de revalidation point par point
  (fait du 13/12 → constat du 21/12 → source datée), prix datés du jour, image pod confirmée
  (`nvidia/cuda:13.0.0-cudnn-runtime-ubuntu24.04`), séquence d'exécution complète coller-coller,
  égalité CPU↔GPU (cos 1,000000, écart > 1e-5 invalidant), précautions re-datées, inconnues
  résiduelles, et ce que la campagne ne prouvera pas (« plus rapide du monde » interdit).
- **`02-checklist-thomas-2026-12-21.md`** — la checklist pas à pas pour Thomas : louer → coller
  (blocs exacts) → collecter → **DÉTRUIRE LE POD** (la facturation continue à l'arrêt du
  script), avec cases à cocher et rappels (ses comptes, son paiement).
- **`03-invitation-reproduction-2026-12-21.md`** — textes **PRÊTS À PUBLIER** mais en brouillon :
  (a) issue GitHub EN invitant un tiers à re-mesurer avec `scripts/bench.js`, (b) traduction ZH
  complète (y compris l'invitation ModelScope depuis un réseau chinois, honnêtement jamais
  testé), (c) section README EN « Independent reproduction — you are invited », (d) version ZH.
  Publication uniquement sur GO explicite de Thomas.
- **`scripts/`** — l'outillage de la campagne :
  - `gpu-bench.sh` — adaptation datée du script du 13/12 (checkout v0.2.3, double build
    CPU/GPU avec `clean`, nvidia-smi réellement échantillonné, égalité cosinus intégrée…) ;
  - `collect-corpus.mjs` — collecte des 60 vecteurs du corpus (textes embarqués car le corpus
    JSON est ignoré par git) pour la comparaison CPU↔GPU ;
  - `CHANGES.md` — chaque différence vs l'original du 13/12 et pourquoi.
- **`data/`** (créé à l'exécution) — recevra les JSON bruts, logs, CSV GPU et `SHA256SUMS` de la
  campagne ; vide tant que la campagne n'a pas eu lieu.

## Règles du dossier

1. **Zéro promesse de performance GPU** : le GPU n'a jamais été mesuré ; ce dossier prépare,
   il ne prétend pas.
2. **Chaque fait porte date + source datée** ; jamais de chiffre sans date + machine + protocole.
3. **La Chine n'a jamais été testée depuis un réseau chinois** — toute phrase sur le sujet le
   dit explicitement.
4. **Aucun commit, aucun push** dans le cadre de ce chantier ; le dossier est créé en working
   tree uniquement. Sa publication sur GitHub (si décidée) est un GO Thomas séparé.
5. Le document historique `docs/passe-nuit-excellence-2026-12-13/flash/09-protocole-gpu-runpod-vast.md`
   reste **intact** : ce dossier le remplace en le référençant.
