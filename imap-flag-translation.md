Titre : Traduction des flags Apple Mail ($MailFlagBit*) → tags Thunderbird
Date  : 2025-11-17
Auteur: Expert (mémo technique)

Résumé rapide
- Objectif : garantir que les couleurs/drapeaux multi‑bits utilisés par Apple Mail (p.ex. `$MailFlagBit0/$MailFlagBit1/$MailFlagBit2`) soient traduits en keywords IMAP lisibles par Thunderbird (p.ex. `tb/blue`) pour que tous les utilisateurs voient un marquage partagé côté serveur.
- Contraintes : Apple Mail stocke les couleurs en bits propriétaires ; Thunderbird utilise des keywords IMAP. Une correspondance côté serveur peut être réalisée, mais Mail.app n'affichera pas forcément les mots‑clé arbitraires comme ses couleurs natives.

Contexte technique
- Apple Mail : emploie 3 bits de drapeau (souvent exposés comme keywords `$MailFlagBit0`, `$MailFlagBit1`, `$MailFlagBit2`) pour créer 7 couleurs possibles. Sur un client non‑Apple, ces flags apparaîtront comme un simple `\Flagged`.
- Thunderbird : supporte les tags via IMAP keywords (p.ex. `\$Label1` ou `tb/blue`) et les affiche comme étiquettes/étoiles. Thunderbird écrit et lit ces keywords sur le serveur si celui‑ci les accepte.
- Dovecot / Mailcow : côté serveur, les flags/keywords sont stockés et peuvent être manipulés via Sieve (pigeonhole) à la livraison ou via outils d'administration (`doveadm`) en post‑traitement.

Stratégies possibles
1) Sieve (runtime à la livraison) — idéal si les extensions nécessaires existent
   - Vérifier la présence des extensions Sieve (p.ex. `imap4flags`, `imapflags`, `variables`) dans Pigeonhole.
   - Avantage : action immédiate à la livraison, pas de latence, pas de cron.
   - Limite : dépend des tests/accès aux keywords propriétaires `$MailFlagBit*` depuis Sieve.

2) Script périodique (cron) utilisant `doveadm` — robuste et contrôlable
   - Lister les messages contenant les keywords Apple, traduire et ajouter keywords Thunderbird via `doveadm keyword add`.
   - Avantage : fonctionne même si Sieve ne peut pas tester directement certains keywords, et peut traiter l'historique.
   - Limite : latence selon fréquence du cron.

3) Mix : Sieve pour nouveau trafic + script pour rattrapage d'historique

Proposition de mapping (exemple)
- `$MailFlagBit0` → `tb/blue`
- `$MailFlagBit1` → `tb/green`
- `$MailFlagBit2` → `tb/red`
- Combinaisons de bits → keywords multiples ou keyword composite selon préférence (ex : `tb/blue+green` ou `tb/color/3`)

Pseudo‑procédure Sieve (concept — adapter selon extensions)
- Étapes :
  1. require les extensions nécessaires (`imap4flags` ou équivalent).
  2. tester la présence des keywords `$MailFlagBit0..2`.
  3. ajouter les keywords `tb/*` correspondants.
  4. livrer le message.

Pseudo‑exemple (illustratif — vérifier syntaxe/availability)
- Détecter et ajouter keyword correspondant :
  - si `$MailFlagBit0` présent → addflag `tb/blue`
  - si `$MailFlagBit1` présent → addflag `tb/green`
  - si `$MailFlagBit2` présent → addflag `tb/red`

Pseudo‑procédure doveadm (script cron conceptuel)
- Étapes :
  1. Rechercher sur boîtes des messages contenant les keywords Apple :
     - `doveadm search -u user mailbox INBOX KEYWORD "$MailFlagBit0"`
  2. Pour chaque message trouvé, exécuter :
     - `doveadm keyword add -u user tb/blue mailbox INBOX UID <uid>`
  3. Répéter pour chaque bit / mapping.
- Notes : les commandes exactes et options dépendent de la version de Dovecot / doveadm installée.

Points de vérification avant déploiement
1. Vérifier quels keywords sont réellement stockés et visibles côté Dovecot :
   - Tester en marquant un message via Mail.app et lire les keywords via `doveadm fetch` / `doveadm search`.
2. Vérifier les extensions Sieve disponibles dans la stack Mailcow (pigeonhole) :
   - Si `imap4flags` ou `imapflags` est disponible, Sieve est la solution la plus propre.
