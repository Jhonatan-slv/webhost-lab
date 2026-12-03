-- ============================================================
-- WebHost Lab - Script de criação do banco e da tabela
-- Servidor: WEB-SRV01 | SGBD: MySQL 8.0
-- Responsável: Jhonatan Silva de Camargo
-- ============================================================

CREATE DATABASE IF NOT EXISTS webhost_lab
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE webhost_lab;

CREATE TABLE IF NOT EXISTS servicos (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  nome        VARCHAR(60)  NOT NULL,
  descricao   VARCHAR(200) NOT NULL,
  porta       INT          NULL,
  status_serv VARCHAR(20)  NOT NULL DEFAULT 'Ativo',
  criado_em   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

INSERT INTO servicos (nome, descricao, porta, status_serv) VALUES
  ('IIS',            'Servidor web que publica o site WebHostLab',       80,   'Ativo'),
  ('MySQL',          'Banco de dados para futuras aplicações dinâmicas', 3306, 'Ativo'),
  ('Windows Update', 'Atualizações de segurança do sistema operacional', NULL, 'Ativo'),
  ('Firewall',       'Regras liberando apenas as portas necessárias',    NULL, 'Ativo'),
  ('Backup',         'Cópia do site (robocopy) e do banco (mysqldump)',  NULL, 'Ativo');

-- Consulta de validação
SELECT id, nome, porta, status_serv FROM servicos ORDER BY id;
SELECT COUNT(*) AS total_registros FROM servicos;
