# Pack VPS Chine (option A) — guide Alibaba Cloud + script de test unique

> **Préparé par le lead (session Pro) le 2026-12-13. Exécution prévue dimanche 13/12 avec
> Thomas si accord, sinon documenté comme « à faire ».**
> **But précis :** rejouer le chemin Chine (ModelScope fp32 + épingles SHA-256 + smoke +
> une embedding) **depuis un réseau de Chine continentale** — la seule inconnue restante du
> chemin Chine (le test local du 2026-12-12 couvre le code, pas le réseau). Coût visé :
> quelques euros, instance détruite à la fin.

## 1. Ce que ce test prouvera (et ne prouvera pas — honnêteté)

- **Prouve** : téléchargement ModelScope depuis la Chine continentale (débit réel),
  démarrage fail-closed avec les 4 SHA-256 épinglés, chargement fp32, `/v1/embeddings`
  1024 dims, latence d'une embedding sur un CPU cloud standard.
- **Ne prouve pas** : la performance (pas de campagne bench — machine cloud ≠ machine de
  référence ; on publie juste « ça marche, à cette vitesse, sur cette instance »), ni le
  comportement des 3 têtes (fp32 = dense seulement — attendu), ni l'expérience utilisateur
  complète (pas d'ICP, pas de domaine, pas d'exposition publique).
- **Usage du résultat** : il remplace la réserve « 尚未在境内网络实测 » par « 实测于
  Alibaba Cloud cn-… le 2026-12-13 : <résultats> » dans les textes du jour J (pitch v2,
  soumission HelloGitHub, article OSChina). S'il échoue : la réserve reste telle quelle et
  le constat est publié tel quel (jamais d'optimisme).

## 2. Guide Alibaba Cloud (pas-à-pas, ~30 min avec Thomas)

1. **Compte** : https://www.aliyun.com — compte existant Thomas (ou création avec e-mail
   dédié `thomas.jingembed@proton.me` ; identité publique « Thomas Jing »). Moyen de
   paiement requis même pour l'essai (débit à l'usage). ⚠ Mots de passe : Proton Pass +
   papier, jamais dans un chat.
2. **Créer l'instance ECS** (console → ECS → 创建实例) :
   - Mode : **按量付费** (pay-as-you-go), durée de vie = quelques heures.
   - Région : **cn-shanghai** ou **cn-hangzhou** (Chine continentale — c'est le but).
   - Image : **Ubuntu 22.04 ou 24.04 LTS** (pas de Windows : le script est bash).
   - Instance type : **2 vCPU / 8 GB** minimum recommandé (ecs.c6.large 或 ecs.u1-c1m4)
     — le fp32 pèse 2,3 Go + JVM + buffers directs ; 4 GB risquent l'OOM. **Ne pas prendre
     de GPU** (hors sujet du test).
   - Disque : 40 GB SSD (le modèle fait 2,3 Go + zip ~160 Mo ; 40 GB confortables).
   - Réseau : **IP publique** (弹性公网IP, facturée à l'usage) + **groupe de sécurité
     verrouillé** : entrant = SSH 22 UNIQUEMENT depuis l'IP de la maison de Thomas
     (`A-REMPLACER-IP-PUBLIQUE` — source CIDR), sortant = tout. AUCUN port 8848 ouvert :
     le serveur écoute 127.0.0.1, on teste en loopback.
   - Connexion : paire de clés SSH (recommandé, .pem dans Proton Pass → fichier local) ou
     mot de passe fort.
3. **Se connecter** : `ssh -i <clé>.pem root@<IP-publique>` (Ubuntu : user `root`).
4. **Transférer le binaire** : `scp -i <clé>.pem jing-embed-jar-linux-x64.zip
   root@<IP>:/root/` — **préférer le scp au téléchargement depuis GitHub** (GitHub peut être
   lent/dégradé depuis la Chine ; le zip local vient de la release v0.2.2 vérifiée).
5. **Transférer le script** : `scp -i <clé>.pem test-vps-chine.sh root@<IP>:/root/`
   puis `chmod +x test-vps-chine.sh`.
6. **Lancer** : `./test-vps-chine.sh ./jing-embed-jar-linux-x64.zip` → le script installe
   le JDK 21 si besoin, dézippe, démarre avec la config Chine exacte, attend le ready,
   mesure une embedding, et écrit le rapport daté. **Durée attendue : 15-30 min**
   (téléchargement 2,3 Go + warmup fp32 — le warmup local faisait 191 s, le cloud peut
   être plus lent ; le script attend jusqu'à 45 min sur le ready).
7. **Récupérer le rapport** : `scp -i <clé>.pem root@<IP>:/root/vps-chine-result-*.txt .`
   → le déposer dans `docs/passe-nuit-excellence-2026-12-13/pro/data/`.
8. **DÉTRUIRE l'instance** (console → 释放/释放实例 avec la 弹性公网IP) — vérifier que le
   paiement à l'usage s'arrête (le coût se compte en heures, pas en jours).

## 3. Points d'attention (sécurité + coût)

- **Aucun secret dans le script** : il ne contient que des empreintes SHA-256 PUBLIQUES
  (déjà dans le repo) ; pas de token (test en loopback, pas d'`allow-remote`).
- **Groupe de sécurité strict** : SSH limité à l'IP de Thomas ; le port 8848 n'est JAMAIS
  ouvert. Un VPS Chine mal verrouillé est scanné en permanence — ne pas laisser traîner.
- **ICP (备案) : PAS nécessaire pour ce test** — l'instance n'héberge aucun service public
  (pas de domaine, pas d'exposition). Ne rien « publier » depuis l'instance.
- **Coût estimé** : ~1-3 € pour 2-4 h d'une 2 vCPU/8 GB + trafic (à vérifier sur la console
  AVANT de créer — la facturation à l'usage s'affiche au devis).
- **Arrêt ≠ destruction** : un arrêt conserve le disque (facturé). Détruire (释放) pour
  arrêter la facturation.

## 4. Lecture du résultat (ce qu'on écrira dans les textes)

- Modèle de phrase si succès : « ModelScope path tested from mainland China (Alibaba Cloud
  cn-shanghai, 2026-12-13): download ~2.3 GB at X MB/s, startup Y s, one 1024-dim embedding
  in Z ms — fp32 dense only. »
- Si le débit ModelScope est bon (attendu : CDN chinois), le chiffre remplace le « 2,5-3
  Mo/s depuis la France » du test local dans la formulation Chine.
- La latence d'une embedding est publiée comme « ordre de grandeur cloud standard », PAS
  comme un benchmark (pas 3 répétitions, pas warmup 50 — règle d'or : ce n'est pas une
  mesure de performance, juste un smoke).

## 5. Fichiers du pack

| Fichier | Rôle |
|---|---|
| `pack-vps-chine.md` | ce guide |
| `test-vps-chine.sh` | script unique : JDK → dézip → config Chine (ModelScope fp32 + révision + 4 SHA-256) → attente ready → embedding chronométrée → rapport daté |

*Lead (session Pro), 2026-12-13. Le script est fourni tel quel — toute exécution est faite
par Thomas/le lead sur le VPS, jamais sur la machine locale (aucune mesure locale cette
nuit, machine = session Flash).*
