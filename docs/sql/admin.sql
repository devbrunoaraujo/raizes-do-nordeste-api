-- Cria o primeiro administrador (bootstrap).
-- porque as tabelas são criadas pelo Hibernate. Senha inicial: Admin@123
-- Pode rodar mais de uma vez: só insere se o e-mail ainda não existir.
INSERT INTO usuario (nome, email, senha_hash, role, ativo, criado_em)
SELECT 'Admin da Rede', 'admin@raizes.com',
       '$2a$10$JGjxmIIzz8U0SK3I01kiUejUxqouzidNPUutQgDB2P7vpAbVSbqSa',
       'ADMIN', 1, NOW()
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM usuario WHERE email = 'admin@raizes.com');