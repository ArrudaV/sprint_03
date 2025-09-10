-- Script de inicialização do banco de dados DGIA
-- Este script é executado automaticamente quando o container MySQL é criado

-- Criar usuário específico para a aplicação
CREATE USER IF NOT EXISTS 'dgia_user'@'%' IDENTIFIED BY 'senha_super_segura_123';

-- Conceder privilégios
GRANT ALL PRIVILEGES ON dgia_db.* TO 'dgia_user'@'%';

-- Aplicar mudanças
FLUSH PRIVILEGES;

-- Criar banco de dados se não existir
CREATE DATABASE IF NOT EXISTS dgia_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Usar o banco de dados
USE dgia_db;

-- Log de inicialização
INSERT INTO information_schema.INNODB_METRICS (name, subsystem, count) VALUES ('dgia_init', 'database', 1) ON DUPLICATE KEY UPDATE count = count + 1;

