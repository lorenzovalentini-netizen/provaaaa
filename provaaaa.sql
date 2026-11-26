CREATE TABLE jogador (
    id_jogador SERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    senha TEXT NOT NULL,
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('ativo', 'banido', 'inativo'))
);

CREATE TABLE modalidade (
    id_modalidade SERIAL PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE,
    categoria VARCHAR(50) NOT NULL
);

CREATE TABLE partida (
    id_partida SERIAL PRIMARY KEY,
    id_jogador INT NOT NULL,
    id_modalidade INT NOT NULL,
    titulo VARCHAR(100) NOT NULL,
    data_agendamento TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('agendada', 'em andamento', 'finalizada', 'cancelada')),
    created_at TIMESTAMP,

    FOREIGN KEY (id_jogador)
        REFERENCES jogador(id_jogador),

    FOREIGN KEY (id_modalidade)
        REFERENCES modalidade(id_modalidade)
);

CREATE TABLE historico_partidas (
    id_historico SERIAL PRIMARY KEY,
    id_partida INT NOT NULL,
    acao VARCHAR(50) NOT NULL,
    data_log TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_partida)
        REFERENCES partida(id_partida)
);

INSERT INTO jogador (nickname, email, senha, status)
VALUES
('ShadowBR', 'shadow@email.com', '123456', 'ativo'),
('DragonX', 'dragon@email.com', 'abcdef', 'ativo'),
('NinjaPro', 'ninja@email.com', '987654', 'ativo');


INSERT INTO modalidade (nome, categoria)
VALUES
('League of Legends', 'MOBA'),
('Valorant', 'FPS'),
('Counter Strike 2', 'FPS');


INSERT INTO partida
(id_jogador, id_modalidade, titulo, data_agendamento, status)
VALUES
(1, 1, 'ShadowBR vs DragonX',
 CURRENT_TIMESTAMP + INTERVAL '2 days', 'agendada'),

(2, 2, 'DragonX vs NinjaPro',
 CURRENT_TIMESTAMP + INTERVAL '5 days', 'agendada'),

(3, 3, 'NinjaPro vs ShadowBR',
 CURRENT_TIMESTAMP + INTERVAL '8 days', 'agendada');

 CREATE OR REPLACE FUNCTION fn_validar_partida()
RETURNS TRIGGER AS $$
DECLARE
    situacao VARCHAR(20);
BEGIN
    SELECT status
    INTO situacao
    FROM jogador
    WHERE id_jogador = NEW.id_jogador;

    IF situacao IS NULL THEN
        RAISE EXCEPTION 'Jogador não encontrado!';
    END IF;

    IF situacao <> 'ativo' THEN
        RAISE EXCEPTION 'Jogador não está ativo!';
    END IF;

    NEW.created_at := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_validar_partida
BEFORE INSERT ON partida
FOR EACH ROW
EXECUTE FUNCTION fn_validar_partida();

CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO historico_partidas
    (id_partida, acao)
    VALUES
    (NEW.id_partida, 'Partida cadastrada');

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_historico_partida
AFTER INSERT ON partida
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();

CREATE OR REPLACE FUNCTION fn_buscar_jogadores(
    p_termo TEXT
)
RETURNS TABLE (
    id_jogador INT,
    nickname VARCHAR(50),
    email VARCHAR(100),
    status VARCHAR(20)
)
AS $$
BEGIN
    RETURN QUERY
    SELECT
        j.id_jogador,
        j.nickname,
        j.email,
        j.status
    FROM jogador j
    WHERE
        j.nickname ILIKE '%' || p_termo || '%'
        OR j.email ILIKE '%' || p_termo || '%';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    j.nickname,
    p.titulo,
    m.categoria,
    p.data_agendamento,
    p.status
FROM partida p
INNER JOIN jogador j
    ON p.id_jogador = j.id_jogador
INNER JOIN modalidade m
    ON p.id_modalidade = m.id_modalidade;

	CREATE OR REPLACE VIEW vw_cronograma_partidas AS
SELECT
    p.id_partida,
    p.titulo,
    j.nickname,
    p.data_agendamento,
    p.status,
    (p.data_agendamento::DATE - CURRENT_DATE)
        AS dias_restantes
FROM partida p
INNER JOIN jogador j
    ON p.id_jogador = j.id_jogador
ORDER BY p.data_agendamento ASC;

SELECT * FROM fn_buscar_jogadores('Shadow');
SELECT * FROM vw_painel_principal;
SELECT *
FROM vw_cronograma_partidas
ORDER BY data_agendamento ASC;
SELECT * FROM jogador;
SELECT * FROM modalidade;
SELECT * FROM partida;
SELECT * FROM vw_cronograma_partidas;
SELECT * FROM fn_buscar_jogadores('Dragon');