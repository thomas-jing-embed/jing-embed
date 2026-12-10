# Stratégie Jing-Embed (鲸维) — révisée le 2026-12-06

> Ce fichier est lu systématiquement à chaque discussion produit/stratégie (référencé par la
> mémoire durable du projet). Les faits y sont datés et vérifiés ; tout le reste est « à vérifier ».

## 1. Le constat vérifié (recherche web multi-sources, 2026-11-30)

- **TEI** sert bge-m3 en **dense seulement** : le sparse/ColBERT passent par vLLM ou
  FlagEmbedding (donc Python) ; certaines adaptations de TEI ne peuvent même pas servir deux
  types de vecteurs à la fois (issue huggingface/text-embeddings-inference n°141 ; issue
  AtomGit/Ascend n°88). → Trou STRUCTUREL chez le concurrent « qualité ».
- **Ollama** expose bge-m3 en **dense seulement** (demande sparse ouverte depuis août 2024,
  ~46 votes, sans mouvement) ; un GGUF communautaire à 3 sorties existe (Uncino) hors
  distribution par défaut. → La douve est fine et déjà attaquée par l'écosystème.
- **Xinference** : pas de serveur MCP natif officiel constaté — l'accès MCP passe par des
  tiers (UBOS, wrappers CLI).
- **SiliconFlow** sert bge-m3 avec **rate limits fixes + 实名认证**, **Gitee AI** = gratuit en
  petits lots, **¥0,07/M tokens** en gros lots (re-vérifié 2026-12-07) ; ModelScope est limité
  en débit (écho forum chinois, juin 2026). → « gratuit sans limite » (constat 2026-11-30) est
  PÉRIMÉ : le signal de pivot n°3 (les API gratuites changent de conditions) est ALLUMÉ.
