# Script de Deploy Simples para AWS - DGIA (PowerShell)
# Este script automatiza o deploy do projeto na AWS

param(
    [switch]$Help
)

if ($Help) {
    Write-Host "Script de Deploy para AWS - DGIA" -ForegroundColor Green
    Write-Host "Uso: .\deploy-aws.ps1" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Pre-requisitos:" -ForegroundColor Cyan
    Write-Host "1. Docker instalado" -ForegroundColor White
    Write-Host "2. AWS CLI instalado e configurado" -ForegroundColor White
    Write-Host "3. Chave SSH criada na AWS (dgia-key.pem)" -ForegroundColor White
    Write-Host "4. Arquivo .env configurado" -ForegroundColor White
    exit 0
}

# Função para log colorido
function Write-Log {
    param([string]$Message, [string]$Color = "Green")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] $Message" -ForegroundColor $Color
}

function Write-Warning {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] WARNING: $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] ERROR: $Message" -ForegroundColor Red
    exit 1
}

# Verificar se estamos no diretório correto
if (-not (Test-Path "package.json")) {
    Write-Error "Execute este script no diretório raiz do projeto DGIA"
}

# Verificar dependências
function Test-Dependencies {
    Write-Log "Verificando dependências..."
    
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Error "Docker não está instalado. Instale o Docker primeiro."
    }
    
    if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
        Write-Error "AWS CLI não está instalado. Instale o AWS CLI primeiro."
    }
    
    try {
        aws sts get-caller-identity | Out-Null
    }
    catch {
        Write-Error "AWS CLI não está configurado. Execute 'aws configure' primeiro."
    }
    
    Write-Log "Todas as dependências estão instaladas"
}

# Configurar variáveis de ambiente
function Setup-Environment {
    Write-Log "Configurando ambiente de produção..."
    
    if (-not (Test-Path ".env")) {
        if (Test-Path "env.production") {
            Copy-Item "env.production" ".env"
            Write-Warning "Arquivo .env criado a partir de env.production"
            Write-Warning "IMPORTANTE: Edite o arquivo .env com suas credenciais reais!"
        }
        else {
            Write-Error "Arquivo env.production não encontrado. Crie um arquivo .env com suas configurações."
        }
    }
    
    Write-Log "Ambiente configurado"
}

# Build da aplicação
function Build-App {
    Write-Log "Fazendo build da aplicação..."
    
    # Limpar builds anteriores
    if (Test-Path "dist") {
        Remove-Item -Recurse -Force "dist"
    }
    
    # Instalar dependências
    npm ci
    
    # Build da aplicação
    npm run build
    
    # Gerar cliente Prisma
    npx prisma generate
    
    Write-Log "Build da aplicação concluído"
}

# Build da imagem Docker
function Build-Docker {
    Write-Log "Buildando imagem Docker..."
    
    # Build da imagem
    docker build -t dgia-app:latest .
    
    # Verificar se a imagem foi criada
    $imageExists = docker images -q dgia-app:latest
    if (-not $imageExists) {
        Write-Error "Falha ao criar imagem Docker"
    }
    
    Write-Log "Imagem Docker criada com sucesso"
}

# Criar security group
function New-SecurityGroup {
    Write-Log "Criando security group..."
    
    # Verificar se já existe
    try {
        $sgId = aws ec2 describe-security-groups --group-names dgia-sg --query 'SecurityGroups[0].GroupId' --output text 2>$null
        if ($sgId -and $sgId -ne "None") {
            Write-Log "Security group já existe: $sgId"
            return $sgId
        }
    }
    catch {
        # Security group não existe, vamos criar
    }
    
    # Criar security group
    $sgId = aws ec2 create-security-group --group-name dgia-sg --description "Security group for DGIA demo" --query 'GroupId' --output text
    
    # Permitir SSH
    aws ec2 authorize-security-group-ingress --group-id $sgId --protocol tcp --port 22 --cidr 0.0.0.0/0
    
    # Permitir HTTP
    aws ec2 authorize-security-group-ingress --group-id $sgId --protocol tcp --port 80 --cidr 0.0.0.0/0
    
    # Permitir HTTPS
    aws ec2 authorize-security-group-ingress --group-id $sgId --protocol tcp --port 443 --cidr 0.0.0.0/0
    
    # Permitir porta da aplicação
    aws ec2 authorize-security-group-ingress --group-id $sgId --protocol tcp --port 3000 --cidr 0.0.0.0/0
    
    Write-Log "Security group criado: $sgId"
    return $sgId
}

# Criar instância EC2
function New-EC2Instance {
    Write-Log "Criando instância EC2..."
    
    # Verificar se já existe uma instância
    $existingInstance = aws ec2 describe-instances --filters "Name=tag:Name,Values=dgia-demo" "Name=instance-state-name,Values=running" --query 'Reservations[*].Instances[*].InstanceId' --output text
    
    if ($existingInstance) {
        Write-Warning "Instância EC2 já existe: $existingInstance"
        $ec2InstanceId = $existingInstance
    }
    else {
        # Criar instância EC2
        $ec2InstanceId = aws ec2 run-instances --image-id ami-0c02fb55956c7d316 --count 1 --instance-type t3.micro --key-name dgia-key --security-groups dgia-sg --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=dgia-demo}]' --user-data file://user-data.sh --query 'Instances[0].InstanceId' --output text
        
        Write-Log "Instância EC2 criada: $ec2InstanceId"
        
        # Aguardar instância ficar pronta
        Write-Log "Aguardando instância ficar pronta..."
        aws ec2 wait instance-running --instance-ids $ec2InstanceId
    }
    
    # Obter IP público
    $publicIp = aws ec2 describe-instances --instance-ids $ec2InstanceId --query 'Reservations[0].Instances[0].PublicIpAddress' --output text
    
    Write-Log "IP público da instância: $publicIp"
    
    # Salvar informações
    @"
