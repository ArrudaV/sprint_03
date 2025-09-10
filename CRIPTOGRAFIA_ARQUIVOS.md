# Criptografia de Arquivos dos Contratos

## Visão Geral

Este documento descreve a implementação da criptografia para os arquivos (imagens e PDFs) dos contratos no sistema DGIA.

## Como Funciona

### 1. Criptografia no Upload
- Quando um arquivo é enviado via upload, ele é automaticamente criptografado usando AES-256-GCM
- O arquivo original é removido após a criptografia
- O arquivo criptografado é salvo com extensão `.encrypted`

### 2. Descriptografia no Download
- Quando um arquivo é solicitado, ele é descriptografado automaticamente
- O arquivo descriptografado é servido temporariamente e depois removido
- O usuário recebe o arquivo original sem saber que estava criptografado

### 3. Algoritmo de Criptografia
- **Algoritmo**: AES-256-GCM (Galois/Counter Mode)
- **Chave**: Derivada da senha usando PBKDF2 com 100.000 iterações
- **Salt**: 16 bytes aleatórios por arquivo
- **IV**: 16 bytes aleatórios por arquivo
- **Tag de Autenticação**: 16 bytes para verificar integridade

## Configuração

### Variável de Ambiente
Adicione a seguinte variável ao seu arquivo `.env`:

```env
FILE_ENCRYPTION_PASSWORD="sua_senha_de_criptografia_muito_segura_aqui_mude_em_producao_123456789"
```

**⚠️ IMPORTANTE**: 
- Use uma senha forte e única
- Mantenha esta senha segura
- Faça backup da senha em local seguro
- Se a senha for perdida, os arquivos não poderão ser descriptografados

## Migração de Arquivos Existentes

Para migrar arquivos existentes para o formato criptografado:

```bash
npm run migrate-files
```

Este comando irá:
1. Localizar todos os arquivos não criptografados na pasta `uploads/`
2. Criptografar cada arquivo
3. Remover os arquivos originais
4. Manter os arquivos criptografados com extensão `.encrypted`

## Estrutura dos Arquivos Criptografados

Cada arquivo criptografado contém:
```
[16 bytes Salt][16 bytes IV][16 bytes Tag][Dados Criptografados]
```

## Segurança

### Vantagens
- **Criptografia de ponta a ponta**: Arquivos são criptografados no servidor
- **Autenticação**: Tag GCM previne modificações não autorizadas
- **Salt único**: Cada arquivo tem seu próprio salt
- **IV único**: Cada arquivo tem seu próprio IV
- **Derivação de chave segura**: PBKDF2 com 100.000 iterações

### Considerações
- **Performance**: Descriptografia adiciona overhead no acesso aos arquivos
- **Backup**: Arquivos criptografados precisam da senha para serem descriptografados
- **Recuperação**: Se a senha for perdida, os arquivos não podem ser recuperados

## Compatibilidade

- **Arquivos antigos**: O sistema mantém compatibilidade com arquivos não criptografados
- **Novos uploads**: Todos os novos arquivos são automaticamente criptografados
- **Tipos suportados**: PDF, JPEG, PNG, GIF, WebP

## Monitoramento

O sistema registra logs para:
- Upload e criptografia de arquivos
- Erros de criptografia/descriptografia
- Acesso a arquivos criptografados

## Troubleshooting

### Erro: "FILE_ENCRYPTION_PASSWORD não configurada"
- Verifique se a variável de ambiente está definida no arquivo `.env`
- Reinicie o servidor após adicionar a variável

### Erro: "Falha na descriptografia do arquivo"
- Verifique se a senha de criptografia está correta
- Verifique se o arquivo não foi corrompido
- Verifique os logs para mais detalhes

### Arquivos não aparecem
- Execute a migração: `npm run migrate-files`
- Verifique se os arquivos estão na pasta `uploads/`
- Verifique se os arquivos têm extensão `.encrypted`

## Exemplo de Uso

```typescript
import { FileEncryption } from './lib/fileEncryption';

// Criptografar arquivo
await FileEncryption.encryptFile(
  'arquivo-original.pdf',
  'arquivo-original.pdf.encrypted',
  'minha-senha-segura'
);

// Descriptografar arquivo
await FileEncryption.decryptFile(
  'arquivo-original.pdf.encrypted',
  'arquivo-descriptografado.pdf',
  'minha-senha-segura'
);
```

## Logs

O sistema gera logs detalhados para monitoramento:
- `✅ Arquivo criptografado: caminho-origem -> caminho-destino`
- `✅ Arquivo descriptografado: caminho-origem -> caminho-destino`
- `❌ Erro ao criptografar arquivo: erro`
- `❌ Erro ao descriptografar arquivo: erro`