- Veille datée 2026-12-07 (corrigée par la campagne de nuit) : **TEI v1.10.0 = 2026-11-25**
  (v1.10.1 = 2026-12-02), bge-m3 hors liste officielle, issue sparse #141 ouverte depuis
  2024-01-30 — delta dense-only intact ; le **fork Ascend NE sert PAS 2 têtes simultanément**
  (issue #88, pooling exclusifs) ; **Xinference 3.0.0 = 2026-07-19** (dernier 5.0.0 2026-12-05),
  MCP refusé not_planned ; **Ollama** dense-only sans MCP natif (issues ouvertes 2024) ;
  **CrispEmbed** (cstr/bge-m3-GGUF, C++/ggml, binaire unique Windows, 3 têtes, MIT, SHA-256
  épinglés) **copie déjà le delta « 3 sorties un binaire » depuis ~2026-04** — mais 0 MCP,
  0 authentification : il nous reste MCP natif + REST authentifié + preuve mesurée + Chine ;
  **mcpproxy-go** : le hybrid n'est PAS livré (demande #31 fermée Not planned le 2026-11-24),
  porte d'entrée = upstream MCP (zéro code chez eux) + backend jingembed optionnel.
- **Vespa** (plateforme de recherche ex-Yahoo, ajoutée à la veille 2026-12-10) : stocke et
  classe les trois sorties de bge-m3 — notebook officiel « Mother of all embedding models »,
  fusion `0,4·dense + 0,2·lexicale + 0,4·max_sim` + BM25 (somme pondérée, PAS du RRF) — mais
  encode en **Python** (FlagEmbedding) dans son exemple canonique ; Docker + cluster JVM,
  4-6 Go min ; en prod Perplexity/Spotify/Yahoo (100k QPS — revendiqués par vespa.ai) ;
  MCP = observabilité Cloud, pas embeddings ; aucune offre Chine.
- Conséquence : personne ne livre aujourd'hui « un seul exécutable sans Python qui sert les
  TROIS sorties de bge-m3 ET parle MCP nativement ». C'est notre delta vérifié — mais il est
  copiable en quelques semaines. Vespa livre l'hybride M3 en plateforme lourde : le delta
  tient à condition de rester sur « un seul binaire zéro Python + MCP », jamais « premier à
  auto-héberger l'hybride M3 ».

## 2. Ce qui change : vitesse et concentration (les 5 déplacements)

1. **Le pitch se recentre sur les deux deltas prouvés, pas sur « local ».**
   « Local/privé » est égalé par Ollama/TEI/Xinference et érodé par les API gratuites.
   Le pitch doit mener avec : « le SEUL serveur d'embeddings en un fichier qui sert
   dense + sparse + ColBERT (recherche hybride) ET parle MCP nativement — zéro Python,
   zéro Docker ». « Privé/sans quota » devient l'argument n°3, pas n°1. Depuis 2026-12-07
   (CrispEmbed copie les 3 sorties) : ne JAMAIS mener avec « 3 sorties » seul — mener avec
   « MCP natif + 3 sorties + REST authentifié + preuve mesurée + Chine ».
2. **Lancer maintenant, ne pas attendre D2.** La v0.2 (dynamic batching mesuré, flags JVM
   mesurés, rate limiting prouvé, sécurité auditée) est un état publiable. La fenêtre
   technique est limitée : le lancement Chine (repo GitHub + push + miroirs + HelloGitHub/
   OSCHINA/V2EX) passe AVANT la refonte flotte D2. Checklist prête :
   docs/LANCEMENT-CHINE.md — il ne manque que les comptes de l'utilisateur.
3. **Approfondir la douve : livrer la recherche hybride, pas seulement les 3 ingrédients.**
   Les 3 sorties sont des ingrédients ; le plat est la fusion RRF (dense + sparse) avec
   rerank ColBERT. Une brique de référence (recette documentée + petit utilitaire) est le
   prochain livrable stratégique : c'est ce que TEI/Ollama ne peuvent pas faire sans
   refonte, et c'est ce que mcpproxy-go (BM25 pur, vector en roadmap) cherche.
4. **mcpproxy-go devient le canal n°1, avant le marketing de masse.** Intégration one-click
   : mcpproxy-go apporte la distribution (430★, routage MCP), nous apportons le vector +
   hybride. Si le canal fonctionne, le pivot « brique embeddings de mcpproxy-go » est déjà
   le plan B consigné.
5. **La veille concurrentielle devient une discipline datée.** À chaque discussion
   stratégique : vérifier les release notes de TEI (sparse ?), Ollama (sparse ? MCP ?),
   Xinference (MCP ?), Vespa (embedder ONNX natif pour les 3 sorties, sans Python ?). Toute
   affirmation publique porte sa date de vérification, sinon
   « à vérifier ». Cadence : au minimum à chaque release candidate.

## 3. Les atouts non copiables (les douves lentes)

- **La crédibilité « mesuré, pas promis »** : README avec mesures datées, bench reproductible
  (scripts/bench.js), et le banc d'évaluation de similarité (paires jugées) — aucun
  concurrent ne publie sa preuve de qualité ainsi. Ce banc doit être cité au lancement.
- **La distribution Chine-first** : miroirs Gitee/GitCode, poids sur ModelScope, README_ZH,
  présence WeChat — du temps et des relations, pas du code.
- **Le focus** : un produit spécialisé embeddings+MCP, quand Ollama est une usine à gaz
  généraliste et Xinference une plateforme Python lourde.

## 4. L'ordre des priorités (révisé)

0. **Jour 0 technique (urgence, vérifié 2026-12-07)** : la passe production 2026-12-06 est
   committée localement (9677310) mais le repo n'a AUCUN remote — rien n'est poussé depuis
   7 jours de travail. Créer le repo GitHub, pousser, re-taguer. **Jour J CONFIRMÉ avec
   l'utilisateur le 2026-12-08 : lundi 2026-12-14.** Goulot réel = les comptes (GitHub en
   cours de création, accompagné pas à pas).
1. Lancement Chine v0.2 (comptes → repo GitHub → push + tag → miroirs → checklist).
2. Brique hybride : recette RRF + utilitaire de référence + démo (RAG sur documents chinois).
3. Intégration mcpproxy-go (canal n°1) — à verrouiller par issue/PR cette semaine.
4. D2 (flotte multi-instances, OpenAPI, métriques) — ne bloque plus le lancement.
5. Banc d'évaluation étendu : publier les paires jugées et la méthode (preuve qualité).

## 5. Les signaux de pivot (à surveiller, datés)

