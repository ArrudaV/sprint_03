# Script para corrigir instalação do Docker na instância EC2
# Use este script se o Docker não foi instalado automaticamente

param(
    [Parameter(Mandatory=$false)]
    [string]$PublicIp,
    
    [Parameter(Mandatory=$false)]
    [string]$KeyPath = "$env:USERPROFILE\.ssh\dgia-key.pem",
    
    [switch]$Help
)

if ($Help) {
    Write-Host "Script para corrigir instalacao do Docker na instancia EC2" -ForegroundColor Green
    Write-Host "Uso: .\fix-docker.ps1 -PublicIp SEU_IP" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Exemplo:" -ForegroundColor Cyan
    Write-Host ".\fix-docker.ps1 -PublicIp 98.88.37.223" -ForegroundColor White
    Write-Host ""
    Write-Host "Ou via npm:" -ForegroundColor Cyan
    Write-Host "npm run fix:docker -- -PublicIp 98.88.37.223" -ForegroundColor White
    exit 0
}

# Verificar se PublicIp foi fornecido
if (-not $PublicIp) {
    Write-Error "PublicIp e obrigatorio. Use -Help para ver a ajuda."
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

# Verificar se a chave SSH existe
if (-not (Test-Path $KeyPath)) {
    Write-Error "Chave SSH nao encontrada em: $KeyPath"
}

Write-Log "Corrigindo instalacao do Docker na instancia $PublicIp..."

# Script para instalar Docker via SSH
$installScript = @"
# Atualizar sistema
echo "Atualizando sistema..."
sudo yum update -y

# Instalar Docker
echo "Instalando Docker..."
sudo yum install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Instalar Docker Compose
echo "Instalando Docker Compose..."
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verificar instalação
echo "Verificando instalação..."
docker --version
docker-compose --version

# Reiniciar para aplicar mudanças de grupo
echo "Reiniciando para aplicar mudanças..."
sudo reboot
"@

# Executar script de instalação
Write-Log "Executando instalacao do Docker..."
ssh -i $KeyPath -o StrictHostKeyChecking=no "ec2-user@$PublicIp" $installScript

Write-Log "Docker instalado com sucesso!"
Write-Log "Aguardando reinicializacao da instancia..."

# Aguardar reinicializacao
Start-Sleep -Seconds 60

# Verificar se a instancia esta rodando
Write-Log "Verificando status da instancia..."
$maxAttempts = 30
$attempt = 1

while ($attempt -le $maxAttempts) {
    try {
        $response = ssh -i $KeyPath -o StrictHostKeyChecking=no -o ConnectTimeout=10 "ec2-user@$PublicIp" "echo 'SSH OK'"
        if ($response -eq "SSH OK") {
            Write-Log "Instancia reiniciada e acessivel via SSH"
            break
        }
    }
    catch {
        # Continuar tentando
    }
    
    Write-Warning "Tentativa $attempt/$maxAttempts - Aguardando SSH..."
    Start-Sleep -Seconds 10
    $attempt++
}

if ($attempt -gt $maxAttempts) {
    Write-Error "Instancia nao respondeu apos $maxAttempts tentativas"
}

# Verificar se Docker esta funcionando
Write-Log "Verificando se Docker esta funcionando..."
$dockerCheck = ssh -i $KeyPath -o StrictHostKeyChecking=no "ec2-user@$PublicIp" @"
docker --version
docker-compose --version
docker ps
"@

Write-Log "Docker esta funcionando!"
Write-Log "Agora voce pode executar o deploy novamente:"
Write-Log "npm run deploy:aws"
