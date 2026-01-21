#!/usr/bin/env bash
set -e

export AWS_DEFAULT_REGION="us-east-2"
NUM_INSTANCES=3  

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
user_data=$(cat "$SCRIPT_DIR/user-data.sh")

# Create a security group
security_group_id=$(
  aws ec2 create-security-group \
    --group-name "sample-app" \
    --description "Allow HTTP traffic into the sample app" \
    --output text \
    --query GroupId
)

# Allow inbound HTTP traffic
aws ec2 authorize-security-group-ingress \
  --group-id "$security_group_id" \
  --protocol tcp \
  --port 80 \
  --cidr "0.0.0.0/0" \
  > /dev/null

# Launch the EC2 instance
instance_ids=$(
  aws ec2 run-instances \
    --image-id "ami-0900fe555666598a2" \
    --instance-type "t3.micro" \
    --security-group-ids "$security_group_id" \
    --user-data "$user_data" \
    --count "$NUM_INSTANCES" \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=sample-app}]' \
    --output text \
    --query Instances[*].InstanceId
)

# Wait for the instance to be in running state
aws ec2 wait instance-running --instance-ids $instance_ids

# Get the public IP address
public_ips=$(
  aws ec2 describe-instances \
    --instance-ids $instance_ids \
    --output text \
    --query 'Reservations[*].Instances[*].PublicIpAddress'
)

echo "Security Group ID = $security_group_id"
echo "Launched $NUM_INSTANCES instances:"
i=0
for id in $instance_ids; do
    ip=$(echo $public_ips | awk -v n=$i '{print $n+1}')
    echo "Instance ID: $id, Public IP: $ip"
    ((i++))
done