- Ollama livre le sparse de bge-m3 (ou un serveur MCP natif) → notre delta se réduit à
  « Chine + hybride clé en main » → accélérer le pivot brique mcpproxy-go.
- TEI annonce le sparse dans un service → pareil, mais notre avance « un fichier + MCP »
  tient encore.
- Vespa livre un embedder ONNX natif servant les 3 sorties M3 sans Python → il devient un
  rival direct de la brique hybride (veille à chaque release ; ajouté 2026-12-10).
- Les API gratuites changent de conditions (quota, prix) → l'argument local regagne du poids.
  **ALLUMÉ le 2026-12-07** : SiliconFlow = rate limits + 实名认证, Gitee AI = ¥0,07/M tokens
  en gros lots — corriger le pitch (« privé/sans quota » redevient central, daté).
- Le banc d'évaluation révèle une qualité inférieure au fp32 sur certaines langues →
  corriger ou documenter avant tout argument public.

## 6. Doctrine infrastructure (ajoutée le 2026-12-06)

**Le principe fondateur : la livraison de Jing-Embed est le binaire, pas un service hébergé.**
« Pas de cloud » est un argument produit (partie-13 §4.7) : aucun service managé de notre part,
l'utilisateur exécute le binaire chez lui. Louer un serveur pour une vitrine de démonstration ne
fait pas de Jing-Embed un service cloud. La chaîne de livraison est automatisée : chaque tag
`v*` déclenche la CI (release.yml) qui construit fat-jar et app-image jpackage (JRE embarqué,
Windows/macOS/Linux) et publie la release avec ses sommes SHA-256. La distribution Chine —
miroirs Gitee/GitCode, poids sur ModelScope (vérifié 2026-11-23) — complète le canal.
Nous hébergeons la distribution, pas le service.

**Les 4 paliers, dans l'ordre, chacun déclenché par un signal mesuré :**

- **Palier 0 — zéro service hébergé.** La distribution suffit. Vitrine optionnelle : un VPS
  Hong Kong ou Singapour (ordre de grandeur 8-20 €/mois à revérifier à la commande — chaque
  instance exige ≥ 8 Go de RAM : le pire cas mesuré le 2026-12-07 est 4,43 Go de commit privé
  pour 64 requêtes × 16 k caractères, et la file du batching est désormais bornée en
  caractères par défaut). Règle de sécurité : le serveur
  reste en écoute loopback 127.0.0.1 (garde-fou de démarrage) ; un proxy installé SUR la même
  machine s'y connecte tel quel ; `jingembed.allow-remote=true` ne sert QUE si le proxy vit sur
  une AUTRE machine, et uniquement derrière un proxy authentifié. La config de référence
  nginx.conf (10 r/s + burst 30, timeouts alignés) est une config de PROXIMITÉ/intranet : toute
  vitrine publique exige d'abord la variante exposition (TLS + auth_basic + real_ip), livrée et
  testée en CI — jamais de textes d'embeddings en clair sur Internet.
