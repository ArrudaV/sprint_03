# 🛠️ Troubleshooting - Deploy AWS

## ❌ Problema: Docker não encontrado

### **Sintomas:**
```
-bash: line 2: docker-compose: command not found
-bash: line 5: docker: command not found
```

### **Causa:**
O script `user-data.sh` não foi executado corretamente ou o Docker não foi instalado na instância EC2.

### **Solução 1: Script de Correção Automática**
```bash
# Usar o script de correção
npm run fix:docker -- -PublicIp SEU_IP_AQUI

# Exemplo:
npm run fix:docker -- -PublicIp 98.88.37.223
```

### **Solução 2: Correção Manual via SSH**
```bash
# Acessar a instância via SSH
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP

# Instalar Docker manualmente
sudo yum update -y
sudo yum install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verificar instalação
docker --version
docker-compose --version

# Reiniciar para aplicar mudanças
sudo reboot
```

## ❌ Problema: Instância não responde

### **Sintomas:**
```
ssh: connect to host SEU_IP port 22: Connection timed out
```

### **Causa:**
- Instância ainda não terminou de inicializar
- Security Group não permite SSH
- Instância parada

### **Solução:**
```bash
# Verificar status da instância
aws ec2 describe-instances --instance-ids i-xxxxxxxxx

# Verificar Security Group
aws ec2 describe-security-groups --group-names dgia-sg

# Aguardar mais tempo (até 5 minutos)
# Tentar novamente
```

## ❌ Problema: Aplicação não responde

### **Sintomas:**
```
Aplicação não respondeu após 30 tentativas
```

### **Causa:**
- Containers não iniciaram
- Erro na configuração
- Porta 3000 não acessível

### **Solução:**
```bash
# Acessar via SSH
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP

# Verificar status dos containers
docker-compose ps

# Ver logs da aplicação
docker-compose logs app

# Ver logs do banco
docker-compose logs db

# Reiniciar containers
docker-compose restart
```

## ❌ Problema: Banco de dados não conecta

### **Sintomas:**
```
Error: connect ECONNREFUSED 127.0.0.1:3306
```

### **Causa:**
- Container do MySQL não iniciou
- Credenciais incorretas
- Variáveis de ambiente não configuradas

### **Solução:**
```bash
# Verificar logs do banco
docker-compose logs db

# Verificar variáveis de ambiente
docker-compose exec app env | grep DATABASE

# Verificar se o banco está rodando
docker-compose exec db mysql -u root -p -e "SHOW DATABASES;"

# Reiniciar banco
docker-compose restart db
```

## ❌ Problema: Arquivo .env não encontrado

### **Sintomas:**
```
Arquivo .env não encontrado
```

### **Causa:**
- Arquivo .env não foi copiado para a instância
- Caminho incorreto

### **Solução:**
```bash
# Copiar arquivo .env manualmente
scp -i ~/.ssh/dgia-key.pem .env ec2-user@SEU_IP:/home/ec2-user/.env

# Verificar se foi copiado
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP "ls -la .env"
```

## ❌ Problema: Porta 3000 não acessível

### **Sintomas:**
```
curl: (7) Failed to connect to SEU_IP port 3000: Connection refused
```

### **Causa:**
- Security Group não permite porta 3000
- Aplicação não está rodando
- Firewall bloqueando

### **Solução:**
```bash
# Verificar Security Group
aws ec2 describe-security-groups --group-names dgia-sg

# Adicionar regra se necessário
aws ec2 authorize-security-group-ingress \
    --group-name dgia-sg \
    --protocol tcp \
    --port 3000 \
    --cidr 0.0.0.0/0

# Verificar se aplicação está rodando
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP "docker-compose ps"
```

## ❌ Problema: Erro de permissão SSH

### **Sintomas:**
```
Permission denied (publickey)
```

### **Causa:**
- Chave SSH incorreta
- Permissões incorretas no arquivo .pem
- Usuário incorreto

### **Solução:**
```bash
# Verificar permissões da chave
chmod 600 ~/.ssh/dgia-key.pem

# Verificar se a chave existe
ls -la ~/.ssh/dgia-key.pem

# Tentar com usuário correto
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP
```

## ❌ Problema: Build Docker falha

### **Sintomas:**
```
ERROR: failed to build: failed to solve: failed to compute cache key
```

### **Causa:**
- Dockerfile com erro
- Dependências não encontradas
- Espaço em disco insuficiente

### **Solução:**
```bash
# Verificar Dockerfile
cat Dockerfile

# Limpar cache Docker
docker system prune -a

# Verificar espaço em disco
df -h

# Tentar build local primeiro
docker build -t dgia-app:latest .
```

## 🔧 Comandos Úteis para Debug

### **Verificar Status da Instância**
```bash
# Status da instância
aws ec2 describe-instances --instance-ids i-xxxxxxxxx

# Logs da instância
aws ec2 get-console-output --instance-id i-xxxxxxxxx
```

### **Verificar Containers**
```bash
# Status dos containers
docker-compose ps

# Logs em tempo real
docker-compose logs -f

# Entrar no container
docker-compose exec app bash
```

### **Verificar Rede**
```bash
# Testar conectividade
curl -I http://localhost:3000/health

# Verificar portas abertas
netstat -tlnp

# Testar DNS
nslookup google.com
```

### **Verificar Recursos**
```bash
# Uso de CPU e memória
htop

# Espaço em disco
df -h

# Uso de memória
free -h
```

## 🚨 Solução de Emergência

### **Reset Completo da Instância**
```bash
# Parar instância
aws ec2 stop-instances --instance-ids i-xxxxxxxxx

# Aguardar parar
aws ec2 wait instance-stopped --instance-ids i-xxxxxxxxx

# Iniciar novamente
aws ec2 start-instances --instance-ids i-xxxxxxxxx

# Aguardar iniciar
aws ec2 wait instance-running --instance-ids i-xxxxxxxxx
```

### **Recriar Instância**
```bash
# Terminar instância atual
aws ec2 terminate-instances --instance-ids i-xxxxxxxxx

# Executar deploy novamente
npm run deploy:aws
```

## 📞 Suporte

### **Logs Importantes**
- **Instância**: `/var/log/dgia-init.log`
- **Aplicação**: `docker-compose logs app`
- **Banco**: `docker-compose logs db`
- **Sistema**: `journalctl -u docker`

### **Informações para Suporte**
```bash
# Coletar informações do sistema
uname -a
docker --version
docker-compose --version
df -h
free -h
```

---

**💡 Dica:** Sempre verifique os logs antes de pedir ajuda. Eles contêm informações valiosas sobre o que está acontecendo!
