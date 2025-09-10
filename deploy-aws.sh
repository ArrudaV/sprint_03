#!/bin/bash

# Script de Deploy Simples para AWS - DGIA
# Este script automatiza o deploy do projeto na AWS

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para log colorido
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    exit 1
}

info() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

# Verificar se estamos no diretório correto
if [ ! -f "package.json" ]; then
    error "Execute este script no diretório raiz do projeto DGIA"
fi

# Verificar dependências
check_dependencies() {
    log "Verificando dependências..."
    
    if ! command -v docker &> /dev/null; then
        error "Docker não está instalado. Instale o Docker primeiro."
    fi
    
    if ! command -v aws &> /dev/null; then
        error "AWS CLI não está instalado. Instale o AWS CLI primeiro."
    fi
    
    if ! aws sts get-caller-identity &> /dev/null; then
        error "AWS CLI não está configurado. Execute 'aws configure' primeiro."
    fi
    
    log "✓ Todas as dependências estão instaladas"
}

# Configurar variáveis de ambiente
setup_environment() {
    log "Configurando ambiente de produção..."
    
    if [ ! -f ".env" ]; then
        if [ -f "env.production" ]; then
            cp env.production .env
            warn "Arquivo .env criado a partir de env.production"
            warn "IMPORTANTE: Edite o arquivo .env com suas credenciais reais!"
        else
            error "Arquivo env.production não encontrado. Crie um arquivo .env com suas configurações."
        fi
    fi
    
    log "✓ Ambiente configurado"
}

# Build da aplicação
build_app() {
    log "Fazendo build da aplicação..."
    
    # Limpar builds anteriores
    if [ -d "dist" ]; then
        rm -rf dist
    fi
    
    # Instalar dependências
    npm ci
    
    # Build da aplicação
    npm run build
    
    # Gerar cliente Prisma
    npx prisma generate
    
    log "✓ Build da aplicação concluído"
}

# Build da imagem Docker
build_docker() {
    log "Buildando imagem Docker..."
    
    # Build da imagem
    docker build -t dgia-app:latest .
    
    # Verificar se a imagem foi criada
    if [ "$(docker images -q dgia-app:latest)" == "" ]; then
        error "Falha ao criar imagem Docker"
    fi
    
    log "✓ Imagem Docker criada com sucesso"
}

# Criar instância EC2
create_ec2_instance() {
    log "Criando instância EC2..."
    
    # Verificar se já existe uma instância
    EXISTING_INSTANCE=$(aws ec2 describe-instances \
        --filters "Name=tag:Name,Values=dgia-demo" "Name=instance-state-name,Values=running" \
        --query 'Reservations[*].Instances[*].InstanceId' \
        --output text)
    
    if [ ! -z "$EXISTING_INSTANCE" ]; then
        warn "Instância EC2 já existe: $EXISTING_INSTANCE"
        EC2_INSTANCE_ID=$EXISTING_INSTANCE
    else
        # Criar instância EC2
        EC2_INSTANCE_ID=$(aws ec2 run-instances \
            --image-id ami-0c02fb55956c7d316 \
            --count 1 \
            --instance-type t3.micro \
            --key-name dgia-key \
            --security-groups dgia-sg \
            --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=dgia-demo}]' \
            --user-data file://user-data.sh \
            --query 'Instances[0].InstanceId' \
            --output text)
        
        log "✓ Instância EC2 criada: $EC2_INSTANCE_ID"
        
        # Aguardar instância ficar pronta
        log "Aguardando instância ficar pronta..."
        aws ec2 wait instance-running --instance-ids $EC2_INSTANCE_ID
    fi
    
    # Obter IP público
    PUBLIC_IP=$(aws ec2 describe-instances \
        --instance-ids $EC2_INSTANCE_ID \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text)
    
    log "✓ IP público da instância: $PUBLIC_IP"
    echo "EC2_INSTANCE_ID=$EC2_INSTANCE_ID" > .deploy-info
    echo "PUBLIC_IP=$PUBLIC_IP" >> .deploy-info
}

# Criar security group
create_security_group() {
    log "Criando security group..."
    
    # Verificar se já existe
    SG_ID=$(aws ec2 describe-security-groups \
        --group-names dgia-sg \
        --query 'SecurityGroups[0].GroupId' \
        --output text 2>/dev/null || echo "None")
    
    if [ "$SG_ID" == "None" ] || [ "$SG_ID" == "null" ]; then
        # Criar security group
        SG_ID=$(aws ec2 create-security-group \
            --group-name dgia-sg \
            --description "Security group for DGIA demo" \
            --query 'GroupId' \
            --output text)
        
        # Permitir SSH
        aws ec2 authorize-security-group-ingress \
            --group-id $SG_ID \
            --protocol tcp \
            --port 22 \
            --cidr 0.0.0.0/0
        
        # Permitir HTTP
        aws ec2 authorize-security-group-ingress \
            --group-id $SG_ID \
            --protocol tcp \
            --port 80 \
            --cidr 0.0.0.0/0
        
        # Permitir HTTPS
        aws ec2 authorize-security-group-ingress \
            --group-id $SG_ID \
            --protocol tcp \
            --port 443 \
            --cidr 0.0.0.0/0
        
        # Permitir porta da aplicação
        aws ec2 authorize-security-group-ingress \
            --group-id $SG_ID \
            --protocol tcp \
            --port 3000 \
            --cidr 0.0.0.0/0
        
        log "✓ Security group criado: $SG_ID"
    else
        log "✓ Security group já existe: $SG_ID"
    fi
}

