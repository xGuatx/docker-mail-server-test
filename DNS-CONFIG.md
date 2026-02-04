# Configuration DNS pour mail.xguat.com

## ⚠️ IMPORTANT
Avant de démarrer le serveur mail, configurez ces enregistrements DNS dans votre panel Cloudflare.

---

## 📋 Étape 1 : Enregistrements de base (OBLIGATOIRES)

### 1. Enregistrement A - Pointer mail.xguat.com vers votre serveur
```
Type:     A
Nom:      mail
Contenu:  [VOTRE_IP_SERVEUR]
Proxy:    ❌ Désactivé (cliquez sur le nuage gris)
TTL:      Auto
```

**⚠️ IMPORTANT**: Le proxy Cloudflare (nuage orange) doit être **DÉSACTIVÉ** pour le serveur mail !

### 2. Enregistrement MX - Recevoir les emails
```
Type:     MX
Nom:      @  (ou xguat.com)
Serveur:  mail.xguat.com
Priorité: 10
TTL:      Auto
```

---

## 📋 Étape 2 : SPF - Autoriser l'envoi d'emails (FORTEMENT RECOMMANDÉ)

```
Type:     TXT
Nom:      @  (ou xguat.com)
Contenu:  v=spf1 mx a:mail.xguat.com ~all
TTL:      Auto
```

**Explication**:
- `v=spf1` : Version SPF
- `mx` : Autorise les serveurs listés dans les MX
- `a:mail.xguat.com` : Autorise l'IP de mail.xguat.com
- `~all` : Mode "soft fail" (rejet doux des autres serveurs)

---

## 📋 Étape 3 : DKIM - Signature cryptographique (FORTEMENT RECOMMANDÉ)

⚠️ **À faire APRÈS le premier démarrage du serveur**

1. Démarrez le serveur mail
2. Attendez 5 minutes
3. Récupérez la clé DKIM :
   ```bash
   cd ~/testMail
   ./scripts/get-dkim.sh
   ```

4. Ajoutez l'enregistrement DNS :
   ```
   Type:     TXT
   Nom:      mail._domainkey
   Contenu:  [COPIER LA VALEUR AFFICHÉE PAR get-dkim.sh]
   TTL:      Auto
   ```

---

## 📋 Étape 4 : DMARC - Politique anti-spam (RECOMMANDÉ)

```
Type:     TXT
Nom:      _dmarc
Contenu:  v=DMARC1; p=quarantine; rua=mailto:admin@xguat.com; pct=100; adkim=s; aspf=s
TTL:      Auto
```

**Explication**:
- `p=quarantine` : Mettre en quarantaine les emails suspects
- `rua=mailto:admin@xguat.com` : Envoyer les rapports à admin
- `pct=100` : Appliquer la politique à 100% des emails
- `adkim=s` : DKIM strict
- `aspf=s` : SPF strict

---

## 📋 Étape 5 : Reverse DNS / PTR (IMPORTANT pour éviter le spam)

⚠️ **Se configure chez votre HÉBERGEUR, PAS dans Cloudflare**

Le PTR doit faire correspondre votre IP au nom mail.xguat.com

**Comment configurer** :
- Si serveur dédié : Panel de votre hébergeur (OVH, AWS, etc.)
- Si VPS : Idem
- Si connexion résidentielle : Impossible (contactez votre FAI)

**Vérification** :
```bash
dig -x VOTRE_IP_SERVEUR
# Doit retourner : mail.xguat.com
```

---

## ✅ Checklist de configuration

- [ ] Enregistrement A pour mail.xguat.com (proxy désactivé)
- [ ] Enregistrement MX pour xguat.com
- [ ] Enregistrement TXT SPF pour xguat.com
- [ ] Démarrer le serveur mail
- [ ] Récupérer et ajouter la clé DKIM
- [ ] Enregistrement TXT DMARC
- [ ] Configurer le PTR chez l'hébergeur

---

## 🧪 Vérification des DNS

Une fois configuré, vérifiez que tout fonctionne :

```bash
# Vérifier A record
dig mail.xguat.com A

# Vérifier MX record
dig xguat.com MX

# Vérifier SPF
dig xguat.com TXT

# Vérifier DKIM (après config)
dig mail._domainkey.xguat.com TXT

# Vérifier DMARC
dig _dmarc.xguat.com TXT

# Vérifier PTR (reverse DNS)
dig -x VOTRE_IP_SERVEUR
```

---

## 🌐 Où configurer dans Cloudflare ?

1. Connectez-vous à https://dash.cloudflare.com
2. Sélectionnez votre domaine **xguat.com**
3. Allez dans **DNS** > **Records**
4. Cliquez sur **Add record** pour chaque enregistrement
5. **IMPORTANT**: Pour l'enregistrement A de mail.xguat.com, désactivez le proxy (nuage gris)

---

## 📚 Ressources

- Test SPF/DKIM/DMARC : https://mxtoolbox.com/
- Test deliverability : https://www.mail-tester.com/
- Vérification DNS : https://dnschecker.org/

---

**Note**: La propagation DNS peut prendre de 5 minutes à 48 heures selon les serveurs DNS.
