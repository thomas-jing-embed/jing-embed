# Message au support Gitee — lier un numéro français (texte prêt à envoyer)

**À envoyer depuis :** `jingembed@gmail.com` (compte Gitee `thomas-jing-embed`, lié par GitHub OAuth)
**À :** `git@oschina.cn` (adresse indiquée sur Gitee) — ou via l'issue publique [oschina/git-osc #IKACOM](https://gitee.com/oschina/git-osc/issues/IKACOM)
**Objet :** Unable to bind a French mobile number — cannot import my public GitHub repository

## Corps (EN, à copier tel quel)

```text
Hello Gitee Support,

I created a Gitee account (username: thomas-jing-embed, e-mail: jingembed@gmail.com,
signed in with GitHub OAuth). I would like to import my public GitHub repository
(thomas-jing-embed/jing-embed) as a public mirror.

However, every import attempt (both "Import repository from url" and "from Github")
fails with: "The current mobile phone number needs to be bound to the warehouse".
When I try to bind my phone number (bind phone), the form only accepts an 11-digit
Chinese mobile number and rejects my French number (+33 7 82 43 71 59) with
"Enter a valid 11-digit phone number" — although the number is correct.

This looks like the same front-end regex issue reported for other overseas numbers
(e.g. gitee.com/oschina/git-osc/issues/IKACOM for a Turkish number).

Could you please:
1) bind my French mobile number manually to my account (if possible), or
2) tell me the recommended procedure for overseas developers who need to import a
   public repository (the import is blocked until the phone is bound).

I am ready to provide any verification you need. Thank you very much for your help.

Best regards,
Thomas Jing
thomas-jing-embed (Gitee) / thomas-jing-embed (GitHub)

(P.S. — 谢谢你们维护 Gitee 和开源中国！Jing-Embed 是一个面向 DeepSeek/MCP 开发者的开源本地
嵌入服务器，我们非常希望把中文文档和代码带到 Gitee，让中国的开发者可以直接使用。
[Note: this Chinese sentence was translated with AI assistance — if anything reads oddly,
please treat the English above as the reference. 谢谢！])
```

## Notes

- Le numéro est déjà correct au format international (33 + numéro sans le 0) — l'erreur
  « 11-digit » vient du formulaire qui n'accepte que le format chinois.
- Si le mail ne suffit pas : ouvrir une issue sur `https://gitee.com/oschina/git-osc/issues/new`
  avec le même texte (les issues du projet git-osc servent de feedback officiel).
- **En attendant :** le lancement 2026-12-14 ne dépend pas de Gitee (GitHub Releases est en
  ligne ; Gitee = bonus pour la Chine). Le repo Gitee sera créé dès que le compte sera vérifié.
