# 🚀 Deploy Simples para AWS - DGIA

Este guia te ajudará a fazer um deploy simples e rápido do projeto DGIA na AWS para demonstração.

## 📋 Pré-requisitos

### 1. **Conta AWS**
- Conta AWS ativa
- Acesso ao console AWS
- Permissões para criar recursos EC2

### 2. **Ferramentas Locais**
- **Docker** instalado
- **AWS CLI** instalado e configurado
- **Chave SSH** criada na AWS

## 🛠️ Configuração Inicial

### 1. **Instalar AWS CLI**
```bash
# Windows (PowerShell)
winget install Amazon.AWSCLI

# macOS
brew install awscli

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### 2. **Configurar AWS CLI**
```bash
aws configure
```
Digite suas credenciais:
- **AWS Access Key ID**: Sua chave de acesso
- **AWS Secret Access Key**: Sua chave secreta
- **Default region**: `us-east-1` (ou sua região preferida)
- **Default output format**: `json`

### 3. **Criar Chave SSH na AWS**
1. Acesse o console AWS → EC2 → Key Pairs
2. Clique em "Create key pair"
3. Nome: `dgia-key`
4. Tipo: `RSA`
5. Formato: `pem`
6. Baixe o arquivo `dgia-key.pem`
7. Mova para `~/.ssh/` e configure permissões:
```bash
mv dgia-key.pem ~/.ssh/
chmod 600 ~/.ssh/dgia-key.pem
```

## 🚀 Deploy Automatizado

### 1. **Preparar o Projeto**
```bash
# No diretório do projeto
cp env.production .env

# Editar o arquivo .env com suas credenciais
nano .env
```

### 2. **Configurar Variáveis de Ambiente**
Edite o arquivo `.env` com suas credenciais:

```env
# Banco de Dados
DATABASE_URL="mysql://dgia_user:SUA_SENHA_AQUI@db:3306/dgia_db"
DB_ROOT_PASSWORD="SUA_SENHA_ROOT_AQUI"
DB_NAME="dgia_db"
DB_USER="dgia_user"
DB_PASSWORD="SUA_SENHA_AQUI"

# Autenticação
JWT_SECRET="SUA_CHAVE_JWT_SUPER_SECRETA_AQUI"

# Criptografia de Arquivos
FILE_ENCRYPTION_PASSWORD="SUA_SENHA_CRIPTOGRAFIA_AQUI"

# Servidor
NODE_ENV=production
PORT=3000
```

### 3. **Executar Deploy**
```bash
# Tornar o script executável
chmod +x deploy-aws.sh

# Executar deploy
./deploy-aws.sh
```

## 📊 O que o Script Faz

### **1. Verificações**
- ✅ Verifica se Docker está instalado
- ✅ Verifica se AWS CLI está configurado
- ✅ Verifica se está no diretório correto

### **2. Build da Aplicação**
- ✅ Instala dependências
- ✅ Compila TypeScript
- ✅ Gera cliente Prisma
- ✅ Cria imagem Docker

### **3. Infraestrutura AWS**
- ✅ Cria Security Group com regras necessárias
- ✅ Cria instância EC2 (t3.micro)
- ✅ Configura instância com Docker e Docker Compose

### **4. Deploy**
- ✅ Copia arquivos para EC2
- ✅ Inicia containers Docker
- ✅ Verifica se aplicação está funcionando

## 🌐 Acessar a Aplicação

Após o deploy, você receberá:

```
✅ Deploy concluído com sucesso!
🌐 Aplicação disponível em: http://SEU_IP:3000
🖥️  EC2 Instance ID: i-xxxxxxxxx
🔑 Para acessar via SSH: ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP
```

### **Acessar via Navegador**
- **URL**: `http://SEU_IP:3000`
- **Login**: Use as credenciais que você configurou

## 💰 Custos Estimados

### **Recursos Criados**
- **EC2 t3.micro**: ~$8.47/mês
- **EBS Storage (8GB)**: ~$0.80/mês
- **Data Transfer**: ~$0.09/GB

**Total estimado: ~$10/mês**

### **Dicas para Economizar**
- Pare a instância quando não estiver usando
- Use Spot Instances para desenvolvimento
- Configure alertas de billing

## 🔧 Gerenciamento

### **Parar a Instância**
```bash
# Via AWS CLI
aws ec2 stop-instances --instance-ids i-xxxxxxxxx

# Via Console AWS
EC2 → Instances → Actions → Instance State → Stop
```

### **Iniciar a Instância**
```bash
# Via AWS CLI
aws ec2 start-instances --instance-ids i-xxxxxxxxx
```

### **Acessar via SSH**
```bash
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP
```

### **Ver Logs da Aplicação**
```bash
# Via SSH na instância
cd /home/ec2-user/dgia
docker-compose logs -f
```

### **Reiniciar Aplicação**
```bash
# Via SSH na instância
cd /home/ec2-user/dgia
docker-compose restart
```

## 🛡️ Segurança

### **Configurações de Segurança**
- ✅ Security Group configurado com portas necessárias
- ✅ Aplicação roda em container isolado
- ✅ Banco de dados isolado em container
- ✅ Usuário não-root nos containers

### **Recomendações**
- 🔒 **Altere todas as senhas** no arquivo `.env`
- 🔒 **Use senhas fortes** (mínimo 16 caracteres)
- 🔒 **Configure backup** do banco de dados
- 🔒 **Monitore logs** regularmente

## 🆘 Troubleshooting

### **Problema: Deploy falha**
```bash
# Verificar logs
./deploy-aws.sh 2>&1 | tee deploy.log

# Verificar se AWS CLI está configurado
aws sts get-caller-identity
```

### **Problema: Aplicação não responde**
```bash
# Acessar via SSH
ssh -i ~/.ssh/dgia-key.pem ec2-user@SEU_IP

# Verificar status dos containers
docker-compose ps

# Ver logs
docker-compose logs app
```

### **Problema: Banco de dados não conecta**
```bash
# Verificar logs do banco
docker-compose logs db

# Verificar variáveis de ambiente
docker-compose exec app env | grep DATABASE
```

### **Problema: Porta 3000 não acessível**
```bash
# Verificar security group
aws ec2 describe-security-groups --group-names dgia-sg

# Verificar se instância está rodando
aws ec2 describe-instances --instance-ids i-xxxxxxxxx
```

## 📝 Próximos Passos

### **Para Produção Real**
1. **Configure um domínio** (Route 53)
2. **Configure SSL** (Certificate Manager)
3. **Configure Load Balancer** (ALB)
4. **Configure backup automático** (RDS)
5. **Configure monitoramento** (CloudWatch)

### **Para Desenvolvimento**
1. **Use instâncias menores** (t2.nano)
2. **Configure auto-stop** para economizar
3. **Use volumes EBS** para persistência
4. **Configure CI/CD** (GitHub Actions)

## 🎯 Resumo

Este deploy simples te permite:

- ✅ **Demonstrar o projeto** para clientes
- ✅ **Testar em ambiente real** na nuvem
- ✅ **Acessar de qualquer lugar** via internet
- ✅ **Escalar facilmente** se necessário
- ✅ **Economizar custos** com instância pequena

**Tempo total de deploy: ~10-15 minutos**

---

**🚀 Seu projeto DGIA estará rodando na AWS em poucos minutos!**
