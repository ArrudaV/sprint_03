# 🔧 Correção do Docker - Guia Rápido

## ❌ Problema Identificado

O erro que você viu indica que o **Docker não foi instalado** na instância EC2:

```bash
-bash: line 2: docker-compose: command not found
-bash: line 5: docker: command not found
```

## ✅ Solução Rápida

### **1. Usar o Script de Correção Automática**
```bash
# Corrigir Docker na instância existente
npm run fix:docker -- -PublicIp 98.88.37.223
```

### **2. Aguardar a Instalação**
- ⏳ **Tempo estimado**: 5-10 minutos
- 🔄 **A instância será reiniciada** automaticamente
- ✅ **Docker será instalado** e configurado

### **3. Executar Deploy Novamente**
```bash
# Após a correção, executar deploy
npm run deploy:aws
```

## 🚀 Comandos Disponíveis

### **Scripts de Deploy:**
```bash
# Deploy completo
npm run deploy:aws

# Ajuda do deploy
npm run deploy:aws-help

# Correção do Docker
npm run fix:docker -- -PublicIp SEU_IP

# Ajuda da correção
npm run fix:docker-help
```

### **Scripts Docker Locais:**
```bash
# Build da imagem
npm run docker:build

# Executar localmente
npm run docker:run

# Parar containers
npm run docker:stop

# Ver logs
npm run docker:logs
```

## 🔍 O que o Script de Correção Faz

### **1. Instalação do Docker:**
- ✅ Atualiza o sistema
- ✅ Instala Docker
- ✅ Inicia e habilita o serviço
- ✅ Adiciona usuário ao grupo docker

### **2. Instalação do Docker Compose:**
- ✅ Baixa a versão mais recente
- ✅ Instala em `/usr/local/bin/`
- ✅ Configura permissões de execução

### **3. Verificação:**
- ✅ Testa se Docker está funcionando
- ✅ Verifica se Docker Compose está funcionando
- ✅ Lista containers em execução

## 📋 Próximos Passos

### **1. Executar Correção:**
```bash
npm run fix:docker -- -PublicIp 98.88.37.223
```

### **2. Aguardar Conclusão:**
- ⏳ Aguarde a mensagem: "Docker está funcionando!"
- 🔄 A instância será reiniciada automaticamente

### **3. Deploy da Aplicação:**
```bash
npm run deploy:aws
```

### **4. Acessar Aplicação:**
```
🌐 http://98.88.37.223:3000
```

## 🛠️ Troubleshooting

### **Se a Correção Falhar:**
```bash
# Acessar via SSH manualmente
ssh -i ~/.ssh/dgia-key.pem ec2-user@98.88.37.223

# Instalar Docker manualmente
sudo yum update -y
sudo yum install -y docker
sudo systemctl start docker
sudo systemctl enable docker
sudo usermod -a -G docker ec2-user

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Reiniciar
sudo reboot
```

### **Se o Deploy Falhar:**
```bash
# Verificar logs da aplicação
ssh -i ~/.ssh/dgia-key.pem ec2-user@98.88.37.223
cd /home/ec2-user/dgia
docker-compose logs app

# Verificar status dos containers
docker-compose ps

# Reiniciar containers
docker-compose restart
```

## 💡 Dicas Importantes

### **Antes de Executar:**
- ✅ Verifique se a chave SSH está em `~/.ssh/dgia-key.pem`
- ✅ Confirme que o IP da instância está correto
- ✅ Tenha o arquivo `.env` configurado

### **Durante a Execução:**
- ⏳ **Não interrompa** o processo
- 🔄 **Aguarde** a reinicialização da instância
- 📊 **Monitore** as mensagens de log

### **Após a Correção:**
- ✅ **Teste** se Docker está funcionando
- 🚀 **Execute** o deploy da aplicação
- 🌐 **Acesse** a aplicação no navegador

## 🎯 Resultado Esperado

Após a correção, você terá:

- ✅ **Docker instalado** e funcionando
- ✅ **Docker Compose** disponível
- ✅ **Instância pronta** para deploy
- ✅ **Aplicação rodando** na AWS

---

**🚀 Execute a correção agora e seu projeto estará funcionando em poucos minutos!**
