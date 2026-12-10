# Comprendre Jing-Embed (鲸维) — le produit en 10 leçons courtes

*Écrit pendant la séance « licence » du 2026-12-09/10 (le « cours de minuit »), pour Thomas
et pour tout débutant qui découvre le projet. C'est la porte d'entrée pédagogique : elle
complète Le Grand Guide (docs/guide/), elle ne le remplace pas. Tous les chiffres sont datés
et reproduits du README — rien n'est affirmé sans mesure.*

---

## 0. Le produit en une phrase

**Jing-Embed transforme un texte en une flèche de 1024 nombres (un « vecteur »), vite, sur
ta machine, sans rien envoyer dehors. C'est tout.** Tout le reste — le binaire unique, le
MCP, les miroirs chinois — sert cette phrase.

## 1. Qui s'en sert, et comment (les deux publics)

**L'utilisateur lambda ne voit jamais le code ni IntelliJ.** C'est le cœur du produit :

1. GitHub → onglet **Releases** → télécharger `jing-embed-windows-x64.zip` (ou linux/mac)
2. Dézipper → double-cliquer sur `jing-embed.exe`
3. **Aucune installation** : pas de Java, pas de Python, pas de Docker (tout est embarqué
   dans le zip — c'est le travail de packaging `jpackage`)

**Le développeur (toi, les contributeurs)** passe par le code : IntelliJ → ouvrir `pom.xml`
comme projet Maven → `mvn quarkus:dev` (mode dev) ou `mvn package` puis le fat-jar.

## 2. « Serveur » : l'application EST le serveur

Un serveur, ce n'est pas une machine spéciale à installer : **c'est un programme qui ouvre
une porte et attend qu'on frappe.** Quand on lance `jing-embed.exe`, c'est lui le serveur :
il écoute sur l'adresse `127.0.0.1` (= « cette machine-ci, chez moi »), porte n° **8848**.
Rien d'autre à installer. Le `nginx` du README ne sert que si l'on veut exposer le serveur
sur internet (authentification + limite de débit) — optionnel, jamais pour un usage local.

## 3. Le voyage d'une requête, étape par étape

Commande : `curl -s http://127.0.0.1:8848/v1/embeddings -H "Content-Type: application/json" -d '{"input":"DeepSeek 鲸"}'`

| # | Étape | Ce qui se passe |
|---|---|---|
| 1 | Réception HTTP | Le serveur reçoit le JSON et valide l'entrée (limites : 16 384 caractères, 64 textes max par requête) |
| 2 | **Tokenisation** | Le texte est découpé en **tokens** (mots ou bouts de mots ; « DeepSeek 鲸 » ≈ 3 tokens) |
| 3 | Table de correspondance | Chaque token devient un **numéro d'identité** dans le vocabulaire du modèle |
| 4 | Inférence ONNX | Ces numéros traversent le « cerveau » **bge-m3 int8** (~570 Mo, téléchargé une seule fois au premier démarrage) via ONNX Runtime |
| 5 | **Pooling** | Les vecteurs internes de chaque token sont fusionnés en UNE flèche résumé (pooling CLS + normalisation L2) |
| 6 | Réponse JSON | Le serveur renvoie le **vecteur de 1024 nombres** + le vrai nombre de tokens (`usage`) |

## 4. Pourquoi UN vecteur pour TOUT le texte (question piège déjouée)

L'intuition « chaque token devient un vecteur » est **juste à l'intérieur** du modèle : chaque
token reçoit d'abord son petit vecteur. Ensuite le modèle **condense** toutes ces flèches de
mots en UNE seule flèche qui représente le texte entier — comme on résume une phrase en une
idée. Cette étape de fusion s'appelle le **pooling** (au programme de maths N1 : moyenne/pooling).

## 5. Comparer deux textes : le cosinus, pas un « % » automatique

L'API renvoie des **flèches**, pas des pourcentages. Pour comparer A et B, on mesure
l'**angle** entre les deux flèches : c'est le **cosinus**, un nombre entre −1 et 1.

- cos ≈ **1** → flèches dans la même direction → même sens (« DeepSeek 鲸 » et « la baleine de DeepSeek »)
- cos ≈ **0** → sans rapport
- Exemples réels du projet (smoke de référence) : cos(fr ≈ en) = **0,81** vs cos(fr ≈ pain) = **0,41**
- Lecture en « % » : cos 0,95 ≈ 95 % de proximité de **sens** — pas un taux de copie mot à mot.
  Deux phrases reformulées donnent un cos élevé : c'est la force de l'embedding (et la limite :
  pour la copie exacte, une comparaison de texte simple suffit).

Le serveur propose aussi l'outil MCP **`similarity`** qui fait ce calcul pour toi.

## 6. Les cas d'usage (texte uniquement pour l'instant, FR/EN/ZH)

- **Recherche sémantique** : trouver les documents qui répondent à une question sans contenir les mots exacts
- **RAG** : nourrir un LLM (DeepSeek) avec les bons extraits de sa base documentaire — le cas n°1 du positionnement
- **Dédoublonnage / regroupement** : regrouper 10 000 avis ou tickets en thèmes
- **Recommandation** : « articles similaires à celui-ci »
- **Classification** : plainte ? question ? spam ?
- **Plagiat / paraphrase** : détecter le même sens reformulé (le point fort de l'embedding)

Pas d'images ni d'audio en v0.2 — c'est un choix assumé (bge-m3 est un modèle de texte).

## 7. Les chiffres à connaître par cœur (tous datés)

| Chiffre | Valeur | Source |
|---|---|---|
| Dimension du vecteur | **1024** | bge-m3 |
| Port par défaut | **8848** | README |
| Taille du modèle int8 | **~570 Mo** (une fois) | README |
| Longueur max par texte | **512 tokens** (troncature, configurable) | README |
| Batch max par requête | **64 textes** | README |
| p50 solo (1 texte court) | **~134 ms** | mesuré 2026-11-30 |
| p50 comparatif (S1, 3 scénarios) | **174-179 ms** — n°1 des serveurs mesurés | mesuré 2026-12-09 |
| Rejets en boucle fermée (64 concurrents) | **0** | mesuré 2026-12-06 |
| Machine de référence | Ryzen 5 7520U, 16 Go, CPU only | README |

## 8. Mini-lexique (une phrase par terme)

- **Vecteur** : une liste ordonnée de nombres = une flèche (direction + longueur). Ici : 1024 nombres.
- **Embedding** : le mot anglais pour « texte transformé en vecteur ».
- **Token** : mot ou bout de mot, l'unité de découpage du modèle (~1,3 token par mot en moyenne).
- **Tokenisation** : l'opération de découpage texte → tokens.
- **Pooling** : la fusion des vecteurs de tokens en une seule flèche pour tout le texte.
- **Normalisation L2** : ramener la flèche à une longueur standard (=1) pour que la comparaison par angle ait un sens.
- **Cosinus** : la mesure de l'angle entre deux flèches (−1 à 1) ; 1 = même direction.
- **API** : la « porte » HTTP du serveur (ici : `/v1/embeddings`, compatible OpenAI).
- **MCP** : un protocole qui permet à un assistant IA d'appeler des outils (ici : `embed`, `similarity`).
- **Binaire / fat-jar / jpackage** : les trois façons de distribuer le programme (exe autonome, jar Java, packaging).

## 9. Exercices (à faire à voix haute, règle non négociable)

1. Qu'est-ce qu'un vecteur ? (avec tes mots, sans « liste de nombres » copiée-collée)
2. Que fait Jing-Embed, en UNE phrase ?
3. Pourquoi deux textes synonymes donnent-ils des flèches proches ?
4. Quelle différence entre « copie exacte » et « même sens » — et que détecte l'embedding ?
5. Refais à voix haute le voyage d'une requête (les 6 étapes du tableau §3).

*Règle de la charte : on ne passe au suivant que quand la reformulation est faite avec TES mots.*

## 10. La suite du programme

Visite guidée du code (nouvelle discussion, lecture seule, puis IntelliJ) → maths N1
(vecteurs → produit scalaire → norme → cosinus) → Le Grand Guide (docs/guide/) en manuel de
référence. Le tout à raison de 30-60 min par séance, en régularité — jamais en intensité.

---

*Fichier créé le 2026-12-10 (00h30) pendant la séance licence. À committer avec la prochaine
fournée de docs, et à lier depuis le README si on le publie.*