# Deploy para EC2
deploy_to_ec2() {
    log "Fazendo deploy para EC2..."
    
    # Carregar informações do deploy
    source .deploy-info
    
    # Criar arquivo de configuração temporário
    cat > docker-compose.temp.yml << EOF
version: '3.8'

services:
  app:
    image: dgia-app:latest
    container_name: dgia-app
    restart: unless-stopped
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
      - DATABASE_URL=\${DATABASE_URL}
      - JWT_SECRET=\${JWT_SECRET}
      - FILE_ENCRYPTION_PASSWORD=\${FILE_ENCRYPTION_PASSWORD}
      - PORT=3000
    volumes:
      - ./uploads:/app/uploads
    networks:
      - dgia-network
    depends_on:
      - db

  db:
    image: mysql:8.0
    container_name: dgia-mysql
    restart: unless-stopped
    environment:
      - MYSQL_ROOT_PASSWORD=\${DB_ROOT_PASSWORD}
      - MYSQL_DATABASE=\${DB_NAME}
      - MYSQL_USER=\${DB_USER}
      - MYSQL_PASSWORD=\${DB_PASSWORD}
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
    networks:
      - dgia-network

volumes:
  mysql_data:
    driver: local

networks:
  dgia-network:
    driver: bridge
EOF
    
    # Aguardar instância ficar pronta para SSH
    log "Aguardando instância ficar pronta para SSH..."
    sleep 60
    
    # Copiar arquivos para EC2
    scp -i ~/.ssh/dgia-key.pem -o StrictHostKeyChecking=no docker-compose.temp.yml ec2-user@$PUBLIC_IP:/home/ec2-user/docker-compose.yml
    scp -i ~/.ssh/dgia-key.pem -o StrictHostKeyChecking=no .env ec2-user@$PUBLIC_IP:/home/ec2-user/.env
    
    # Executar deploy no EC2
    ssh -i ~/.ssh/dgia-key.pem -o StrictHostKeyChecking=no ec2-user@$PUBLIC_IP << 'EOF'
        # Parar containers existentes
        docker-compose down || true
        
        # Remover imagem antiga
        docker rmi dgia-app:latest || true
        
        # Iniciar nova versão
        docker-compose up -d
        
        # Verificar status
        docker-compose ps
        
        # Verificar logs
        docker-compose logs --tail=20
EOF
    
    # Limpar arquivo temporário
    rm docker-compose.temp.yml
    
    log "✓ Deploy para EC2 concluído"
}

# Verificar status da aplicação
health_check() {
    log "Verificando saúde da aplicação..."
    
    source .deploy-info
    
    # Aguardar aplicação ficar disponível
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "http://$PUBLIC_IP:3000/health" > /dev/null; then
            log "✓ Aplicação está respondendo em http://$PUBLIC_IP:3000"
            return 0
        fi
        
        warn "Tentativa $attempt/$max_attempts - Aplicação ainda não está respondendo"
        sleep 10
        ((attempt++))
    done
    
    error "Aplicação não respondeu após $max_attempts tentativas"
}

# Função principal
main() {
    log "🚀 Iniciando deploy da aplicação DGIA na AWS..."
    
    # Verificar dependências
    check_dependencies
    
    # Configurar ambiente
    setup_environment
    
    # Build da aplicação
    build_app
    
    # Build da imagem Docker
    build_docker
    
    # Criar security group
    create_security_group
    
    # Criar instância EC2
    create_ec2_instance
    
    # Deploy para EC2
    deploy_to_ec2
    
    # Health check
    health_check
    
    log "✅ Deploy concluído com sucesso!"
    
    # Mostrar informações úteis
    source .deploy-info
    info "🌐 Aplicação disponível em: http://$PUBLIC_IP:3000"
    info "🖥️  EC2 Instance ID: $EC2_INSTANCE_ID"
    info "🔑 Para acessar via SSH: ssh -i ~/.ssh/dgia-key.pem ec2-user@$PUBLIC_IP"
    
    warn "⚠️  Lembre-se de:"
    warn "   1. Configurar suas credenciais no arquivo .env"
    warn "   2. Criar uma chave SSH (dgia-key.pem) na AWS"
    warn "   3. Configurar um domínio se necessário"
}

# Executar função principal
main "$@"

