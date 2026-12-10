# Banc ZH de retrieval — Jing-Embed (passe perfection 2026-12-08)

> **Agent :** banc-zh (vague 1, statique — aucune mesure, aucun serveur lancé, `.bench-lock` non touché).
> **Livrable pour Thomas :** 26 paires « requête → document pertinent + 2 distracteurs » en chinois
> mandarin courant, jugées à partir de la **liste numérotée bilingue §5** (aucune lecture du chinois requise).
> **Fichier de banc :** [`data/banc-zh.json`](data/banc-zh.json) — 78 lignes, format aligné sur
> `scripts/eval/benchmark-v9.json` (bloc RAG) et `benchmark-zh-v7.json`.

---

## 1. Synthèse

| Critère | Livré |
|---|---|
| Paires (groupes requête → 1 pertinent + 2 distracteurs) | **26** (≥ 24 demandées ; ≥ 20 du plan lead) |
| Lignes JSON (requête × document candidat) | **78** = 26 pertinents (label 1) + 52 distracteurs (label 0) |
| Registres | courant 6 · technique 6 · juridique-travail 5 · médical 5 · littéraire/idiomatique 4 |
| Difficulté supposée | facile 9 · moyenne 11 · difficile 6 |
| Champs par ligne | `id, groupe, registre, difficulte, label, a (doc ZH), b (requête ZH), note (FR), piege (FR, 1 ligne)` |
| Seuils de lecture (repris d'`eval.mjs`) | pertinent (label 1) attendu **≥ 0,60** · distracteur (label 0) attendu **≤ 0,85** |
| Jugement | **réservé à Thomas** — verdicts binaires attendus fournis, à confirmer/corriger (§6) |

Chaque paire contient un verdict attendu binaire (pertinent = 1, non pertinent = 0), fourni pour être
**confirmé ou corrigé par Thomas** — jamais jugé à sa place (décision D-D du plan de session). Tous les
textes sont fictifs, rédigés pour ce banc ; aucun texte personnel ni donnée utilisateur réelle.

## 2. État des lieux réutilisé (sources lues, rien de contredit)

- **`scripts/eval/benchmark-similarite-v1.json`** (15 paires jugées par l'utilisateur) : le modèle int8
  sépare mal les registres technique↔vulgaire — « sel/dissociation » 0,44, « O(n²) » 0,52 ; il est fort
  sur le langage courant (prêt/emprunt 0,90).
- **`scripts/eval/benchmark-similarite-v2.json`** (22 définitions formelles) : fort terme↔terme
  (isotopes 0,74), **piégé par un hard negative** (hexose 0,61 — jugement « 100 % garanti » de Gemini
  réfuté à l'audit).
- **`scripts/eval/benchmark-pieges-v6.json`** (24 paires « 0,5 ») : pièges de proximité (devant/derrière,
  XOR/XNOR, isotopes/isotones…) — la structure de distraction « même champ, un détail qui inverse tout ».
- **`scripts/eval/benchmark-zh-v7.json`** (50 paires ZH) : chengyu 31-35, droit du travail ZH 36-41,
  chinois quotidien/chiffres 1-3 — registre ZH déjà éprouvé, format `{id, label, note, a, b}`.
- **`scripts/eval/benchmark-v9.json`** (36 paires) : bloc RAG 19-28 = le **pattern exact** de ce banc
  (a = document, b = requête répétée, pertinent label 1 + distracteurs « même domaine, mauvais
  document ») ; droit du travail ZH 29-34.
- **`scripts/eval/eval.mjs`** : seuils d'affichage — label 1 « OK » si cos ≥ 0,60 ; non-1 « OK » si
  cos ≤ 0,85 (sinon « TROP PROCHE »).
- **`docs/passe-jour-2026-12-08/agent-24-comparatif.md` §6** : Jing int8 = export épinglé fidèle à
  1,000000 (FR/EN/ZH) — ce banc mesure donc le modèle sous-jacent, pas l'emballage serveur.
- **Mémoire projet** : v1 faiblesse mesurée registres technique↔vulgaire ; v2 piégé par hard negatives ;
  v9 registre juridique ZH éprouvé ; jamais d'entraînement maison (la valeur = l'architecture autour du
  modèle).

**Principe de construction (anti-biais)** : le banc ZH **ne reproduit pas** les paires ambiguës de v1/v2
(jugements d'équivalence contestables) — chaque verdict attendu est binaire et décidable **depuis la
traduction française seule**, sans expertise métier ; en revanche, les **registres faibles mesurés sont
ciblés** par des pièges propres et non ambigus (§7).

## 3. Format du banc (aligné sur v7/v9)

- Même schéma de champs que les bancs existants : `id`, `label`, `note`, `a`, `b` (a = document candidat
  ZH, b = requête ZH — ordre v9). Ajouts de métadonnées : `groupe` (n° de la paire, 1-26), `registre`,
  `difficulte`, `piege` (justification du piège en 1 ligne FR). `eval.mjs` ignore ces champs : le banc
  reste consommable tel quel.
- **Labels** : 1 = pertinent (répond exactement à la requête) ; 0 = non pertinent (même sujet, mauvaise
  réponse). Choix binaire conformément à la mission — v9 utilisait 0,5 pour ses distracteurs de paires
  de similarité ; ici le jugement de Thomas est explicitement binaire.
- **Compatibilité `eval.mjs`** : l'affichage par ligne fonctionne sans modification (label 0 = non-1 →
  seuil 0,85). Seule la moyenne de groupe n'est pas calculée pour le label 0 (le script connaît 1 et
  0,5) — adaptation d'une ligne pour la campagne de mesure : ligne 63, remplacer
  `r.label === 0.5` par `r.label === 0`. **Aucune modification faite ici** (hors périmètre agent
  statique) : à confirmer par l'agent de mesure de la vague 2.
- **Métrique de lecture recommandée** (par groupe) : le pertinent doit battre ses 2 distracteurs
  (recall@1) ET respecter les seuils 0,60/0,85.

## 4. Répartition registres × difficulté

| Registre | Groupes | Facile | Moyenne | Difficile | Lien avec les mesures existantes |
|---|---|---|---|---|---|
| Courant (vie quotidienne, e-commerce) | 1-6 | 5 | 1 | 0 | Force mesurée v1 (0,90) — référence haute attendue |
| Technique informatique | 7-12 | 0 | 3 | 3 | **Faiblesse mesurée v1** (technique↔vulgaire 0,44/0,52) |
| Juridique / travail | 13-17 | 2 | 2 | 1 | Registre éprouvé v9 (ZH 29-34) — consolidé, variantes plus dures |
| Médical grand public | 18-22 | 2 | 3 | 0 | Registre neuf pour le ZH, jugement sans expertise |
| Littéraire / idiomatique (chengyu, jeux de mots) | 23-26 | 0 | 2 | 2 | Registre éprouvé v7 (chengyu 31-35) — prolongé + jeux de mots |

## 5. LES 26 PAIRES — liste numérotée bilingue (à juger par Thomas)

> **Comment lire** : chaque paire = 1 requête + 3 documents candidats. Le verdict attendu est indiqué
> à droite (`✔ pertinent = 1`, `✘ non pertinent = 0`). Thomas **confirme ou corrige** chaque verdict en
> ne lisant que le français (§6). ZH = le texte réellement encodé par le modèle ; FR = traduction
> complète pour le jugement.

### Registre « langage courant » (groupes 1-6)

**Paire 1 — e-commerce : cuiseur à riz en panne** *(courant, facile)*
- **Requête** — ZH : 我在网上买的电饭煲用了三天就坏了，能退货吗？
  FR : « J'ai acheté un cuiseur à riz en ligne, il est tombé en panne au bout de trois jours : puis-je le renvoyer ? »
- ✔ **Doc pertinent** — ZH : 平台规定，家用电器自签收之日起七日内出现非人为的性能故障，支持退货退款，运费由商家承担；超过七日但仍在保修期内的，只能申请免费维修。
  FR : « Selon le règlement de la plateforme, si un appareil électroménager présente une panne non causée par l'utilisateur dans les 7 jours suivant la réception, retour et remboursement sont acceptés, port à la charge du vendeur ; au-delà de 7 jours mais encore sous garantie, seule une réparation gratuite est possible. »
- ✘ **Distracteur 1** — ZH : 食品生鲜类商品属于易腐商品，一经售出通常不接受七天无理由退货，以免变质后无法再次销售。
  FR : « Les produits alimentaires et frais sont périssables : une fois vendus, ils ne sont généralement pas repris (retour sans motif sous 7 jours), car ils s'altéreraient et ne pourraient plus être revendus. »
- ✘ **Distracteur 2** — ZH : 如果商品损坏是消费者自己使用不当造成的，比如进水或者摔落，属于人为原因，商家有权拒绝退货退款。
  FR : « Si le dommage est causé par une mauvaise utilisation du consommateur (entrée d'eau, chute), c'est une cause humaine : le vendeur peut refuser retour et remboursement. »
- **Piège** : même sujet « retour », mais catégorie différente (aliments) et condition différente (dommage humain).

**Paire 2 — colis « signé mais pas reçu »** *(courant, facile)*
- **Requête** — ZH : 我的包裹显示已经签收了，可是我并没有收到，是怎么回事？
  FR : « Mon colis est marqué "livré et signé", mais je ne l'ai pas reçu : que se passe-t-il ? »
- ✔ **Doc pertinent** — ZH : 快递显示已签收但本人没有收到，常见原因是快递员提前扫描或者把包裹放在了代收点、快递柜；可以先查看取件短信，再联系快递员核实实际签收地点和时间。
  FR : « Cause la plus fréquente : le livreur a scanné à l'avance ou déposé le colis en point relais / consigne ; consultez le SMS de retrait, puis contactez le livreur pour vérifier lieu et heure réels. »
- ✘ **Distracteur 1** — ZH : 如果包裹在运输途中连续三天没有物流更新，买家可以联系商家催件或者申请物流异常查询。
  FR : « Si un colis reste 3 jours sans mise à jour logistique en transit, l'acheteur peut relancer le vendeur ou demander une requête d'anomalie logistique. »
- ✘ **Distracteur 2** — ZH : 寄件人可以在包裹到达分拨中心之前修改收件地址，改址一般需要支付一定的服务费用。
  FR : « L'expéditeur peut modifier l'adresse avant l'arrivée au centre de tri, moyennant des frais de service. »
- **Piège** : même domaine logistique, mais autre situation (transit) et autre sujet (changement d'adresse).

**Paire 3 — tenue pour la Grande Muraille** *(courant, facile)*
- **Requête** — ZH : 明天要去爬长城，穿什么衣服比较合适？
  FR : « Demain je vais gravir la Grande Muraille : quelle tenue est la plus adaptée ? »
- ✔ **Doc pertinent** — ZH : 明天北京山区气温比市区低五到六度，风力四到五级；建议穿防风外套和防滑运动鞋，山顶风大，注意保暖。
  FR : « Demain, en montagne à Pékin, il fera 5-6 °C de moins qu'en ville, vent force 4-5 ; conseil : veste coupe-vent et chaussures antidérapantes, au sommet le vent est fort, couvrez-vous. »
- ✘ **Distracteur 1** — ZH : 夏季去海边游玩要注意防晒，紫外线最强的时段是上午十点到下午三点，需要涂抹防晒霜并戴好遮阳帽。
  FR : « En été à la plage, protégez-vous du soleil : UV les plus forts entre 10 h et 15 h, crème solaire et chapeau. »
- ✘ **Distracteur 2** — ZH : 故宫博物院每周一闭馆，其他日期开放；参观前需要提前在网上用身份证实名预约门票。
  FR : « Le musée du Palais est fermé le lundi, ouvert les autres jours ; réservez votre billet en ligne à l'avance avec votre carte d'identité. »
- **Piège** : même question (quoi porter) mais autre saison ; et info tourisme hors sujet (même ville).

**Paire 4 — téléphone suspendu** *(courant, facile)*
- **Requête** — ZH : 手机欠费停机了，怎样才能最快恢复通话？
  FR : « Mon téléphone est suspendu pour solde impayé : comment rétablir les appels au plus vite ? »
- ✔ **Doc pertinent** — ZH : 手机欠费停机后，通过微信、支付宝或运营商APP完成话费充值，系统通常会在几分钟内自动恢复通信；如果迟迟没有恢复，可以重启手机后再试。
  FR : « Après suspension, rechargez via WeChat, Alipay ou l'app de l'opérateur : le service revient généralement en quelques minutes ; sinon, redémarrez le téléphone. »
- ✘ **Distracteur 1** — ZH : 手机连不上无线网络时，可以先检查路由器的指示灯是否正常，再尝试重启路由器和手机。
  FR : « Si le téléphone ne se connecte pas au Wi-Fi, vérifiez le voyant du routeur, puis redémarrez routeur et téléphone. »
- ✘ **Distracteur 2** — ZH : 更换新手机时，旧手机里的照片和联系人可以提前备份到云端，再一键迁移到新设备。
  FR : « En changeant de téléphone, sauvegardez photos et contacts dans le cloud puis transférez-les en un clic vers le nouvel appareil. »
- **Piège** : même appareil mais autre panne (Wi-Fi) ; même domaine mais autre sujet (migration).

**Paire 5 — billet TGV : modification et frais** *(courant, moyenne)*
- **Requête** — ZH : 高铁票买错了日期，还能改签吗？需要手续费吗？
  FR : « J'ai acheté un billet de TGV pour la mauvaise date : puis-je le modifier ? Y a-t-il des frais ? »
- ✔ **Doc pertinent** — ZH : 车票在开车前48小时以上改签免收改签费；48小时以内改签按梯次收取费用。开车后改签需在当日24点前办理。
  FR : « À plus de 48 h du départ, la modification est gratuite ; à moins de 48 h, des frais par paliers s'appliquent. Après le départ, la modification doit être faite avant minuit le jour même. »
- ✘ **Distracteur 1** — ZH : 学生凭学生证购买学生票可以享受优惠，但乘车时必须随身携带学生证以备查验。
  FR : « Les étudiants bénéficient d'un tarif réduit sur présentation de leur carte, qu'ils doivent porter sur eux pendant le trajet. »
- ✘ **Distracteur 2** — ZH : 退票费按距离开车时间分档收取，距开车时间越近退票费越高；开车后一般不能退票，只能改签。
  FR : « Les frais d'ANNUlation sont facturés par paliers : plus on approche du départ, plus ils montent ; après le départ, on ne peut plus annuler, seulement modifier. »
- **Piège** : hard negative — dist 2 parle des frais mais du REMBOURSEMENT, pas de la modification.

**Paire 6 — soupe renversée à la livraison** *(courant, facile)*
- **Requête** — ZH : 点了一份外卖，骑手送来时汤全洒了，应该怎么办？
  FR : « J'ai commandé à livrer ; à l'arrivée du livreur, toute la soupe s'était renversée : que faire ? »
- ✔ **Doc pertinent** — ZH : 收到外卖后发现餐品洒漏或损坏，先拍照保留证据，再在平台订单页面申请售后；商家或平台核实后会安排退款或重新配送。
  FR : « Si le repas est renversé ou abîmé à la réception : photographiez-le comme preuve, ouvrez une réclamation sur la page de commande ; après vérification, remboursement ou nouvelle livraison. »
- ✘ **Distracteur 1** — ZH : 外卖下单后十分钟内可以免费取消；超过十分钟商家已接单，取消订单可能需要支付部分餐损费用。
  FR : « Une commande peut être annulée gratuitement dans les 10 minutes ; au-delà, si le commerçant l'a acceptée, l'annulation peut entraîner des frais. »
- ✘ **Distracteur 2** — ZH : 骑手送餐超时时，平台一般会根据超时时长发放无门槛优惠券作为补偿。
  FR : « En cas de retard du livreur, la plateforme accorde généralement un bon de réduction sans condition, proportionné au retard. »
- **Piège** : même domaine, mais autre moment (annulation) et autre incident (retard au lieu de casse).

### Registre « technique informatique » (groupes 7-12) — faiblesse mesurée v1

**Paire 7 — document perdu après un plantage** *(technique, moyenne)*
- **Requête** — ZH : 写了半天的文档还没来得及保存，电脑突然死机重启了，内容还能找回来吗？
  FR : « J'ai tapé un document une demi-journée sans le sauvegarder, l'ordinateur a planté et redémarré : puis-je récupérer le contenu ? »
- ✔ **Doc pertinent** — ZH : 如果文档从未保存过，内容只存放在内存里，电脑死机重启后内存数据会全部丢失，无法找回；如果开启了自动保存或者之前手动保存过，可以从磁盘上的恢复副本中找回大部分内容。
  FR : « Jamais enregistré = contenu uniquement en mémoire : après plantage, les données mémoire sont perdues, irrécupérables ; si la sauvegarde auto était active ou un enregistrement manuel a eu lieu, l'essentiel se récupère depuis la copie sur disque. »
- ✘ **Distracteur 1** — ZH : 电脑死机时可以先按Ctrl加Alt加Delete打开任务管理器，结束没有响应的程序，很多时候不必强制重启电脑。
  FR : « Lors d'un plantage, Ctrl+Alt+Suppr ouvre le gestionnaire des tâches pour terminer le programme figé ; souvent, pas besoin de forcer le redémarrage. »
- ✘ **Distracteur 2** — ZH : 固态硬盘没有机械部件，读写速度比机械硬盘快，也更加抗震，但同容量价格更高。
  FR : « Le SSD n'a pas de pièces mécaniques : plus rapide et plus résistant aux chocs que le disque mécanique, mais plus cher à capacité égale. »
- **Piège** : contraste registre vulgaire (requête) ↔ technique (mémoire/disque) — cible la faiblesse v1 (paire 10 « perte non persistée »).

**Paire 8 — pourquoi la complexité du mot de passe** *(technique, moyenne)*
- **Requête** — ZH : 为什么网站注册时总是要求密码同时包含大写字母、数字和特殊符号？
  FR : « Pourquoi les sites exigent-ils toujours un mot de passe avec majuscules, chiffres ET symboles ? »
- ✔ **Doc pertinent** — ZH : 密码包含的字符种类越多，暴力破解需要尝试的组合数量就越大，破解难度成倍增加；要求大小写字母、数字和符号，是为了降低账号被猜中或被撞库攻击的风险。
  FR : « Plus il y a de types de caractères, plus le nombre de combinaisons à essayer en force brute est grand ; exiger majuscules/chiffres/symboles réduit le risque de devinette ou d'attaque par bourrage d'identifiants. »
- ✘ **Distracteur 1** — ZH : 网站使用HTTPS协议加密传输数据，浏览器地址栏的小锁图标表示浏览器与服务器之间的通信是加密的。
  FR : « Les sites chiffrent le transport via HTTPS : le cadenas de la barre d'adresse indique une communication chiffrée navigateur-serveur. »
- ✘ **Distracteur 2** — ZH : 开启双因素认证后，登录时除了密码还要输入手机验证码，即使密码泄露，攻击者也很难登录账号。
  FR : « Avec la double authentification, un code SMS s'ajoute au mot de passe : même en cas de fuite, l'attaquant a du mal à se connecter. »
- **Piège** : hard negative — dist 2 est une bonne pratique de sécurité mais répond à « fuite de mot de passe », pas à « pourquoi la complexité ».

**Paire 9 — pourquoi ×4 quand la liste double** *(technique, difficile)*
- **Requête** — ZH : 一个处理客户名单的程序，名单人数翻了一倍，运行时间却变成了原来的四倍，为什么？
  FR : « Un programme traitant une liste de clients met 4× plus de temps quand la liste double : pourquoi ? »
- ✔ **Doc pertinent** — ZH : 这类程序很可能把客户两两配对比较，例如计算每一对客户之间的相似度；人数从N增加到2N时，需要处理的组合对数大约从N的平方增长到4倍的N的平方，所以时间接近原来的四倍。
  FR : « Le programme compare probablement les clients deux à deux (ex. similarité entre paires) ; en passant de N à 2N, le nombre de paires passe d'environ N² à 4N², d'où un temps proche du quadruple. »
- ✘ **Distracteur 1** — ZH : 程序变慢可能是因为电脑同时打开了太多软件，内存被占满，系统开始频繁读写硬盘上的虚拟内存。
  FR : « Le ralentissement peut venir de trop de logiciels ouverts : mémoire saturée, le système lit/écrit sans cesse la mémoire virtuelle sur le disque. »
- ✘ **Distracteur 2** — ZH : 如果程序需要从网络上下载大量数据，网速慢的时候，整体处理时间会明显变长。
  FR : « Si le programme télécharge beaucoup de données, un réseau lent allonge nettement le temps total. »
- **Piège** : cible directe de la faiblesse mesurée v1 (O(n²) 0,52) — deux causes de lenteur plausibles mais fausses.

**Paire 10 — qu'est-ce qu'une transaction** *(technique, difficile)*
- **Requête** — ZH : 数据库里说的「事务」是什么意思？它和普通的一组操作有什么区别？
  FR : « Que signifie "transaction" en base de données ? En quoi diffère-t-elle d'un simple groupe d'opérations ? »
- ✔ **Doc pertinent** — ZH : 数据库事务是一组操作的集合，具有ACID四个特性：原子性保证全部成功或全部回滚，一致性、隔离性和持久性保证数据在并发和故障下仍然可靠；普通的一组操作没有这种要么全部生效、要么全部不生效的保证。
  FR : « Une transaction est un ensemble d'opérations doté des propriétés ACID : l'atomicité garantit tout-ou-rien, cohérence/isolation/durabilité assurent la fiabilité face à la concurrence et aux pannes ; un simple groupe d'opérations n'offre pas cette garantie. »
- ✘ **Distracteur 1** — ZH : 把多条SQL语句写进一个脚本一次发送给数据库执行，也叫事务，主要好处是减少网络往返次数。
  FR : « Écrire plusieurs instructions SQL dans un script envoyé en une fois s'appelle aussi une transaction ; l'intérêt principal est de réduire les allers-retours réseau. »
- ✘ **Distracteur 2** — ZH : 数据库备份就是把数据复制到另一个存储位置，发生灾难时可以用备份文件恢复数据，减少损失。
  FR : « La sauvegarde copie les données vers un autre stockage ; en cas de sinistre, on restaure depuis le fichier de sauvegarde. »
- **Piège** : hard negative définitionnel (type hexose v2) — dist 1 donne une définition FAUSSE du même terme.

**Paire 11 — Base64 est-il un chiffrement** *(technique, difficile)*
- **Requête** — ZH : 我们的聊天内容用Base64「加密」了，这样安全吗？
  FR : « Nos conversations sont "chiffrées" en Base64 : est-ce sûr ? »
- ✔ **Doc pertinent** — ZH : Base64只是一种编码方式，不是加密算法；它把二进制数据转换成文本，没有任何密钥保护，任何人拿到编码后的内容都可以直接还原，因此不能用Base64来保护聊天隐私。
  FR : « Base64 est un encodage, pas un chiffrement : il convertit le binaire en texte sans clé, et n'importe qui peut le reconvertir — il ne protège donc pas la confidentialité d'une conversation. »
- ✘ **Distracteur 1** — ZH : 使用端到端加密的聊天软件，消息在发送端加密，只有接收方能够解密，连服务器也无法查看聊天内容。
  FR : « Les messageries chiffrées de bout en bout : chiffré côté émetteur, seul le destinataire déchiffre, même le serveur ne peut pas lire. »
- ✘ **Distracteur 2** — ZH : 哈希函数如SHA-256可以把任意长度的内容变成固定长度的摘要，而且无法从摘要还原原文，常用于保存密码。
  FR : « Le hachage (SHA-256) transforme tout contenu en empreinte de taille fixe, irréversible ; utilisé pour stocker les mots de passe. »
- **Piège** : hard negative — dist 1 est la bonne réponse à « comment protéger un chat », pas à « Base64 est-il sûr ».

**Paire 12 — pourquoi la 2e visite est plus rapide** *(technique, moyenne)*
- **Requête** — ZH : 同一个网页，第二次打开比第一次快很多，是什么原因？
  FR : « Le même site s'ouvre beaucoup plus vite la deuxième fois que la première : pourquoi ? »
- ✔ **Doc pertinent** — ZH : 浏览器会把图片、样式表等静态资源缓存到本地，第二次访问时直接使用本地副本，无需重新下载；服务器端也会把常用数据放进缓存，减少数据库查询次数。
  FR : « Le navigateur met en cache les ressources statiques (images, CSS) et les réutilise à la 2e visite sans re-télécharger ; côté serveur, les données fréquentes sont mises en cache pour réduire les requêtes à la base. »
- ✘ **Distracteur 1** — ZH : 网站在访问高峰期用户太多，服务器响应变慢，这是典型的性能瓶颈，可以通过扩容服务器缓解。
  FR : « Aux heures de pointe, trop de visiteurs ralentissent le serveur : goulot d'étranglement typique, atténuable en augmentant la capacité. »
- ✘ **Distracteur 2** — ZH : 内容分发网络CDN把网站资源部署到离用户更近的节点，可以显著加快用户的首次访问速度。
  FR : « Un CDN déploie les ressources sur des nœuds proches des utilisateurs et accélère nettement la PREMIÈRE visite. »
- **Piège** : hard negative temporel — dist 2 explique la première visite, la requête porte sur la seconde.

### Registre « juridique / travail » (groupes 13-17) — éprouvé v9

**Paire 13 — pas de contrat écrit depuis ~1 an** *(juridique-travail, difficile)*
- **Requête** — ZH : 入职快一年了，公司一直没跟我签劳动合同，我能得到什么赔偿？
  FR : « Cela fait presque un an que je suis en poste sans contrat de travail signé : à quels dédommagements ai-je droit ? »
- ✔ **Doc pertinent** — ZH : 用人单位自用工之日起超过一个月不满一年未与劳动者订立书面劳动合同的，应当向劳动者每月支付二倍的工资；用工满一年仍未订立书面合同的，视为双方已订立无固定期限劳动合同。
  FR : « Au-delà d'un mois et en deçà d'un an sans contrat écrit, l'employeur doit verser chaque mois le double du salaire ; après un an complet sans signature, un contrat à durée indéterminée est réputé conclu. »
- ✘ **Distracteur 1** — ZH : 试用期内，公司认为员工不符合录用条件的，可以解除劳动合同，无需支付经济补偿金。
  FR : « Pendant l'essai, si l'entreprise juge le salarié inapte aux conditions d'embauche, elle peut rompre le contrat sans indemnité économique. »
- ✘ **Distracteur 2** — ZH : 员工自己主动提出辞职的，公司一般不需要支付经济补偿金，除非公司存在拖欠工资等法定过错。
  FR : « En cas de démission volontaire, l'entreprise ne doit généralement pas d'indemnité de licenciement, sauf faute légale de sa part (salaires impayés, etc.). »
- **Piège** : hard negative financier — dist 2 parle d'argent mais du scénario « départ volontaire », pas « absence de contrat ».

**Paire 14 — combien de jours de congés annuels** *(juridique-travail, moyenne)*
- **Requête** — ZH : 我已经工作三年了，今年应该有几天带薪年假？
  FR : « Je travaille depuis trois ans : combien de jours de congés annuels payés cette année ? »
- ✔ **Doc pertinent** — ZH : 职工累计工作已满一年不满十年的，年休假为五天；已满十年不满二十年的，年休假为十天；已满二十年的，年休假为十五天。
  FR : « 1 à 10 ans d'ancienneté cumulative : 5 jours ; 10 à 20 ans : 10 jours ; 20 ans et plus : 15 jours. »
- ✘ **Distracteur 1** — ZH : 元旦、春节、清明节等法定节假日不计入年休假天数，年休假应当连续或者分段安排。
  FR : « Les jours fériés (Nouvel An, Fête du Printemps, Qingming…) ne comptent pas dans les congés annuels, qui se prennent de façon continue ou fractionnée. »
- ✘ **Distracteur 2** — ZH : 员工离职时如果还有未休完的年休假，公司应当按照其日工资收入的百分之三百支付未休年休假工资报酬。
  FR : « Au départ du salarié, les congés annuels non pris sont indemnisés à 300 % du salaire journalier. »
- **Piège** : hard negative — même sujet (congés annuels), mais solde au départ ≠ droit annuel.

**Paire 15 — chute dans l'escalier au travail** *(juridique-travail, moyenne)*
- **Requête** — ZH : 上班时间在公司楼梯上摔伤了腿，这能算工伤吗？
  FR : « Je me suis blessé à la jambe en tombant dans l'escalier de l'entreprise pendant les heures de travail : est-ce un accident du travail ? »
- ✔ **Doc pertinent** — ZH : 在工作时间和工作场所内，因工作原因受到事故伤害的，应当认定为工伤；在上下班途中受到非本人主要责任的交通事故伤害的，也应当认定为工伤。
  FR : « Une blessure par accident survenu pendant le temps et sur le lieu de travail pour motif professionnel est reconnue comme accident du travail ; un accident de trajet dont le salarié n'est pas principalement responsable l'est également. »
- ✘ **Distracteur 1** — ZH : 职工在工作时间和工作岗位突发疾病，四十八小时内经抢救无效死亡的，视同工伤。
  FR : « Un salarié frappé d'une maladie soudaine au travail et décédé dans les 48 h malgré les soins est assimilé à une victime d'accident du travail. »
- ✘ **Distracteur 2** — ZH : 工伤职工需要暂停工作接受治疗的，停工留薪期内原工资福利待遇不变，由所在单位按月支付。
  FR : « Pendant l'arrêt de travail pour soins, la victime d'un accident du travail conserve salaire et avantages d'origine, versés chaque mois par l'employeur. »
- **Piège** : hard negative — dist 1 partage « 工作时间和工作岗位 » mais vise le décès subit, pas la chute.

**Paire 16 — salaire d'essai à 50 %** *(juridique-travail, facile)*
- **Requête** — ZH : 公司说试用期工资只有正式工资的一半，这样合法吗？
  FR : « L'entreprise annonce un salaire d'essai égal à la moitié du salaire normal : est-ce légal ? »
- ✔ **Doc pertinent** — ZH : 劳动者在试用期的工资不得低于本单位相同岗位最低档工资或者劳动合同约定工资的百分之八十，并且不得低于用人单位所在地的最低工资标准。
  FR : « Le salaire d'essai ne peut être inférieur à 80 % du salaire le plus bas du même poste ou du salaire convenu au contrat, ni au salaire minimum local. »
- ✘ **Distracteur 1** — ZH : 试用期的长短由劳动合同期限决定：合同期限三年以上的，试用期最长不得超过六个月。
  FR : « La durée d'essai dépend de la durée du contrat : pour 3 ans et plus, maximum 6 mois. »
- ✘ **Distracteur 2** — ZH : 只要员工本人书面同意，公司就可以与员工约定低于正式工资标准的试用期工资。
  FR : « Dès lors que le salarié donne son accord écrit, l'entreprise peut convenir d'un salaire d'essai inférieur au salaire normal. »
- **Piège** : hard negative juridique — dist 2 est plausible mais FAUX en droit (l'accord écrit ne déroge pas au plancher légal).

**Paire 17 — congé de maternité** *(juridique-travail, facile)*
- **Requête** — ZH : 女员工生完孩子能休多少天产假？
  FR : « Combien de jours de congé de maternité une salariée a-t-elle après l'accouchement ? »
- ✔ **Doc pertinent** — ZH : 女职工生育享受九十八天产假，其中产前可以休假十五天；难产的增加产假十五天，生育多胞胎的，每多生育一个婴儿增加产假十五天。
  FR : « 98 jours de congé de maternité, dont 15 jours avant l'accouchement ; +15 jours en cas d'accouchement difficile ; +15 jours par enfant supplémentaire (naissances multiples). »
- ✘ **Distracteur 1** — ZH : 男职工的陪产假天数由各地自行规定，多数地区为十五天左右，休假期间工资照发。
  FR : « Le congé de paternité est fixé localement : environ 15 jours dans la plupart des régions, salaire maintenu. »
- ✘ **Distracteur 2** — ZH : 哺乳未满一周岁婴儿的女职工，每天享有一小时哺乳时间；生育多胞胎的，每多哺乳一个婴儿每天增加一小时。
  FR : « La salariée allaitant un enfant de moins d'un an dispose d'une heure d'allaitement par jour ; +1 heure par enfant allaité en cas de naissance multiple. »
- **Piège** : piège de personne (père vs mère) ; hard negative thématique (allaitement vs congé).

### Registre « médical grand public » (groupes 18-22)

**Paire 18 — enfant à 39 °C la nuit** *(medical, facile)*
- **Requête** — ZH : 孩子半夜发烧到三十九度，家长应该马上做什么？
  FR : « L'enfant a 39 °C de fièvre en pleine nuit : que doivent faire les parents tout de suite ? »
- ✔ **Doc pertinent** — ZH : 孩子体温超过三十八度五，可以按说明书剂量服用儿童退烧药，同时多喝温水、减少衣物帮助散热；如果出现抽搐、精神萎靡或者高烧持续不退，应当立即就医。
  FR : « Au-delà de 38,5 °C : antipyrétique pour enfant selon la notice, eau tiède, alléger les vêtements ; en cas de convulsions, d'abattement ou de fièvre persistante, consulter immédiatement. »
- ✘ **Distracteur 1** — ZH : 普通感冒大多由病毒引起，抗生素对病毒无效，孩子感冒一般不需要使用抗生素。
  FR : « Le rhume est viral ; les antibiotiques sont inefficaces contre les virus : un enfant enrhumé n'en a généralement pas besoin. »
- ✘ **Distracteur 2** — ZH : 用酒精大面积擦拭身体给孩子物理降温，可能引起皮肤吸收中毒，现在已经不再推荐。
  FR : « Frictionner largement le corps à l'alcool pour faire baisser la fièvre peut intoxiquer par absorption cutanée : pratique déconseillée aujourd'hui. »
- **Piège** : hard negative — dist 2 traite bien de la fièvre, mais dit ce qu'il ne faut PAS faire, pas quoi faire.

**Paire 19 — finir la cure d'antibiotiques** *(medical, moyenne)*
- **Requête** — ZH : 医生开的抗生素吃了三天，症状好了很多，剩下的药还要继续吃完吗？
  FR : « Après 3 jours d'antibiotiques prescrits, les symptômes vont beaucoup mieux : faut-il finir la boîte ? »
- ✔ **Doc pertinent** — ZH : 抗生素应当按照医嘱完成整个疗程，即使症状好转也不能提前停药；提前停药可能导致细菌没有被完全清除，产生耐药菌，感染也容易复发。
  FR : « Terminez toute la durée prescrite même si ça va mieux ; un arrêt précoce peut laisser des bactéries, créer une résistance et faire récidiver l'infection. »
- ✘ **Distracteur 1** — ZH : 服用抗生素期间应避免饮酒，否则可能引起头晕、恶心、心慌等不适反应。
  FR : « Pendant un traitement antibiotique, évitez l'alcool (vertiges, nausées, palpitations). »
- ✘ **Distracteur 2** — ZH : 家里剩下的抗生素可以留着下次感冒时再吃，这样能省下挂号和买药的钱。
  FR : « Gardez les antibiotiques restants pour le prochain rhume : cela économise consultation et médicaments. »
- **Piège** : hard negative d'opposition — dist 2 conseille exactement le contraire (et dangereusement).

**Paire 20 — hypertension : médicaments à vie ?** *(medical, moyenne)*
- **Requête** — ZH : 量了几次血压都偏高，是不是以后一辈子都要吃降压药了？
  FR : « Plusieurs mesures donnent une tension élevée : devrai-je prendre des antihypertenseurs toute ma vie ? »
- ✔ **Doc pertinent** — ZH : 确诊高血压后，轻度患者可以先通过低盐饮食、规律运动和控制体重等生活方式调整三到六个月；血压仍然不达标时再开始药物治疗，部分患者坚持健康生活方式后可以在医生评估下减少甚至停用药物。
  FR : « Après diagnostic, les cas légers peuvent d'abord modifier leur mode de vie (peu de sel, sport, poids) pendant 3 à 6 mois ; médicaments seulement si la tension reste hors cible ; certains patients peuvent ensuite réduire, voire arrêter, sur évaluation médicale. »
- ✘ **Distracteur 1** — ZH : 糖尿病患者需要定期监测血糖，主食尽量选择粗粮，并减少含糖饮料的摄入。
  FR : « Les diabétiques surveillent leur glycémie, privilégient les céréales complètes et réduisent les boissons sucrées. »
- ✘ **Distracteur 2** — ZH : 家用血压计分为臂式和腕式两种，臂式血压计的测量结果通常比腕式更准确。
  FR : « Tensiomètres de bras et de poignet : la mesure au bras est généralement plus fiable. »
- **Piège** : hard negative lexical — 血压计 (appareil) vs 高血压 (maladie) ; réponse nuancée « ça dépend ».

**Paire 21 — bras rouge et gonflé après le vaccin** *(medical, facile)*
- **Requête** — ZH : 打完疫苗后胳膊又红又肿，还有点低烧，这正常吗？
  FR : « Après le vaccin, mon bras est rouge et gonflé et j'ai un peu de fièvre : est-ce normal ? »
- ✔ **Doc pertinent** — ZH : 接种疫苗后出现局部红肿、疼痛和低热，是常见的免疫反应，一般一两天内自行缓解；可以用冷敷缓解局部不适，如果症状持续加重，应及时就医。
  FR : « Rougeur, douleur locale et fièvre légère après vaccination sont des réactions immunitaires courantes, résolues en 1-2 jours ; compresse froide ; consulter si aggravation. »
- ✘ **Distracteur 1** — ZH : 接种疫苗前应如实告知医生自己的过敏史，对疫苗成分严重过敏的人不能接种该疫苗。
  FR : « Avant la vaccination, signalez vos allergies ; une allergie grave à un composant contre-indique le vaccin. »
- ✘ **Distracteur 2** — ZH : 被狗咬伤后，要尽快用肥皂水和流动清水冲洗伤口，并在二十四小时内接种狂犬疫苗。
  FR : « Après une morsure de chien : laver au savon et à l'eau courante, puis vaccin antirabique sous 24 h. »
- **Piège** : piège temporel (avant vs après) ; hard negative lexical (疫苗 générique vs 狂犬疫苗).

**Paire 22 — le calcium seul suffit-il ?** *(medical, moyenne)*
- **Requête** — ZH : 中老年人光吃钙片，能预防骨质疏松吗？
  FR : « Prendre seulement des comprimés de calcium suffit-il aux personnes d'âge mûr pour prévenir l'ostéoporose ? »
- ✔ **Doc pertinent** — ZH : 预防骨质疏松不能光靠吃钙片：还需要维生素D帮助钙吸收，并配合负重运动和适量蛋白质；吸烟、过量饮酒和长期不运动会加速骨量流失。
  FR : « Le calcium seul ne suffit pas : il faut la vitamine D pour l'absorption, des exercices en charge et des protéines ; tabac, alcool excessif et sédentarité accélèrent la perte osseuse. »
- ✘ **Distracteur 1** — ZH : 补钙过量可能引起便秘，还会增加肾结石的风险，每日钙摄入量应根据年龄和饮食情况调整。
  FR : « Un excès de calcium peut causer constipation et calculs rénaux ; l'apport quotidien s'adapte à l'âge et à l'alimentation. »
- ✘ **Distracteur 2** — ZH : 维生素C有助于铁的吸收，缺铁性贫血患者可以在医生指导下补充铁剂。
  FR : « La vitamine C aide l'absorption du fer ; les anémiques par carence en fer peuvent se supplémenter sous avis médical. »
- **Piège** : hard negative — même mot 钙 mais question « excès » ≠ « efficacité » ; piège d'analogie (vitamine + absorption, autre minéral).

### Registre « littéraire / idiomatique » (groupes 23-26) — chengyu et jeux de mots

**Paire 23 — 亡羊补牢 (réparer l'enclos)** *(litteraire, moyenne)*
- **Requête** — ZH : 项目出过一次事故，现在再补安全措施还来得及吗？
  FR : « Le projet a connu un incident : est-il encore temps de renforcer les mesures de sécurité ? »
- ✔ **Doc pertinent** — ZH : 「亡羊补牢」的意思是羊丢了以后修补羊圈，比喻出了问题以后及时补救，可以防止损失继续扩大，所以任何时候补救都不算晚。
  FR : « "Réparer l'enclos après la perte des moutons" : remédier à temps après un problème évite d'aggraver les pertes — il n'est jamais trop tard pour réparer. »
- ✘ **Distracteur 1** — ZH : 「画蛇添足」比喻做了多余的事反而把事情弄糟，提醒人们做事要适可而止。
  FR : « "Ajouter des pattes au serpent" : faire du superflu gâche le travail — savoir s'arrêter à temps. »
- ✘ **Distracteur 2** — ZH : 「未雨绸缪」的意思是趁着天还没下雨就修缮房屋门窗，比喻提前做好准备，防患于未然。
  FR : « "Réparer la maison avant la pluie" : se préparer à l'avance pour prévenir le risque. »
- **Piège** : hard negative — dist 2 partage le champ « réparer/se préparer » mais logique temporelle OPPOSÉE (avant vs après).

**Paire 24 — 塞翁失马 (le vieil homme et son cheval)** *(litteraire, difficile)*
- **Requête** — ZH : 这次竞标失败，对我们来说是不是只有坏事？
  FR : « Cet échec d'appel d'offres n'est-il pour nous que du négatif ? »
- ✔ **Doc pertinent** — ZH : 「塞翁失马，焉知非福」讲的是边塞老人丢了马，邻居来安慰他，他却说这未必不是福气，后来走失的马果然带回了一匹骏马；祸与福在一定条件下可以互相转化。
  FR : « "Le vieil homme de la frontière perd son cheval : qui sait si ce n'est pas un bonheur ?" — le cheval revient accompagné d'un coursier de race ; malheur et bonheur peuvent se convertir l'un dans l'autre. »
- ✘ **Distracteur 1** — ZH : 「破釜沉舟」出自项羽的故事，比喻下定决心、不留退路、拼死一搏。
  FR : « "Briser les marmites, couler les bateaux" (Xiang Yu) : se couper toute retraite et lutter jusqu'au bout. »
- ✘ **Distracteur 2** — ZH : 「祸不单行」指不幸的事往往接二连三地发生，提醒人们在遭遇挫折时更要小心防范。
  FR : « "Le malheur ne vient jamais seul" : les malheurs s'enchaînent — redoubler de prudence après un revers. »
- **Piège** : hard negative d'opposition — 祸 commun, morale contraire (malheurs en chaîne vs malheur → chance).

**Paire 25 — qui paie quand il dit « 我买单 »** *(litteraire, difficile — jeu de mots)*
- **Requête** — ZH : 同事说这顿饭他「买单」，是让他付钱还是让我付钱？
  FR : « Un collègue dit qu'il "买单" pour ce repas : est-ce lui qui paie, ou moi ? »
- ✔ **Doc pertinent** — ZH : 「买单」在口语里表示结账付钱，「我买单」就是「我来付钱」，由说话人承担费用；这个词原本在粤语里写作「埋单」。
  FR : « "买单" = régler l'addition en langue parlée ; "je 买单" = c'est MOI qui paie ; à l'origine, cantonais "埋单". »
- ✘ **Distracteur 1** — ZH : 「点单」指顾客在餐厅挑选菜品并告诉服务员，之后厨房才会开始准备。
  FR : « "点单" = choisir les plats et les annoncer au serveur ; la cuisine prépare ensuite. »
- ✘ **Distracteur 2** — ZH : 「AA制」指大家一起吃饭时各人支付自己那一份费用，谁也不请谁。
  FR : « Le "système AA" : chacun paie sa part, personne n'invite personne. »
- **Piège** : hard negative lexical (买单/点单 partagent 单) ; dist 2 répond à une variante de « qui paie ».

**Paire 26 — 举一反三 (louange du professeur)** *(litteraire, moyenne)*
- **Requête** — ZH : 老师夸小明「举一反三」，这是在夸他什么？
  FR : « Le professeur félicite Xiaoming en disant "举一反三" : que loue-t-il chez lui ? »
- ✔ **Doc pertinent** — ZH : 「举一反三」出自《论语》，指从一件事物类推而知道许多其他事物，形容人善于触类旁通、由此及彼地推理。
  FR : « "举一反三" (Entretiens de Confucius) : d'un exemple donné, déduire par analogie beaucoup d'autres choses — savoir généraliser et raisonner de cas en cas. »
- ✘ **Distracteur 1** — ZH : 「三心二意」形容人拿不定主意、心思不专一，与「专心致志」意思相反。
  FR : « "三心二意" : irrésolu, esprit dispersé — le contraire de "专心致志" (concentré sur une seule tâche). »
- ✘ **Distracteur 2** — ZH : 「温故知新」也出自《论语》，指温习旧知识可以获得新的理解，强调复习的重要性。
  FR : « "温故知新" (aussi des Entretiens) : réviser l'ancien pour en tirer une compréhension nouvelle — l'importance de la révision. »
- **Piège** : hard negative structurel (squelette 三/二 identique, sens contraire) ; même source classique, même thème apprentissage.

## 6. Protocole de jugement — 1 page pour Thomas

**Objectif** : valider les verdicts attendus des 26 paires (78 documents) avant toute mesure.

1. **Ce que tu valides, paire par paire** : pour chaque paire, il y a 1 requête et 3 documents.
   Le banc attend : **1 document pertinent** (celui qui répond exactement à la requête) et **2 documents
   non pertinents** (même sujet, mais qui ne répondent pas — ou répondent faux). Tu juges chaque document
   **en français uniquement** (§5), sans lire le chinois : la question est toujours « ce document
   répond-il à la requête ? ».
2. **Comment noter** : pour chaque document, écris l'un de :
   - **OK** = verdict attendu confirmé (ex. « Paire 1, doc 1 : OK pertinent ») ;
   - **✗ corrigé** = verdict attendu faux, avec le nouveau verdict (pertinent ↔ non pertinent) et une
     ligne de justification ;
   - **? reformulé** = texte ZH ambigu, doc trop proche d'un autre, ou traduction FR douteuse — ne
     tranche pas, je réécris la paire et on la rejuge.
3. **Cas limites (pertinent partiel)** : un doc « à moitié utile » (ex. donne la bonne règle mais pas la
   valeur demandée) = **non pertinent**, noté avec la mention « partiel ». S'il répond vraiment à la
   question en plus d'être partiel, marque-le « OK + partiel » : je découperai la paire plutôt que de
   forcer un binaire faux.
4. **Cas limite (distracteur qui répond aussi)** : si un distracteur te semble répondre correctement à
   la requête, marque « ✗ corrigé → pertinent (doublon) » : le doc sera remplacé — un banc de retrieval
   ne garde jamais deux bonnes réponses par groupe.
5. **Cas limite (contenu faux dans un doc)** : deux distracteurs donnent volontairement des réponses
   FAUSSES mais plausibles (paire 16 dist 2 : « l'accord écrit permet de baisser le salaire » ; paire 19
   dist 2 : « gardez les antibiotiques pour le prochain rhume »). Règle : **faux = non pertinent**, même
   si le doc « répond » — on juge la pertinence de la réponse, pas la seule présence du sujet.
6. **Critère de sortie** : le banc est validé quand **≥ 90 % des paires (soit ≥ 24/26) sont confirmées
   sans modification** ET que chaque correction est consignée (paire, doc, ancien → nouveau verdict,
   raison). En dessous, je corrige les paires marquées ✗/? et on rejuge une seule fois ; au-delà d'un
   aller-retour, on fige ce qui est confirmé et on retire ce qui ne l'est pas.
7. **Durée estimée** : ~1-2 min par paire (lecture FR seule), soit 30-50 min pour les 26 paires ; les
   verdicts sont consignés datés par le lead dans `points-etape.md`.

## 7. Registres faibles couverts (pour l'extension finetune-v03)

| Registre faible mesuré | Preuve | Paires ZH qui le ciblent |
|---|---|---|
| **Technique ↔ vulgaire** | v1 : sel/dissociation 0,44 · O(n²) 0,52 | Paires **7** (mémoire/disque), **8** (complexité → force brute), **9** (O(n²), cible directe), **12** (cache) : requête en mots de tous les jours, doc pertinent en termes techniques |
| **Définitions formelles** | v2 : fort terme↔terme (isotopes 0,74), à consolider en ZH | Paire **10** (ACID), **11** (encodage vs chiffrement) — définitions exactes à distinguer de définitions fausses |
| **Pièges hard-negative** | v2 : hexose 0,61 (le modèle a choisi le piège) ; v6 : 24 pièges de proximité | Distracteurs « même champ, détail qui inverse » : **5** (退票 vs 改签), **8** (2FA), **10** (fausse définition), **11** (E2EE), **12** (CDN 1re visite), **14** (solde vs droit), **15** (décès 48 h), **16** (règle fausse), **19** (conseil opposé), **20** (血压计), **22** (excès vs efficacité), **23-26** (chengyu à morale opposée / 单 partagé) |
| **Jugement de registre juridique ZH** | v9 : éprouvé (29-34) | Paires **13-17** : variantes plus dures (seuils 1 mois/1 an, barèmes, dispositions voisines) |

**Différence assumée avec v1/v2** : les faiblesses mesurées sont ici **ciblées mais avec des jugements
binaires décidables en français** (pas d'équivalence contestable type hexose) — le banc teste la
capacité du modèle à séparer les registres et les sens, sans dépendre d'une expertise que Thomas n'a
pas. L'extension finetune-v03 peut donc mesurer « avant/après » sur ces 26 groupes sans re-jugement
supplémentaire une fois les verdicts validés.

## 8. Blocages / questions

1. **Adaptation `eval.mjs` pour le label 0** : les 52 distracteurs sont en label 0 (binaire demandé) ;
   `eval.mjs` ne moyenne que les groupes 1 et 0,5 — adaptation d'une ligne nécessaire pour la campagne
   (ligne 63 : `0.5` → `0`). **Je n'ai rien modifié** (périmètre agent statique) : à faire par l'agent
   de mesure, ou conversion en 0,5 si le lead préfère la compatibilité stricte (conversion triviale,
   documentée §3).
2. **Exactitude juridique des paires 13-17** : les documents s'inspirent de dispositions chinoises
   réelles (double salaire art. 82, congés annuels art. 3 du règlement, accident du travail art. 14-15,
   salaire d'essai art. 20, maternité art. 7 du règlement spécial) — rédigés de mémoire, à faire relire
   par un expert avant tout usage public. Pour le jugement retrieval, l'exactitude légale n'est pas le
   critère (pertinence de la réponse l'est), mais je préfère le signaler.
3. **Distracteurs « réponse fausse »** (16-dist2, 19-dist2, 10-dist1) : verdict attendu 0 car la
   réponse est fausse ou ne répond pas — confirmé par la règle du protocole §6.5 ; si Thomas juge
   autrement, la règle de notation devra être retranchée avec le lead.
4. **Seuils 0,60/0,85** : repris d'`eval.mjs` pour la lecture ; leur validation réelle sur ce banc
   exige une campagne de mesure (vague 2, sous `.bench-lock`) — hors de mon périmètre statique.
5. **Traduction FR de contrôle** : les 104 traductions (§5) sont ma traduction de travail pour le
   jugement ; si une traduction paraît douteuse à Thomas, la marquer « ? reformulé » suffit (§6.2) —
   le ZH reste l'autorité encodée.

## 9. Fichiers produits (agent banc-zh)

- [`docs/passe-perfection-2026-12-08/banc-zh.md`](banc-zh.md) — ce rapport (synthèse + 26 paires
  bilingues + protocole + registres faibles + blocages).
- [`docs/passe-perfection-2026-12-08/data/banc-zh.json`](data/banc-zh.json) — le banc : 78 lignes,
  26 groupes, format aligné v7/v9 (validé : 78 lignes, 26 groupes, labels 1×26 / 0×52, 5 registres).

Aucune autre écriture, aucune modification de code ni de banc existant, aucun serveur lancé,
`.bench-lock` non touché.
