-- ============================================================
-- Banco de Dados: bdBiblioteca
-- ============================================================

create database bdBiblioteca;
use bdBiblioteca;

-- ============================================================
-- TABELAS
-- ============================================================

create table Usuarios(
    id int primary key auto_increment,
    nome varchar(100),
    email varchar(100),
    senha_hash varchar(255),
    role enum ("Bibliotecario","Admin"),
    ativo tinyint(1) default 1,
    criado_Em datetime default current_timestamp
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

CREATE TABLE livros (
    id INT PRIMARY KEY AUTO_INCREMENT,
    titulo VARCHAR(200),
    autor int,
    editora int,
    genero int,
    ano int,
    isbn VARCHAR(32),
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


-- ============================================================
-- STORED PROCEDURES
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

DELIMITER ;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_usuario_obter_por_email $$
CREATE PROCEDURE sp_usuario_obter_por_email(IN p_email VARCHAR(100))
BEGIN
    SELECT id, nome, email, senha_hash, role, ativo
    FROM usuarios
    WHERE email = p_email
    LIMIT 1;
END $$

DELIMITER ;

DELIMITER $$

-- Cadastrar Usuário
DROP PROCEDURE IF EXISTS sp_usuario_criar $$
CREATE PROCEDURE sp_usuario_criar (
    IN p_nome VARCHAR(100),
    IN p_email VARCHAR(100),
    IN p_senha_hash VARCHAR(255),
    IN p_role VARCHAR(20)  -- precisa ser VARCHAR, não ENUM
)
BEGIN
    INSERT INTO Usuarios (nome, email, senha_Hash, role, ativo, criado_Em)
    VALUES (p_nome, p_email, p_senha_hash, p_role, 1, NOW());
END $$

DELIMITER ;

-- Exemplo de uso (ATENÇÃO: role deve ser 'Adm', não 'Admin')
CALL sp_usuario_criar(
    'João Admin',
    'joao@biblioteca.com',
    '$2a$11$HASHADMINEXEMPLO9876543210',
    'Admin'
);

Update usuarios set senha_hash = '$2a$11$Q91fiPYPec73pUA4DKByXeSNOZ6TYn2ZY5jWSWpr57rkfUEyKjWq2' where id = 1;
select * from usuarios;


DELIMITER $$

-- Listar Autor, Editora e Gênero
DROP PROCEDURE IF EXISTS sp_autor_listar $$
CREATE PROCEDURE sp_autor_listar()
BEGIN
    SELECT id, nome FROM autor ORDER BY nome;
END $$

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_editora_listar $$
CREATE PROCEDURE sp_editora_listar()
BEGIN
    SELECT id, nome FROM editora ORDER BY nome;
END $$

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_genero_listar $$
CREATE PROCEDURE sp_genero_listar()
BEGIN
    SELECT id, nome FROM genero ORDER BY nome;
END $$


-- Cadastrar Editora, Gênero e Autor
DROP PROCEDURE IF EXISTS sp_editora_criar $$
CREATE PROCEDURE sp_editora_criar (
    IN p_nome VARCHAR(150)
)
BEGIN
    INSERT INTO editora (nome)
    VALUE (p_nome);
END;$$

DROP PROCEDURE IF EXISTS sp_genero_criar $$
CREATE PROCEDURE sp_genero_criar (
    IN p_nome VARCHAR(100)
)
BEGIN
    INSERT INTO genero (nome)
    VALUE (p_nome);
END;$$

DROP PROCEDURE IF EXISTS sp_autor_criar $$
CREATE PROCEDURE sp_autor_criar (
    IN p_nome VARCHAR(150)
)
BEGIN
    INSERT INTO autor (nome)
    VALUE (p_nome);
END;$$


-- Criar Livro
DROP PROCEDURE IF EXISTS sp_livro_criar $$
CREATE PROCEDURE sp_livro_criar (
    IN p_titulo VARCHAR(200),
    IN p_autor INT,
    IN p_editora INT,
    IN p_genero INT,
    IN p_ano SMALLINT,
    IN p_isbn VARCHAR(32),
    IN p_quantidade INT
)
BEGIN
    INSERT INTO livros
        (titulo, autor, editora, genero, ano, isbn, quantidade_total, quantidade_disponivel)
    VALUES
        (p_titulo, p_autor, p_editora, p_genero, p_ano, p_isbn, p_quantidade, p_quantidade);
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
        l.quantidade_total,
        l.quantidade_disponivel,
        l.criado_em
    FROM livros l
    LEFT JOIN autor   a ON a.id = l.autor
    LEFT JOIN editora e ON e.id = l.editora
    LEFT JOIN genero  g ON g.id = l.genero
    ORDER BY l.titulo;
END $$

DELIMITER ;

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_vitrine_buscar $$
CREATE PROCEDURE sp_vitrine_buscar(IN p_q VARCHAR(200))
BEGIN
    SELECT
        l.id,
        l.titulo,
        l.autor,
        l.editora,
        l.genero,
        l.ano,
        l.isbn,
        l.capa_arquivo,
        l.quantidade_total,
        l.quantidade_disponivel
    FROM livros l
    WHERE l.quantidade_disponivel > 0
      AND (p_q IS NULL OR p_q = '' OR l.titulo LIKE CONCAT('%', p_q, '%'))
    ORDER BY l.titulo;
END $$

DELIMITER $$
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


DELIMITER $$

DROP PROCEDURE IF EXISTS sp_leitor_listar $$

CREATE PROCEDURE sp_leitor_listar()
BEGIN
    SELECT 
        id_leitor AS id,
        nomeLeitor AS nome
    FROM leitor
    ORDER BY nomeLeitor;
END $$

DELIMITER ;

INSERT INTO leitor (nomeLeitor, foto_leitor) VALUES
('Ana Souza', NULL),
('Bruno Lima', NULL),
('Carla Mendes', NULL),
('Diego Oliveira', NULL),
('Fernanda Santos', NULL);

CALL sp_leitor_listar();

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_emprestimo_criar $$
CREATE PROCEDURE sp_emprestimo_criar(
    IN p_id_leitor INT,
    IN p_id_bibliotecario INT,
    IN p_data_prevista DATE,
    OUT p_id_gerado INT
)
BEGIN
    INSERT INTO emprestimos(id_leitor, id_bibliotecario, data_prevista_devolucao)
    VALUES (p_id_leitor, p_id_bibliotecario, p_data_prevista);

    SET p_id_gerado = LAST_INSERT_ID();
END $$

DELIMITER $$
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

    INSERT INTO emprestimo_itens(id_emprestimo, id_livro, quantidade)
    VALUES (p_id_emprestimo, p_id_livro, p_qtd);

    UPDATE livros
    SET quantidade_disponivel = quantidade_disponivel - p_qtd
    WHERE id = p_id_livro;
END $$

/* 1. Campo de foto da capa no livro */
ALTER TABLE livros ADD COLUMN capa_arquivo VARCHAR(255) NULL AFTER isbn;

/* ex.: salva "capas/9788535902774.jpg" (caminho relativo em wwwroot) */


DELIMITER $$

DROP PROCEDURE IF EXISTS sp_livro_obter $$
CREATE PROCEDURE sp_livro_obter (IN p_id INT)
BEGIN
    SELECT id, titulo, autor, editora, genero, ano, isbn,
           quantidade_total, quantidade_disponivel, criado_em
    FROM livros
    WHERE id = p_id;
END $$

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_livro_atualizar $$
CREATE PROCEDURE sp_livro_atualizar (
    IN p_id INT, IN p_titulo VARCHAR(200), IN p_autor INT, IN p_editora INT,
    IN p_genero INT, IN p_ano SMALLINT, IN p_isbn VARCHAR(32), IN p_novo_total INT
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
        quantidade_total = p_novo_total,
        quantidade_disponivel = GREATEST(0, LEAST(p_novo_total, v_disp + (p_novo_total - v_total)))
    WHERE id = p_id;
END $$

DELIMITER $$
DROP PROCEDURE IF EXISTS sp_livro_excluir $$
CREATE PROCEDURE sp_livro_excluir (IN p_id INT)
BEGIN
    DELETE FROM livros WHERE id = p_id;
END $$

DELIMITER ;
/* 2. Leitor */
CREATE TABLE leitor (
    id_leitor INT PRIMARY KEY auto_increment,
    nomeLeitor VARCHAR(30),
    foto_leitor VARCHAR(255),
    criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

SELECT * FROM LEITOR;
SELECT * FROM EMPRESTIMOS;
SELECT * FROM EMPRESTIMO_ITENS;
/* 3. Empréstimo */
CREATE TABLE emprestimos (
    id INT PRIMARY KEY AUTO_INCREMENT,
    id_leitor INT NOT NULL,
    id_bibliotecario INT NOT NULL,
    data_emprestimo DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_prevista_devolucao DATE NOT NULL,
    data_devolucao_geral DATETIME NULL,
    status ENUM('Ativo','Finalizado','Parcial') NOT NULL DEFAULT 'Ativo'
);


/* 4. Itens do empréstimo */
CREATE TABLE emprestimo_itens (
    id INT PRIMARY KEY AUTO_INCREMENT,
    id_emprestimo INT NOT NULL,
    id_livro INT NOT NULL,
    quantidade INT NOT NULL DEFAULT 1,
    data_devolucao_item DATETIME NULL
);


/* inserts */

-- ============================================================
-- USUÁRIO ADMIN
-- ============================================================
INSERT INTO Usuarios (nome, email, senha_hash, role, ativo)
VALUES ('Admin', 'admin@biblioteca.com',
        '$2a$11$Q91fiPYPec73pUA4DKByXeSNOZ6TYn2ZY5jWSWpr57rkfUEyKjWq2',
        'Admin', 1);

-- ============================================================
-- EDITORAS
-- ============================================================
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

-- ============================================================
-- GÊNEROS
-- ============================================================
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

-- ============================================================
-- AUTORES
-- ============================================================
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

-- ============================================================
-- LIVROS
-- autor/editora/genero: IDs gerados pelos inserts acima
-- ============================================================
INSERT INTO livros (titulo, autor, editora, genero, ano, isbn, capa_arquivo, quantidade_total, quantidade_disponivel) VALUES
('Dom Casmurro',                              1,  1,  8, 1899, '9788535902778', 'capas/dom_casmurro.jpg',          5, 5),
('Memórias Póstumas de Brás Cubas',           1,  1,  8, 1881, '9788535902785', 'capas/memorias_postumas.jpg',     4, 4),
('A Hora da Estrela',                         2,  3,  8, 1977, '9788532511126', 'capas/a_hora_da_estrela.jpg',     4, 4),
('A Paixão Segundo G.H.',                     2,  3,  8, 1964, '9788532529145', 'capas/a_paixao_segundo_gh.jpg',   3, 3),
('Gabriela, Cravo e Canela',                  3,  2,  8, 1958, '9788501012432', 'capas/gabriela.jpg',              5, 5),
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
('Fahrenheit 451',                           23, 12,  2, 1953, '9788576572145', 'capas/fahrenheit_451.jpg',        5, 5);

select * from livros;

delete titulo from livros where id =