EC2_INSTANCE_ID=$ec2InstanceId
PUBLIC_IP=$publicIp
"@ | Out-File -FilePath ".deploy-info" -Encoding UTF8
    
    return @{
        InstanceId = $ec2InstanceId
        PublicIp = $publicIp
    }
}

# Deploy para EC2
function Deploy-ToEC2 {
    param($InstanceInfo)
    
    Write-Log "Fazendo deploy para EC2..."
    
    # Criar arquivo de configuração temporário
    $dockerComposeContent = @"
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
      - DATABASE_URL=`${DATABASE_URL}
      - JWT_SECRET=`${JWT_SECRET}
      - FILE_ENCRYPTION_PASSWORD=`${FILE_ENCRYPTION_PASSWORD}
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
      - MYSQL_ROOT_PASSWORD=`${DB_ROOT_PASSWORD}
      - MYSQL_DATABASE=`${DB_NAME}
      - MYSQL_USER=`${DB_USER}
      - MYSQL_PASSWORD=`${DB_PASSWORD}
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
"@
    
    $dockerComposeContent | Out-File -FilePath "docker-compose.temp.yml" -Encoding UTF8
    
    # Aguardar instância ficar pronta para SSH
    Write-Log "Aguardando instância ficar pronta para SSH..."
    Start-Sleep -Seconds 120
    
    # Copiar arquivos para EC2
    scp -i "$env:USERPROFILE\.ssh\dgia-key.pem" -o StrictHostKeyChecking=no "docker-compose.temp.yml" "ec2-user@$($InstanceInfo.PublicIp):/home/ec2-user/docker-compose.yml"
    scp -i "$env:USERPROFILE\.ssh\dgia-key.pem" -o StrictHostKeyChecking=no ".env" "ec2-user@$($InstanceInfo.PublicIp):/home/ec2-user/.env"
    
    # Executar deploy no EC2
    $sshCommand = @"
# Verificar se Docker está instalado
echo "Verificando Docker..."
docker --version
docker-compose --version

# Se Docker não estiver instalado, instalar
if ! command -v docker &> /dev/null; then
    echo "Instalando Docker..."
    sudo yum update -y
    sudo yum install -y docker
    sudo systemctl start docker
    sudo systemctl enable docker
    sudo usermod -a -G docker ec2-user
fi

# Se Docker Compose não estiver instalado, instalar
if ! command -v docker-compose &> /dev/null; then
    echo "Instalando Docker Compose..."
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
fi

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
"@
    
    ssh -i "$env:USERPROFILE\.ssh\dgia-key.pem" -o StrictHostKeyChecking=no "ec2-user@$($InstanceInfo.PublicIp)" $sshCommand
    
    # Limpar arquivo temporário
    Remove-Item "docker-compose.temp.yml"
    
    Write-Log "Deploy para EC2 concluído"
}

# Verificar status da aplicação
function Test-Health {
    param($PublicIp)
    
    Write-Log "Verificando saúde da aplicação..."
    
    $maxAttempts = 30
    $attempt = 1
    
    while ($attempt -le $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri "http://$PublicIp:3000/health" -TimeoutSec 5 -UseBasicParsing
            if ($response.StatusCode -eq 200) {
                Write-Log "Aplicação está respondendo em http://$PublicIp:3000"
                return
            }
        }
        catch {
            # Continuar tentando
        }
        
        Write-Warning "Tentativa $attempt/$maxAttempts - Aplicação ainda não está respondendo"
        Start-Sleep -Seconds 10
        $attempt++
    }
    
    Write-Error "Aplicação não respondeu após $maxAttempts tentativas"
}

# Função principal
function Main {
    Write-Log "Iniciando deploy da aplicação DGIA na AWS..." "Cyan"
    
    # Verificar dependências
    Test-Dependencies
    
    # Configurar ambiente
    Setup-Environment
    
    # Build da aplicação
    Build-App
    
    # Build da imagem Docker
    Build-Docker
    
    # Criar security group
    New-SecurityGroup | Out-Null
    
    # Criar instância EC2
    $instanceInfo = New-EC2Instance
    
    # Deploy para EC2
    Deploy-ToEC2 -InstanceInfo $instanceInfo
    
    # Health check
    Test-Health -PublicIp $instanceInfo.PublicIp
    
    Write-Log "Deploy concluído com sucesso!" "Green"
    
    # Mostrar informações úteis
    Write-Host ""
    Write-Host "Aplicação disponível em: http://$($instanceInfo.PublicIp):3000" -ForegroundColor Cyan
    Write-Host "EC2 Instance ID: $($instanceInfo.InstanceId)" -ForegroundColor Yellow
    Write-Host "Para acessar via SSH: ssh -i ~/.ssh/dgia-key.pem ec2-user@$($instanceInfo.PublicIp)" -ForegroundColor Magenta
    
    Write-Host ""
    Write-Warning "Lembre-se de:"
    Write-Warning "   1. Configurar suas credenciais no arquivo .env"
    Write-Warning "   2. Criar uma chave SSH (dgia-key.pem) na AWS"
    Write-Warning "   3. Configurar um domínio se necessário"
}

# Executar função principal
Main