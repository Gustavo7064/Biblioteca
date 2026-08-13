-- ============================================================
-- Banco de Dados: bdBiblioteca
-- ============================================================

DROP DATABASE IF EXISTS bdBiblioteca;
CREATE DATABASE bdBiblioteca;
USE bdBiblioteca;

-- ============================================================
-- 1. TABELAS
-- ============================================================

CREATE TABLE Usuarios (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100),
    email VARCHAR(100) NOT NULL UNIQUE,
    senha_hash VARCHAR(255) NOT NULL,
    role ENUM("User","Bibliotecario","Admin") NOT NULL DEFAULT "User",
    ativo TINYINT(1) DEFAULT 1,
    criado_Em DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE editora (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(150) NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE genero (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE autor (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nome VARCHAR(150) NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- capa_arquivo já nasce na tabela (antes ficava de fora e só era
-- adicionada bem depois, por um ALTER TABLE mal posicionado)
CREATE TABLE livros (
    id INT PRIMARY KEY AUTO_INCREMENT,
    titulo VARCHAR(200),
    autor INT,
    editora INT,
    genero INT,
    ano INT,
    isbn VARCHAR(32),
    capa_arquivo VARCHAR(255) NULL, -- ex.: "capas/9788535902774.jpg" (caminho relativo em wwwroot)
    quantidade_total INT,
    quantidade_disponivel INT,
    criado_em DATETIME DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE livros
    ADD CONSTRAINT fk_livros_autor
        FOREIGN KEY (autor) REFERENCES autor(id),
    ADD CONSTRAINT fk_livros_editora
        FOREIGN KEY (editora) REFERENCES editora(id),
    ADD CONSTRAINT fk_livros_genero
        FOREIGN KEY (genero) REFERENCES genero(id);

CREATE TABLE leitor (
    id_leitor INT PRIMARY KEY AUTO_INCREMENT,
    id_usuario INT NULL UNIQUE,
    nomeLeitor VARCHAR(100) NOT NULL,
    serie VARCHAR(10) NOT NULL DEFAULT '6º',
    foto_leitor VARCHAR(255),
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_leitor_usuario FOREIGN KEY (id_usuario) REFERENCES Usuarios(id)
);

CREATE TABLE emprestimos (
    id INT PRIMARY KEY AUTO_INCREMENT,
    id_leitor INT NOT NULL,
    id_bibliotecario INT NULL,
    responsavel_nome VARCHAR(120) NULL,
    responsavel_identificacao VARCHAR(40) NULL,
    data_emprestimo DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_prevista_devolucao DATE NOT NULL,
    data_devolucao_geral DATETIME NULL,
    status ENUM('Solicitado','Aprovado','Ativo','Finalizado','Recusado','Cancelado') NOT NULL DEFAULT 'Solicitado',
    CONSTRAINT fk_emprestimo_leitor FOREIGN KEY (id_leitor) REFERENCES leitor(id_leitor),
    CONSTRAINT fk_emprestimo_admin FOREIGN KEY (id_bibliotecario) REFERENCES Usuarios(id)
);

CREATE TABLE emprestimo_itens (
    id INT PRIMARY KEY AUTO_INCREMENT,
    id_emprestimo INT NOT NULL,
    id_livro INT NOT NULL,
    quantidade INT NOT NULL DEFAULT 1,
    data_devolucao_item DATETIME NULL,
    CONSTRAINT fk_item_emprestimo FOREIGN KEY (id_emprestimo) REFERENCES emprestimos(id),
    CONSTRAINT fk_item_livro FOREIGN KEY (id_livro) REFERENCES livros(id)
);

CREATE TABLE favoritos (
    id_usuario INT NOT NULL,
    id_livro INT NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario, id_livro),
    CONSTRAINT fk_favorito_usuario FOREIGN KEY (id_usuario) REFERENCES Usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_favorito_livro FOREIGN KEY (id_livro) REFERENCES livros(id) ON DELETE CASCADE
);

CREATE TABLE aluno_ocorrencias (
    id INT PRIMARY KEY AUTO_INCREMENT,
    id_leitor INT NOT NULL,
    id_emprestimo INT NULL,
    tipo ENUM('Pendente','Inadimplente','Observação') NOT NULL,
    texto VARCHAR(500) NOT NULL,
    criado_por INT NOT NULL,
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ocorrencia_leitor FOREIGN KEY (id_leitor) REFERENCES leitor(id_leitor),
    CONSTRAINT fk_ocorrencia_emprestimo FOREIGN KEY (id_emprestimo) REFERENCES emprestimos(id),
    CONSTRAINT fk_ocorrencia_admin FOREIGN KEY (criado_por) REFERENCES Usuarios(id)
);

-- ============================================================
-- 2. STORED PROCEDURES
-- ============================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_usuario_listar $$
CREATE PROCEDURE sp_usuario_listar()
BEGIN
    SELECT
        id,
        nome,
        email,
        role,
        ativo,
        criado_Em
    FROM Usuarios
    ORDER BY nome;
END $$

DROP PROCEDURE IF EXISTS sp_usuario_obter_por_email $$
CREATE PROCEDURE sp_usuario_obter_por_email(IN p_email VARCHAR(100))
BEGIN
    SELECT id, nome, email, senha_hash, role, ativo
    FROM usuarios
    WHERE email = p_email
    LIMIT 1;
END $$

-- Cadastrar Usuário
DROP PROCEDURE IF EXISTS sp_usuario_criar $$
CREATE PROCEDURE sp_usuario_criar (
    IN p_nome VARCHAR(100),
    IN p_email VARCHAR(100),
    IN p_senha_hash VARCHAR(255),
    IN p_role VARCHAR(20)
)
BEGIN
    INSERT INTO Usuarios (nome, email, senha_Hash, role, ativo, criado_Em)
    VALUES (p_nome, p_email, p_senha_hash, p_role, 1, NOW());
END $$

DROP PROCEDURE IF EXISTS sp_usuario_obter $$
CREATE PROCEDURE sp_usuario_obter(IN p_id INT)
BEGIN SELECT id, nome, email, role, ativo, criado_Em FROM Usuarios WHERE id = p_id LIMIT 1; END $$

DROP PROCEDURE IF EXISTS sp_usuario_atualizar $$
CREATE PROCEDURE sp_usuario_atualizar(IN p_id INT, IN p_nome VARCHAR(100), IN p_email VARCHAR(100), IN p_role VARCHAR(20), IN p_ativo TINYINT)
BEGIN UPDATE Usuarios SET nome = p_nome, email = p_email, role = p_role, ativo = p_ativo WHERE id = p_id; END $$

DROP PROCEDURE IF EXISTS sp_usuario_redefinir_senha $$
CREATE PROCEDURE sp_usuario_redefinir_senha(IN p_id INT, IN p_senha_hash VARCHAR(255))
BEGIN UPDATE Usuarios SET senha_Hash = p_senha_hash WHERE id = p_id; END $$

DROP PROCEDURE IF EXISTS sp_usuario_excluir $$
CREATE PROCEDURE sp_usuario_excluir(IN p_id INT)
BEGIN
    IF EXISTS (SELECT 1 FROM leitor l JOIN emprestimos e ON e.id_leitor = l.id_leitor WHERE l.id_usuario = p_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Não é possível excluir um usuário com histórico de empréstimos. Inative a conta.';
    END IF;
    DELETE FROM leitor WHERE id_usuario = p_id;
    DELETE FROM Usuarios WHERE id = p_id;
END $$

-- Listar Autor, Editora e Gênero
DROP PROCEDURE IF EXISTS sp_autor_listar $$
CREATE PROCEDURE sp_autor_listar()
BEGIN
    SELECT id, nome FROM autor ORDER BY nome;
END $$

DROP PROCEDURE IF EXISTS sp_editora_listar $$
CREATE PROCEDURE sp_editora_listar()
BEGIN
    SELECT id, nome FROM editora ORDER BY nome;
END $$

DROP PROCEDURE IF EXISTS sp_genero_listar $$
CREATE PROCEDURE sp_genero_listar()
BEGIN
    SELECT id, nome FROM genero ORDER BY nome;
END $$

-- Cadastrar Editora, Gênero e Autor
DROP PROCEDURE IF EXISTS sp_editora_criar $$
CREATE PROCEDURE sp_editora_criar (IN p_nome VARCHAR(150))
BEGIN INSERT INTO editora (nome) VALUES (p_nome); END $$
DROP PROCEDURE IF EXISTS sp_editora_obter $$
CREATE PROCEDURE sp_editora_obter(IN p_id INT)
BEGIN SELECT id, nome FROM editora WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_editora_atualizar $$
CREATE PROCEDURE sp_editora_atualizar(IN p_id INT, IN p_nome VARCHAR(150))
BEGIN UPDATE editora SET nome = p_nome WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_editora_excluir $$
CREATE PROCEDURE sp_editora_excluir(IN p_id INT)
BEGIN DELETE FROM editora WHERE id = p_id; END $$

DROP PROCEDURE IF EXISTS sp_genero_criar $$
CREATE PROCEDURE sp_genero_criar (IN p_nome VARCHAR(100))
BEGIN INSERT INTO genero (nome) VALUES (p_nome); END $$
DROP PROCEDURE IF EXISTS sp_genero_obter $$
CREATE PROCEDURE sp_genero_obter(IN p_id INT)
BEGIN SELECT id, nome FROM genero WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_genero_atualizar $$
CREATE PROCEDURE sp_genero_atualizar(IN p_id INT, IN p_nome VARCHAR(100))
BEGIN UPDATE genero SET nome = p_nome WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_genero_excluir $$
CREATE PROCEDURE sp_genero_excluir(IN p_id INT)
BEGIN DELETE FROM genero WHERE id = p_id; END $$

DROP PROCEDURE IF EXISTS sp_autor_criar $$
CREATE PROCEDURE sp_autor_criar (IN p_nome VARCHAR(150))
BEGIN INSERT INTO autor (nome) VALUES (p_nome); END $$
DROP PROCEDURE IF EXISTS sp_autor_obter $$
CREATE PROCEDURE sp_autor_obter(IN p_id INT)
BEGIN SELECT id, nome FROM autor WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_autor_atualizar $$
CREATE PROCEDURE sp_autor_atualizar(IN p_id INT, IN p_nome VARCHAR(150))
BEGIN UPDATE autor SET nome = p_nome WHERE id = p_id; END $$
DROP PROCEDURE IF EXISTS sp_autor_excluir $$
CREATE PROCEDURE sp_autor_excluir(IN p_id INT)
BEGIN DELETE FROM autor WHERE id = p_id; END $$

-- Criar Livro
DROP PROCEDURE IF EXISTS sp_livro_criar $$
CREATE PROCEDURE sp_livro_criar (
    IN p_titulo VARCHAR(200),
    IN p_autor INT,
    IN p_editora INT,
    IN p_genero INT,
    IN p_ano SMALLINT,
    IN p_isbn VARCHAR(32),
    IN p_quantidade INT,
    IN p_capa_arquivo VARCHAR(255)
)
BEGIN
    INSERT INTO livros
        (titulo, autor, editora, genero, ano, isbn, capa_arquivo, quantidade_total, quantidade_disponivel)
    VALUES
        (p_titulo, p_autor, p_editora, p_genero, p_ano, p_isbn, p_capa_arquivo, p_quantidade, p_quantidade);
END $$

-- Listar Livros
DROP PROCEDURE IF EXISTS sp_livro_listar $$
CREATE PROCEDURE sp_livro_listar ()
BEGIN
    SELECT
        l.id,
        l.titulo,
        l.autor,
        a.nome AS autor_nome,
        l.editora,
        e.nome AS editora_nome,
        l.genero,
        g.nome AS genero_nome,
        l.ano,
        l.isbn,
        l.capa_arquivo,
        l.quantidade_total,
        l.quantidade_disponivel,
        l.criado_em
    FROM livros l
    LEFT JOIN autor   a ON a.id = l.autor
    LEFT JOIN editora e ON e.id = l.editora
    LEFT JOIN genero  g ON g.id = l.genero
    ORDER BY l.titulo;
END $$

DROP PROCEDURE IF EXISTS sp_vitrine_buscar $$
CREATE PROCEDURE sp_vitrine_buscar(IN p_q VARCHAR(200), IN p_categoria VARCHAR(60), IN p_autor VARCHAR(100))
BEGIN
    SELECT
        l.id,
        l.titulo,
        l.autor,
        a.nome AS autor_nome,
        l.editora,
        e.nome AS editora_nome,
        l.genero,
        g.nome AS genero_nome,
        l.ano,
        l.isbn,
        l.capa_arquivo,
        l.quantidade_total,
        l.quantidade_disponivel
    FROM livros l
    LEFT JOIN autor a ON a.id = l.autor
    LEFT JOIN editora e ON e.id = l.editora
    LEFT JOIN genero g ON g.id = l.genero
    WHERE l.quantidade_disponivel > 0
      AND (p_q IS NULL OR p_q = '' OR l.titulo LIKE CONCAT('%', p_q, '%') OR a.nome LIKE CONCAT('%', p_q, '%') OR g.nome LIKE CONCAT('%', p_q, '%'))
      AND (p_autor IS NULL OR p_autor = '' OR CAST(l.autor AS CHAR) = p_autor)
      AND (
        p_categoria IS NULL OR p_categoria = '' OR
        (p_categoria = 'literatura-brasileira' AND g.nome = 'Literatura Brasileira') OR
        (p_categoria = 'classicos' AND g.nome = 'Clássico') OR
        (p_categoria = 'infantojuvenil' AND g.nome = 'Infantojuvenil') OR
        (p_categoria = 'nao-ficcao' AND g.nome IN ('Biografia','Autoajuda','Histórico')) OR
        (p_categoria = 'mais-procurados' AND l.quantidade_total >= 5)
      )
    ORDER BY CASE WHEN p_categoria = 'mais-procurados' THEN l.quantidade_total ELSE 0 END DESC, l.titulo;
END $$

DROP PROCEDURE IF EXISTS sp_livro_listar_por_ids $$
CREATE PROCEDURE sp_livro_listar_por_ids(IN p_ids TEXT)
BEGIN
    /*
      p_ids: string CSV, ex: '1,5,9'
    */
    SELECT
        l.id,
        l.titulo,
        l.capa_arquivo,
        l.quantidade_disponivel
    FROM livros l
    WHERE FIND_IN_SET(l.id, p_ids) > 0
    ORDER BY l.titulo;
END $$

DROP PROCEDURE IF EXISTS sp_livro_obter $$
CREATE PROCEDURE sp_livro_obter (IN p_id INT)
BEGIN
    SELECT id, titulo, autor, editora, genero, ano, isbn, capa_arquivo,
           quantidade_total, quantidade_disponivel, criado_em
    FROM livros
    WHERE id = p_id;
END $$

DROP PROCEDURE IF EXISTS sp_livro_atualizar $$
CREATE PROCEDURE sp_livro_atualizar (
    IN p_id INT, IN p_titulo VARCHAR(200), IN p_autor INT, IN p_editora INT,
    IN p_genero INT, IN p_ano SMALLINT, IN p_isbn VARCHAR(32), IN p_novo_total INT, IN p_capa_arquivo VARCHAR(255)
)
BEGIN
    DECLARE v_disp INT;
    DECLARE v_total INT;

    SELECT quantidade_disponivel, quantidade_total INTO v_disp, v_total
    FROM livros
    WHERE id = p_id
    FOR UPDATE;

    UPDATE livros
    SET titulo = p_titulo,
        autor = p_autor,
        editora = p_editora,
        genero = p_genero,
        ano = p_ano,
        isbn = p_isbn,
        capa_arquivo = COALESCE(NULLIF(p_capa_arquivo, ''), capa_arquivo),
        quantidade_total = p_novo_total,
        quantidade_disponivel = GREATEST(0, LEAST(p_novo_total, v_disp + (p_novo_total - v_total)))
    WHERE id = p_id;
END $$

DROP PROCEDURE IF EXISTS sp_livro_excluir $$
CREATE PROCEDURE sp_livro_excluir (IN p_id INT)
BEGIN
    DELETE FROM livros WHERE id = p_id;
END $$

DROP PROCEDURE IF EXISTS sp_leitor_listar $$
CREATE PROCEDURE sp_leitor_listar()
BEGIN
    SELECT id_leitor AS id, nomeLeitor AS nome, id_usuario, serie
    FROM leitor ORDER BY nomeLeitor;
END $$

DROP PROCEDURE IF EXISTS sp_leitor_obter_por_usuario $$
CREATE PROCEDURE sp_leitor_obter_por_usuario(IN p_id_usuario INT)
BEGIN
    SELECT id_leitor AS id, nomeLeitor AS nome, serie
    FROM leitor WHERE id_usuario = p_id_usuario LIMIT 1;
END $$

DROP PROCEDURE IF EXISTS sp_leitor_criar_para_usuario $$
CREATE PROCEDURE sp_leitor_criar_para_usuario(IN p_id_usuario INT, IN p_nome VARCHAR(100), IN p_serie VARCHAR(10))
BEGIN
    INSERT INTO leitor(id_usuario, nomeLeitor, serie) VALUES (p_id_usuario, p_nome, p_serie);
END $$

DROP PROCEDURE IF EXISTS sp_leitor_atualizar_serie $$
CREATE PROCEDURE sp_leitor_atualizar_serie(IN p_id_usuario INT, IN p_serie VARCHAR(10))
BEGIN
    UPDATE leitor SET serie = p_serie WHERE id_usuario = p_id_usuario;
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_criar $$
CREATE PROCEDURE sp_emprestimo_criar(
    IN p_id_leitor INT,
    IN p_data_prevista DATE,
    OUT p_id_gerado INT
)
BEGIN
    INSERT INTO emprestimos(id_leitor, id_bibliotecario, data_prevista_devolucao, status)
    VALUES (p_id_leitor, NULL, p_data_prevista, 'Solicitado');
    SET p_id_gerado = LAST_INSERT_ID();
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_listar $$
CREATE PROCEDURE sp_emprestimo_listar(IN p_q VARCHAR(150), IN p_serie VARCHAR(10), IN p_status VARCHAR(20))
BEGIN
    SELECT e.id, e.status, e.data_emprestimo, e.data_prevista_devolucao, e.data_devolucao_geral,
           l.nomeLeitor AS leitor, l.serie, u.email AS email_leitor, a.nome AS administrador,
           e.responsavel_nome, e.responsavel_identificacao,
           GROUP_CONCAT(CONCAT(li.titulo, ' (', ei.quantidade, ')') ORDER BY li.titulo SEPARATOR ', ') AS livros
    FROM emprestimos e
    JOIN leitor l ON l.id_leitor = e.id_leitor
    LEFT JOIN Usuarios u ON u.id = l.id_usuario
    LEFT JOIN Usuarios a ON a.id = e.id_bibliotecario
    JOIN emprestimo_itens ei ON ei.id_emprestimo = e.id
    JOIN livros li ON li.id = ei.id_livro
    WHERE (p_q IS NULL OR p_q = '' OR l.nomeLeitor LIKE CONCAT('%', p_q, '%') OR u.email LIKE CONCAT('%', p_q, '%') OR li.titulo LIKE CONCAT('%', p_q, '%'))
      AND (p_serie IS NULL OR p_serie = '' OR l.serie = p_serie)
      AND (p_status IS NULL OR p_status = '' OR e.status = p_status)
    GROUP BY e.id, e.status, e.data_emprestimo, e.data_prevista_devolucao, e.data_devolucao_geral, l.nomeLeitor, l.serie, u.email, a.nome, e.responsavel_nome, e.responsavel_identificacao
    ORDER BY FIELD(e.status, 'Solicitado','Aprovado','Ativo','Recusado','Finalizado'), e.data_emprestimo DESC;
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_listar_por_usuario $$
CREATE PROCEDURE sp_emprestimo_listar_por_usuario(IN p_id_usuario INT)
BEGIN
    SELECT e.id, e.status, e.data_emprestimo, e.data_prevista_devolucao, e.data_devolucao_geral,
           l.serie, a.nome AS administrador, e.responsavel_nome, e.responsavel_identificacao,
           GROUP_CONCAT(li.titulo ORDER BY li.titulo SEPARATOR ', ') AS livros
    FROM emprestimos e
    JOIN leitor l ON l.id_leitor = e.id_leitor AND l.id_usuario = p_id_usuario
    LEFT JOIN Usuarios a ON a.id = e.id_bibliotecario
    JOIN emprestimo_itens ei ON ei.id_emprestimo = e.id
    JOIN livros li ON li.id = ei.id_livro
    GROUP BY e.id, e.status, e.data_emprestimo, e.data_prevista_devolucao, e.data_devolucao_geral, l.serie, a.nome, e.responsavel_nome, e.responsavel_identificacao
    ORDER BY e.data_emprestimo DESC;
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_aprovar $$
CREATE PROCEDURE sp_emprestimo_aprovar(IN p_id INT, IN p_admin INT, IN p_nome VARCHAR(120), IN p_identificacao VARCHAR(40))
BEGIN
    IF p_nome IS NULL OR TRIM(p_nome) = '' OR p_identificacao IS NULL OR TRIM(p_identificacao) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nome e identificação da bibliotecária são obrigatórios.';
    END IF;
    UPDATE emprestimos
    SET status = 'Aprovado', id_bibliotecario = p_admin,
        responsavel_nome = TRIM(p_nome), responsavel_identificacao = TRIM(p_identificacao)
    WHERE id = p_id AND status = 'Solicitado';
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_recusar $$
CREATE PROCEDURE sp_emprestimo_recusar(IN p_id INT, IN p_admin INT)
BEGIN
    IF EXISTS (SELECT 1 FROM emprestimos WHERE id = p_id AND status = 'Solicitado') THEN
        UPDATE livros li JOIN emprestimo_itens ei ON ei.id_livro = li.id
        SET li.quantidade_disponivel = LEAST(li.quantidade_total, li.quantidade_disponivel + ei.quantidade)
        WHERE ei.id_emprestimo = p_id;
        UPDATE emprestimos SET status = 'Recusado', id_bibliotecario = p_admin,
        responsavel_nome = (SELECT nome FROM Usuarios WHERE id = p_admin), responsavel_identificacao = CONCAT('Conta #', p_admin)
        WHERE id = p_id AND status = 'Solicitado';
    END IF;
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_finalizar $$
CREATE PROCEDURE sp_emprestimo_finalizar(IN p_id INT)
BEGIN
    IF EXISTS (SELECT 1 FROM emprestimos WHERE id = p_id AND status IN ('Aprovado','Ativo')) THEN
        UPDATE emprestimos SET status = 'Finalizado', data_devolucao_geral = NOW() WHERE id = p_id;
        UPDATE livros li JOIN emprestimo_itens ei ON ei.id_livro = li.id
        SET li.quantidade_disponivel = LEAST(li.quantidade_total, li.quantidade_disponivel + ei.quantidade)
        WHERE ei.id_emprestimo = p_id AND ei.data_devolucao_item IS NULL;
        UPDATE emprestimo_itens SET data_devolucao_item = NOW()
        WHERE id_emprestimo = p_id AND data_devolucao_item IS NULL;
    END IF;
END $$

DROP PROCEDURE IF EXISTS sp_alunos_pendencias $$
CREATE PROCEDURE sp_alunos_pendencias(IN p_q VARCHAR(150), IN p_serie VARCHAR(10), IN p_tipo VARCHAR(20))
BEGIN
    SELECT l.id_leitor, l.nomeLeitor AS leitor, l.serie, u.email AS email_leitor,
           MAX(e.data_prevista_devolucao) AS vencimento,
           GROUP_CONCAT(DISTINCT li.titulo ORDER BY li.titulo SEPARATOR ', ') AS livros,
           COALESCE(MAX(ao.tipo), CASE WHEN MAX(e.data_prevista_devolucao) < CURDATE() THEN 'Pendente' ELSE 'Observação' END) AS tipo,
           COALESCE(MAX(ao.texto), 'Empréstimo não devolvido no prazo.') AS observacao,
           COALESCE(MAX(ua.nome), '') AS registrado_por
    FROM leitor l
    LEFT JOIN Usuarios u ON u.id = l.id_usuario
    LEFT JOIN emprestimos e ON e.id_leitor = l.id_leitor AND e.status IN ('Aprovado','Ativo')
    LEFT JOIN emprestimo_itens ei ON ei.id_emprestimo = e.id
    LEFT JOIN livros li ON li.id = ei.id_livro
    LEFT JOIN aluno_ocorrencias ao ON ao.id = (SELECT MAX(x.id) FROM aluno_ocorrencias x WHERE x.id_leitor = l.id_leitor)
    LEFT JOIN Usuarios ua ON ua.id = ao.criado_por
    WHERE ((e.id IS NOT NULL AND e.data_prevista_devolucao < CURDATE()) OR ao.id IS NOT NULL)
      AND (p_q IS NULL OR p_q = '' OR l.nomeLeitor LIKE CONCAT('%', p_q, '%') OR u.email LIKE CONCAT('%', p_q, '%'))
      AND (p_serie IS NULL OR p_serie = '' OR l.serie = p_serie)
      AND (p_tipo IS NULL OR p_tipo = '' OR ao.tipo = p_tipo OR (p_tipo = 'Pendente' AND e.data_prevista_devolucao < CURDATE()))
    GROUP BY l.id_leitor, l.nomeLeitor, l.serie, u.email
    ORDER BY vencimento ASC, l.nomeLeitor;
END $$

DROP PROCEDURE IF EXISTS sp_ocorrencia_criar $$
CREATE PROCEDURE sp_ocorrencia_criar(IN p_id_leitor INT, IN p_id_emprestimo INT, IN p_tipo VARCHAR(20), IN p_texto VARCHAR(500), IN p_admin INT)
BEGIN
    INSERT INTO aluno_ocorrencias(id_leitor, id_emprestimo, tipo, texto, criado_por) VALUES (p_id_leitor, NULLIF(p_id_emprestimo, 0), p_tipo, p_texto, p_admin);
END $$

DROP PROCEDURE IF EXISTS sp_ocorrencia_listar $$
CREATE PROCEDURE sp_ocorrencia_listar(IN p_id_leitor INT)
BEGIN
    SELECT o.id, o.tipo, o.texto, o.criado_em, u.nome AS registrado_por, e.id AS id_emprestimo
    FROM aluno_ocorrencias o JOIN Usuarios u ON u.id = o.criado_por LEFT JOIN emprestimos e ON e.id = o.id_emprestimo
    WHERE o.id_leitor = p_id_leitor ORDER BY o.criado_em DESC;
END $$

DROP PROCEDURE IF EXISTS sp_favorito_adicionar $$
CREATE PROCEDURE sp_favorito_adicionar(IN p_usuario INT, IN p_livro INT)
BEGIN
    INSERT IGNORE INTO favoritos(id_usuario, id_livro) VALUES (p_usuario, p_livro);
END $$

DROP PROCEDURE IF EXISTS sp_favorito_remover $$
CREATE PROCEDURE sp_favorito_remover(IN p_usuario INT, IN p_livro INT)
BEGIN
    DELETE FROM favoritos WHERE id_usuario = p_usuario AND id_livro = p_livro;
END $$

DROP PROCEDURE IF EXISTS sp_favorito_listar_ids $$
CREATE PROCEDURE sp_favorito_listar_ids(IN p_usuario INT)
BEGIN
    SELECT id_livro FROM favoritos WHERE id_usuario = p_usuario ORDER BY criado_em DESC;
END $$

DROP PROCEDURE IF EXISTS sp_favorito_listar_livros $$
CREATE PROCEDURE sp_favorito_listar_livros(IN p_usuario INT)
BEGIN
    SELECT li.id, li.titulo, li.capa_arquivo, a.nome AS autor_nome, ed.nome AS editora_nome, g.nome AS genero_nome
    FROM favoritos f JOIN livros li ON li.id = f.id_livro
    LEFT JOIN autor a ON a.id = li.autor LEFT JOIN editora ed ON ed.id = li.editora LEFT JOIN genero g ON g.id = li.genero
    WHERE f.id_usuario = p_usuario ORDER BY f.criado_em DESC;
END $$

DROP PROCEDURE IF EXISTS sp_emprestimo_adicionar_item $$
CREATE PROCEDURE sp_emprestimo_adicionar_item(
    IN p_id_emprestimo INT,
    IN p_id_livro INT,
    IN p_qtd INT
)
BEGIN
    DECLARE v_disp INT;

    IF p_qtd IS NULL OR p_qtd <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantidade inválida.';
    END IF;

    SELECT quantidade_disponivel INTO v_disp
    FROM livros
    WHERE id = p_id_livro
    FOR UPDATE;

    IF v_disp IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Livro inexistente.';
    END IF;

    IF v_disp < p_qtd THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para este livro.';
    END IF;

    UPDATE livros SET quantidade_disponivel = quantidade_disponivel - p_qtd WHERE id = p_id_livro;
    INSERT INTO emprestimo_itens(id_emprestimo, id_livro, quantidade)
    VALUES (p_id_emprestimo, p_id_livro, p_qtd);
END $$

DELIMITER ;

-- ============================================================
-- 3. INSERTS
-- ============================================================

-- ------------------------------------------------------------
-- USUÁRIO ADMIN
-- ------------------------------------------------------------
INSERT INTO Usuarios (nome, email, senha_hash, role, ativo)
VALUES ('Admin', 'admin@gmail.com',
        '$2a$11$2oNXK6NNleCaRC7Jm/5VTeImCvNaGbunA62sCQT7rdEGXy4nIrN8q',
        'Admin', 1);

-- ------------------------------------------------------------
-- EDITORAS
-- ------------------------------------------------------------
INSERT INTO editora (nome) VALUES
('Companhia das Letras'),
('Record'),
('Rocco'),
('Intrínseca'),
('Globo Livros'),
('Sextante'),
('Arqueiro'),
('L&PM Pocket'),
('Ediouro'),
('Martin Claret'),
('Darkside Books'),
('Aleph'),
('HarperCollins Brasil'),
('Suma de Letras'),
('Planeta'),
('Novo Conceito'),
('Objetiva'),
('Leya'),
('Biblioteca Azul'),
('Universo dos Livros');

-- ------------------------------------------------------------
-- GÊNEROS
-- ------------------------------------------------------------
INSERT INTO genero (nome) VALUES
('Romance'),
('Ficção Científica'),
('Fantasia'),
('Terror'),
('Thriller'),
('Aventura'),
('Biografia'),
('Literatura Brasileira'),
('Clássico'),
('Policial'),
('Autoajuda'),
('Distopia'),
('Histórico'),
('Infantojuvenil'),
('Drama');

-- ------------------------------------------------------------
-- AUTORES
-- ------------------------------------------------------------
INSERT INTO autor (nome) VALUES
('Machado de Assis'),
('Clarice Lispector'),
('Jorge Amado'),
('Érico Veríssimo'),
('Carlos Drummond de Andrade'),
('J.K. Rowling'),
('J.R.R. Tolkien'),
('George Orwell'),
('Gabriel García Márquez'),
('Fyodor Dostoevsky'),
('Leo Tolstoy'),
('Franz Kafka'),
('Ernest Hemingway'),
('F. Scott Fitzgerald'),
('Stephen King'),
('Agatha Christie'),
('Dan Brown'),
('Paulo Coelho'),
('Haruki Murakami'),
('Yuval Noah Harari'),
('George R.R. Martin'),
('Philip K. Dick'),
('Ray Bradbury'),
('Isaac Asimov'),
('Arthur Conan Doyle'),
('Edgar Allan Poe'),
('Aldous Huxley'),
('Antoine de Saint-Exupéry'),
('Gillian Flynn'),
('Stieg Larsson');

-- ------------------------------------------------------------
-- LIVROS
-- autor/editora/genero: IDs gerados pelos inserts acima
-- ------------------------------------------------------------
INSERT INTO livros (titulo, autor, editora, genero, ano, isbn, capa_arquivo, quantidade_total, quantidade_disponivel) VALUES
('Dom Casmurro',                              1,  1,  8, 1899, '9788535902778', 'capas/dom_casmurro.jpg',          5, 5),
('Memórias Póstumas de Brás Cubas',           1,  1,  8, 1881, '9788535902785', 'capas/memorias_postumas.jpg',     4, 4),
('A Hora da Estrela',                         2,  3,  8, 1977, '9788532511126', 'capas/a_hora_da_estrela.png',     4, 4),
('A Paixão Segundo G.H.',                     2,  3,  8, 1964, '9788532529145', 'capas/a_paixao_segundo_gh.jpg',   3, 3),
('Gabriela, Cravo e Canela',                  3,  2,  8, 1958, '9788501012432', 'capas/gabriela.png',              5, 5),
('Capitães da Areia',                         3,  2,  8, 1937, '9788501014498', 'capas/capitaes_da_areia.jpg',     4, 4),
('Harry Potter e a Pedra Filosofal',          6,  3,  3, 1997, '9788532523051', 'capas/hp_pedra_filosofal.jpg',    6, 6),
('Harry Potter e a Câmara Secreta',           6,  3,  3, 1998, '9788532523068', 'capas/hp_camara_secreta.jpg',     5, 5),
('Harry Potter e o Prisioneiro de Azkaban',   6,  3,  3, 1999, '9788532523075', 'capas/hp_prisioneiro.jpg',        5, 5),
('O Senhor dos Anéis: A Sociedade do Anel',   7, 13,  3, 1954, '9788595084742', 'capas/sda_sociedade.jpg',         4, 4),
('O Hobbit',                                  7, 13,  3, 1937, '9788595084759', 'capas/o_hobbit.jpg',              5, 5),
('1984',                                      8,  1, 12, 1949, '9788535914849', 'capas/1984.jpg',                  6, 6),
('A Revolução dos Bichos',                    8,  1, 12, 1945, '9788535914832', 'capas/revolucao_bichos.jpg',      5, 5),
('Cem Anos de Solidão',                       9,  2,  1, 1967, '9788501012135', 'capas/cem_anos_solidao.jpg',      5, 5),
('O Amor nos Tempos do Cólera',               9,  2,  1, 1985, '9788501012142', 'capas/amor_tempos_colera.jpg',    4, 4),
('Crime e Castigo',                          10, 10,  9, 1866, '9788572326346', 'capas/crime_e_castigo.jpg',       4, 4),
('O Idiota',                                 10, 10,  9, 1869, '9788572326360', 'capas/o_idiota.jpg',              3, 3),
('It: A Coisa',                              15, 11,  4, 1986, '9788566636093', 'capas/it_a_coisa.jpg',            5, 5),
('O Iluminado',                              15, 11,  4, 1977, '9788566636109', 'capas/o_iluminado.jpg',           4, 4),
('E Não Sobrou Nenhum',                      16,  8, 10, 1939, '9788525412133', 'capas/e_nao_sobrou.jpg',          5, 5),
('Assassinato no Expresso do Oriente',       16,  8, 10, 1934, '9788525412140', 'capas/assassinato_expresso.jpg',  4, 4),
('O Alquimista',                             18, 13, 11, 1988, '9788532511010', 'capas/o_alquimista.jpg',          8, 8),
('Norwegian Wood (Tokio Blues)',             19, 17,  1, 1987, '9788573027396', 'capas/norwegian_wood.jpg',        4, 4),
('Kafka à Beira-Mar',                        19, 17,  1, 2002, '9788573027402', 'capas/kafka_beira_mar.jpg',       3, 3),
('Sapiens: Uma Breve História da Humanidade',20,  1, 13, 2011, '9788535927931', 'capas/sapiens.jpg',               6, 6),
('A Guerra dos Tronos',                      21, 14,  3, 1996, '9788556510181', 'capas/a_guerra_dos_tronos.jpg',   5, 5),
('O Pequeno Príncipe',                       28,  5, 14, 1943, '9788522006854', 'capas/o_pequeno_principe.jpg',    8, 8),
('O Grande Gatsby',                          14,  8,  9, 1925, '9788525413512', 'capas/o_grande_gatsby.jpg',       4, 4),
('Garota Exemplar',                          29,  4,  5, 2012, '9788580575699', 'capas/garota_exemplar.jpg',       5, 5),
('Admirável Mundo Novo',                     27,  5, 12, 1932, '9788525064257', 'capas/admiravel_mundo_novo.jpg',  4, 4),
('Fahrenheit 451',                           23, 12,  2, 1953, '9788576572145', 'capas/fahrenheit_451.png',        5, 5);

-- ------------------------------------------------------------
-- LEITORES
-- ------------------------------------------------------------
INSERT INTO leitor (nomeLeitor, serie, foto_leitor) VALUES
('Ana Souza', '6º', NULL),
('Bruno Lima', '7º', NULL),
('Carla Mendes', '8º', NULL),
('Diego Oliveira', '1º EM', NULL),
('Fernanda Santos', '3º EM', NULL);