3. Définir convention de keywords (nommage) et documenter (ex. `tb/<color>`).
4. Prévoir rollback / idempotence (ne pas dupliquer keywords, prévoir suppression si l'utilisateur retire le flag).
5. Tester d'abord sur un compte de test avant de déployer en production.

Limitations UX
- Thunderbird verra les keywords et pourra les afficher comme tags.
- Mail.app ne convertira pas automatiquement les keywords `tb/*` en couleurs Apple. Si un utilisateur change la couleur dans Mail.app, il modifie les `$MailFlagBit*` — il faut alors que notre mécanisme inverse (Sieve ou script) traduise ces bits en keywords Thunderbird pour propager le changement.
- Synchronisation bidirectionnelle : prévoir traduction dans les deux sens si nécessaire (Apple → TB et TB → Apple). TB → Apple est plus complexe car Mail.app ne lit pas forcément les keywords arbitraires pour les mapper sur ses couleurs ; il faudrait ajouter `$MailFlagBit*` côté serveur si on veut que Mail.app affiche la couleur définie depuis Thunderbird.

Actions recommandées (concrètes)
1. Je vérifie (ou tu exécutes) : pour un compte test, marquer une adresse dans Mail.app et lister les keywords via `doveadm fetch` / `doveadm search` pour confirmer la présence de `$MailFlagBit*`.
2. Si visible, créer un Sieve minimal de test qui mappe ces bits vers `tb/*` et le déployer pour ce compte.
3. Sinon (bits non testables), écrire un petit script `doveadm` (cron) qui :
   - recherche les messages avec les keywords Apple visibles,
   - ajoute les keywords Thunderbird correspondants,
   - conserve un log pour vérification.
4. Tester la suppression/retrait du flag pour s'assurer que la traduction inverse fonctionne (supprimer keyword TB si Apple retire la couleur).
5. Documenter la convention de mots‑clé pour l'équipe.

Exemple d'items de checklist avant activation
- [ ] Choix du mapping (couleurs → keywords)
- [ ] Validation visibilité `$MailFlagBit*` via `doveadm`
- [ ] Choix de la méthode (Sieve vs cron)
- [ ] Script / règle Sieve prête et testée sur un compte pilote
- [ ] Plan de rollback et monitoring (logs)

Si tu veux, je peux : 
- te fournir le script `doveadm` complet prêt à adapter (nécessite la sortie `doveadm` de test pour affiner la commande),
- ou rédiger le Sieve exact si tu confirmes que `imap4flags`/`imapflags` est actif.

Fin du mémo.

---

Appendix (English): Default label/tag sets and mappings

SOGo default mail labels (IMAP keyword → display name, color)
- $label1 → (“Important”, “#FF0000”)
- $label2 → (“Work”, “#FF9900”)
- $label3 → (“Personal”, “#009900”)
- $label4 → (“To Do”, “#3333FF”)
- $label5 → (“Later”, “#993399”)
- $forwarded → (“Forwarded”, “#B01FE3”)
- $mdnsent → (“Return Receipt Sent”, “#006600”)

Thunderbird default tags (IMAP keyword → display name, typical color)
- $Label1 → “Important” (red)
- $Label2 → “Work” (orange)
- $Label3 → “Personal” (green)
- $Label4 → “To Do” (blue)
- $Label5 → “Later” (purple)
Notes:
- Thunderbird’s “Star” corresponds to the standard IMAP flag \Flagged (not a tag/keyword).
- Thunderbird displays IMAP keywords as Tags when matching tag names are defined in Settings → Tags.

Apple Mail colored flags (displayed color → IMAP representation)
- Display colors: Red, Orange, Yellow, Green, Blue, Purple, Grey.
- IMAP representation: Apple stores colors using proprietary IMAP keywords as bit combinations (e.g., $MailFlagBit0, $MailFlagBit1, $MailFlagBit2). The exact bit-to-color mapping is Apple-internal and may change; non‑Apple clients typically only see a generic \Flagged without color unless a server-side mapping translates these bits into IMAP keywords.

Cross‑client mapping notes
- Server-side plan: map Apple’s $MailFlagBit* → shared IMAP keywords (e.g., tb/blue, tb/green, …) so SOGo and Thunderbird can display consistent tags; optionally implement reverse mapping if Thunderbird/SOGo tags should appear as Apple colored flags.
- SOGo stores tags as IMAP keywords and will surface them to other IMAP clients; define a small common vocabulary and reuse it across clients.