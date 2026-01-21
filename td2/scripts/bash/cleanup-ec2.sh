#!/usr/bin/env bash
# Ceci est un script généré par ChatGPT
set -euo pipefail

export AWS_DEFAULT_REGION="us-east-2"
GROUP_NAME="sample-app"

echo "========================================="
echo "Nettoyage des ressources EC2"
echo "========================================="

# 1. Récupérer toutes les instances avec le tag sample-app
echo ""
echo "1. Recherche des instances avec le tag Name=$GROUP_NAME..."
instance_ids=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=$GROUP_NAME" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query 'Reservations[*].Instances[*].InstanceId' \
    --output text)

if [ -n "$instance_ids" ]; then
    echo "   Instances trouvées : $instance_ids"
    
    # 2. Terminer les instances
    echo ""
    echo "2. Terminaison des instances..."
    aws ec2 terminate-instances --instance-ids $instance_ids > /dev/null
    echo "   Commande de terminaison envoyée."
    
    # 3. Attendre que les instances soient complètement terminées
    echo ""
    echo "3. Attente de la terminaison complète des instances..."
    echo "   (Cela peut prendre 1-2 minutes...)"
    aws ec2 wait instance-terminated --instance-ids $instance_ids
    echo "   ✓ Toutes les instances sont terminées."
else
    echo "   Aucune instance active trouvée."
fi

# 4. Supprimer le(s) Security Group(s)
echo ""
echo "4. Suppression du/des Security Group(s) $GROUP_NAME..."
sleep 3  # Petit délai de sécurité pour s'assurer que tout est libéré

# Récupérer tous les Security Groups avec le nom "sample-app"
sg_ids=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=$GROUP_NAME" \
    --query 'SecurityGroups[*].GroupId' \
    --output text 2>/dev/null || echo "")

if [ -n "$sg_ids" ]; then
    for sg_id in $sg_ids; do
        echo "   Suppression du Security Group $sg_id..."
        aws ec2 delete-security-group --group-id "$sg_id" 2>/dev/null || echo "   Erreur lors de la suppression de $sg_id (peut-être déjà supprimé)"
    done
    echo "   ✓ Security Group(s) supprimé(s)."
else
    echo "   Aucun Security Group trouvé avec le nom $GROUP_NAME."
fi

echo ""
echo "========================================="
echo "Nettoyage terminé avec succès !"
echo "========================================="