- **Palier 1 — premières instances CPU.** Réplication horizontale du goulot mesuré : ~9,3-9,4
  textes/s par instance en BOUCLE FERMÉE (bge-m3 int8, mesuré 2026-11-30 ; p99 2026-12-06 ;
  en open-loop la capacité mono-flux est ~5,3 textes/s, genou à 9,5-10 req/s — mesuré
  2026-12-07). Linéarité MÊME MACHINE RÉFUTÉE (2026-12-07 : 2 instances ≈ 1,0× — le CPU
  8 cœurs sature dès 1 instance ; le duo vaut pour isolation/HA, pas pour le débit).
  « N instances = N × 9,3 textes/s » ne peut valoir que pour N MACHINES distinctes, à
  prouver (D2). On commence par 2 instances parce que le protocole de mesure démarre à 2.
  **SLO mesuré (2026-12-08)** : au SLO interactif (p99 ≤ 1 s), la capacité par instance
  est **C_SLO = 2 req/s** (machine consignée : Ryzen 5 7520U, 4 cœurs physiques, 16 Go ;
  courbe open-loop 1-6 req/s, 3 passes, pire passe — pire p99 à 2 req/s = 656 ms, à
  3 req/s = 1389 ms → refus) ; le chiffre portable est ~0,33-0,38 req/s par cœur utilisé,
  jamais « 2 req/s » dans l'absolu. Conséquence : le dimensionnement « 30 instances pour
  1 M » (au plafond, p99 ~7-12 s) devient **~130 instances au SLO (×4,3)** ; tout chiffre
  de flotte devra préciser SLO ou plafond, et publier les deux côte à côte (plafond boucle
  fermée ET capacité au SLO).
  Déclencheur : saturation CPU + profondeur de file +
  503 « overloaded » du SERVEUR — jamais les 503 du rate limiting nginx (un client qui rafale
  derrière un NAT n'est pas une charge réelle).
- **Palier 2 — un GPU NVIDIA loué, sur chiffres mesurés, pas sur promesse.** Le poste de dev est
  AMD et DirectML est une impasse en binding Java ORT 1.32.0 (aucun artefact Maven — vérifié
  2026-12-06) : le poste reste CPU. Chemin de mesure CUDA EP : louer un GPU NVIDIA À L'HEURE
  (RunPod/Vast.ai, quelques euros) pour mesurer vitesse + qualité (banc d'évaluation, attention
  TF32) ; la location mensuelle ne se décide que sur ces chiffres. Référence datée : Hetzner
  GEX45 (RTX PRO 4000, 24 Go) = 214 € HT/mois + 209 € HT d'installation + TVA (prix relevés
  09/2026, ~2 500 € HT la première année).
- **Palier 3 — multi-région + k8s, seulement pour opérer une flotte.** k8s répond à « opérer la
  flotte », pas à « aller plus vite » (EXIGENCES-PERFORMANCE). « Zéro Docker » décrit
  l'expérience utilisateur (un binaire), pas l'orchestration interne de l'opérateur.
  PRÉREQUIS du palier 3 : construire et publier une image conteneur — artefact inexistant
  aujourd'hui.

**La contrainte Chine : ICP filing obligatoire en Chine continentale, donc HK/Singapour d'abord.**
Tout service hébergé en Chine continentale exige un ICP filing (doc Aliyun, vérifiée 2026-11-23) ;
Hong Kong et Singapour n'y sont pas soumis. Conséquence : la vitrine se pose à HK/Singapour ;
le poids Chine de la distribution repose sur ModelScope (vérifié 2026-11-23) et les miroirs.

**La cohérence MCP pour une flotte — deux voies.** Le mode stateless (révision de spec
2026-07-28) est DÉJÀ ACTIF par défaut dans quarkus-mcp-server-http 2.1.0 (vérifié 2026-12-07 :
activation transparente pilotée par le client) → `least_conn` partout pour les clients
récents. Ne JAMAIS utiliser `hash $http_mcp_session_id` (la clé est vide pour tout le REST
et l'initialize → une instance épinglée + (N−1)/N des sessions stateful mortes) ; les clients
stateful résiduels vont sur une instance dédiée. Le support client de bout en bout
(mcpproxy-go, SDK tiers) reste à valider par mesure. Nos deux outils (embed, similarity)
sont des fonctions pures : le métier n'a rien à changer.

## 7. Règles d'or

- Rien ne s'affirme sans mesure ni démonstration ; chaque fait concurrentiel porte sa date.
- Jamais de star-farming ; l'adoption se mesure en téléchargements, issues, WeChat.
- Monétisation (ajoutée 2026-12-07) : **zéro revenu prévu** — Jing-Embed est un actif de
  réputation ; « pas de facture » est une posture produit, pas une stratégie de pérennité ;
  options futures = support/entreprise, à re-décider uniquement sur signaux réels.
- « Fable 5.2 » VÉRIFIÉE (2026-12-07) : Claude Fable 5.2 (Anthropic, 2026-11-09), garde-fous
  bloquant exploitation/pentest — l'IA offensive accélère sans créer de classes d'attaques
  nouvelles ; la défense se dimensionne sur les failles classiques (P0 mesurés), pas sur un spectre.
- L'unicité est une combinaison, pas un monopole : on la défend par la vitesse, la preuve
  et la distribution, pas par le secret.
