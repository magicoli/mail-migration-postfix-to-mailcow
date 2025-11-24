#!/bin/bash
# Script to check SSL certificate generation status

set -euo pipefail

cd /opt/mailcow-dockerized

echo "=== Vérification de l'état des certificats SSL ==="
echo ""

# Count domains in Mailcow
TOTAL_DOMAINS=$(docker-compose exec -T mysql-mailcow mysql -u mailcow -p$(grep DBPASS= mailcow.conf | cut -d= -f2) mailcow -e "SELECT COUNT(*) FROM domain;" 2>/dev/null | tail -1)

# Count generated certificates
GENERATED_CERTS=$(docker-compose exec -T acme-mailcow sh -c 'ls -1 /var/lib/acme/ | grep "^mail\."' 2>/dev/null | wc -l)

echo "Domaines dans Mailcow: $TOTAL_DOMAINS"
echo "Certificats générés: $GENERATED_CERTS"
echo ""

if [ "$GENERATED_CERTS" -lt "$TOTAL_DOMAINS" ]; then
    echo "⏳ Génération en cours... ($GENERATED_CERTS/$TOTAL_DOMAINS)"
    echo ""
    echo "Certificats générés:"
    docker-compose exec -T acme-mailcow sh -c 'ls -1 /var/lib/acme/ | grep "^mail\." | sed "s/^mail\./  ✓ /"'
    echo ""
    echo "💡 Le processus continue en arrière-plan. Réexécutez ce script dans quelques minutes."
else
    echo "✅ Tous les certificats ont été générés!"
    echo ""
fi

# Check specific domain if provided
if [ $# -ge 1 ]; then
    DOMAIN=$1
    echo ""
    echo "=== Vérification pour $DOMAIN ==="

    if docker-compose exec -T acme-mailcow sh -c "test -d /var/lib/acme/mail.$DOMAIN" 2>/dev/null; then
        echo "✅ Certificat trouvé pour mail.$DOMAIN"

        # Test HTTPS connection
        echo ""
        echo "Test de connexion HTTPS..."
        if curl -sI "https://mail.$DOMAIN" 2>/dev/null | head -1 | grep -q "200\|301\|302"; then
            echo "✅ Connexion HTTPS réussie!"

            # Show certificate details
            echo ""
            echo "Détails du certificat:"
            openssl s_client -connect "mail.$DOMAIN:443" -servername "mail.$DOMAIN" </dev/null 2>/dev/null | \
                openssl x509 -noout -text | \
                grep -A2 "Subject Alternative Name" || echo "❌ Impossible de récupérer les SANs"
        else
            echo "⚠️  Certificat généré mais la connexion HTTPS échoue encore"
            echo "   Le conteneur Nginx doit peut-être être rechargé"
            echo "   Commande: cd /opt/mailcow-dockerized && docker-compose restart nginx-mailcow"
        fi
    else
        echo "⏳ Certificat pas encore généré pour mail.$DOMAIN"
        echo "   Position approximative dans la file: $(docker-compose exec -T mysql-mailcow mysql -u mailcow -p$(grep DBPASS= mailcow.conf | cut -d= -f2) mailcow -e "SELECT domain FROM domain ORDER BY domain;" 2>/dev/null | grep -n "^$DOMAIN$" | cut -d: -f1) / $TOTAL_DOMAINS"
    fi
fi

echo ""
