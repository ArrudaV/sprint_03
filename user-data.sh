#!/bin/bash

# Script de inicialização da instância EC2
# Este script é executado automaticamente quando a instância é criada

# Log de inicialização
echo "Starting EC2 initialization at $(date)" >> /var/log/dgia-init.log

# Atualizar sistema
yum update -y
echo "System updated at $(date)" >> /var/log/dgia-init.log

# Instalar Docker
yum install -y docker
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user
echo "Docker installed and started at $(date)" >> /var/log/dgia-init.log

# Instalar Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
echo "Docker Compose installed at $(date)" >> /var/log/dgia-init.log

# Criar diretório da aplicação
mkdir -p /home/ec2-user/dgia
cd /home/ec2-user/dgia

# Configurar permissões
chown -R ec2-user:ec2-user /home/ec2-user/dgia

# Instalar ferramentas úteis
yum install -y htop tree

# Configurar firewall (se necessário)
# firewall-cmd --permanent --add-port=3000/tcp
# firewall-cmd --reload

# Verificar instalação
docker --version >> /var/log/dgia-init.log
docker-compose --version >> /var/log/dgia-init.log

# Log de inicialização
echo "EC2 instance initialized successfully at $(date)" >> /var/log/dgia-init.log

