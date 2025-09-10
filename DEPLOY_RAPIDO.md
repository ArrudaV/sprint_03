# ⚡ Deploy Rápido para AWS - DGIA

**Deploy em 5 passos simples para demonstrar seu projeto na nuvem!**

## 🚀 Deploy em 5 Passos

### **1. Pré-requisitos (5 min)**
```bash
# Instalar AWS CLI
winget install Amazon.AWSCLI

# Configurar AWS
aws configure
# Digite suas credenciais AWS

# Instalar Docker Desktop
# Baixe em: https://www.docker.com/products/docker-desktop
```

### **2. Criar Chave SSH (2 min)**
1. Acesse: [AWS Console → EC2 → Key Pairs](https://console.aws.amazon.com/ec2/v2/home#KeyPairs:)
2. Clique "Create key pair"
3. Nome: `dgia-key`
4. Baixe o arquivo `dgia-key.pem`
5. Mova para: `C:\Users\SEU_USUARIO\.ssh\dgia-key.pem`

### **3. Configurar Credenciais (2 min)**
```bash
# Copiar arquivo de exemplo
copy env.production .env

# Editar com suas credenciais
notepad .env
```

**Edite estas linhas no arquivo `.env`:**
```env
DB_ROOT_PASSWORD="SUA_SENHA_ROOT_AQUI"
DB_PASSWORD="SUA_SENHA_AQUI"
JWT_SECRET="SUA_CHAVE_JWT_SUPER_SECRETA_AQUI"
FILE_ENCRYPTION_PASSWORD="SUA_SENHA_CRIPTOGRAFIA_AQUI"
```

### **4. Executar Deploy (10 min)**
```bash
# Deploy automático
npm run deploy:aws

# Ou manualmente
powershell -ExecutionPolicy Bypass -File deploy-aws.ps1
```

### **5. Acessar Aplicação (1 min)**
Após o deploy, você receberá:
```
✅ Deploy concluído com sucesso!
🌐 Aplicação disponível em: http://SEU_IP:3000
```

**Acesse no navegador:** `http://SEU_IP:3000`

## 💰 Custos

- **EC2 t3.micro**: ~$8.47/mês
- **EBS 8GB**: ~$0.80/mês
- **Total**: ~$10/mês

**💡 Dica:** Pare a instância quando não estiver usando para economizar!

## 🛠️ Comandos Úteis

### **Gerenciar Aplicação**
```bash
# Ver logs
npm run docker:logs

# Parar aplicação
npm run docker:stop

# Reiniciar aplicação
npm run docker:run
```

### **Gerenciar EC2**
```bash
# Parar instância
aws ec2 stop-instances --instance-ids i-xxxxxxxxx

# Iniciar instância
aws ec2 start-instances --instance-ids i-xxxxxxxxx

# Ver status
aws ec2 describe-instances --instance-ids i-xxxxxxxxx
```

### **Acessar via SSH**
```bash
ssh -i C:\Users\SEU_USUARIO\.ssh\dgia-key.pem ec2-user@SEU_IP
```

## 🆘 Problemas Comuns

### **"AWS CLI não configurado"**
```bash
aws configure
# Digite suas credenciais AWS
```

### **"Chave SSH não encontrada"**
- Verifique se o arquivo está em: `C:\Users\SEU_USUARIO\.ssh\dgia-key.pem`
- Verifique se a chave foi criada na AWS com o nome `dgia-key`

### **"Aplicação não responde"**
```bash
# Acessar via SSH e verificar logs
ssh -i C:\Users\SEU_USUARIO\.ssh\dgia-key.pem ec2-user@SEU_IP
cd /home/ec2-user/dgia
docker-compose logs
```

### **"Porta 3000 não acessível"**
- Verifique se o Security Group permite a porta 3000
- Verifique se a instância está rodando

## 🎯 Próximos Passos

### **Para Produção**
1. **Configure um domínio** (Route 53)
2. **Configure SSL** (Certificate Manager)
3. **Configure backup** automático
4. **Configure monitoramento** (CloudWatch)

### **Para Economizar**
1. **Pare a instância** quando não usar
2. **Use Spot Instances** para desenvolvimento
3. **Configure alertas** de billing

## 📞 Suporte

Se tiver problemas:
1. Verifique os logs: `npm run docker:logs`
2. Acesse via SSH e verifique: `docker-compose ps`
3. Verifique o console AWS para status da instância

---

**🚀 Seu projeto estará rodando na AWS em menos de 20 minutos!**
