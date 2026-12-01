-- Nome: Luiz Antonio Marcussi Neto
-- RA: 2035498

/* ==============================================================
TRABALHO FINAL | BANCO DE DADOS AVANÇADO | 4º TERMO BCC

Utilizando o banco de dados 'spotifalso', construa uma STORED PROCEDURE que receba o [id_musica] e o [id_album] de destino para transferir uma música de álbum.
Todo o fluxo deve funcionar de forma integrada seguindo estas orientações:

1. Movimentação Segura (Procedure + Transaction): Dentro de uma transação, atualize o álbum da música na tabela [musica]
e recalcule [qtd_musicas] e [duracao_total] na tabela [album] (somando no álbum novo e subtraindo do álbum antigo, caso a música já pertencesse a um álbum).

2. Registro Automático (Trigger): Crie uma tabela de logs e uma TRIGGER que, ao detectar a alteração na tabela [musica],
grave automaticamente o id da música, o título da música, o título do álbum antigo, o título do álbum novo e a data/hora da mudança.

3. Formatação do Log (Function): Crie uma FUNCTION para ser chamada dentro da TRIGGER, recebendo o [id_album] e retornando o título do álbum (ou o texto 'Single' caso o valor seja NULL).
============================================================== */

/* ==============================================================
Nome: Luiz Antonio Marcussi Neto
RA: 2035498
============================================================== */

/*
Por garantia e para evitar travamentos na hora de testar essa nova Trigger, exclua o banco de dados 'spotifalso' e o crie novamente utilizando os arquivos que estão no Moodle:
01 - Criação do banco de dados
02 - Povoando o banco de dados
Comando para excluir o banco: DROP DATABASE spotifalso;

As etapas de criação dos comandos estão todas comentadas logo abaixo para te orientar durante a construção do código.
Bons estudos :D
*/

USE Spotifalso;

/* =====================================================================
ETAPA 1: CRIAÇÃO DA TABELA DE LOGS
Execute o comando abaixo apenas uma vez, pois não é necessário criar a tabela uma única vez no banco de dados.
===================================================================== */
DROP TABLE IF EXISTS logs_alteracao_album;

CREATE TABLE logs_alteracao_album (
    id_log INT AUTO_INCREMENT PRIMARY KEY,
    id_musica INT NOT NULL,
    titulo_musica VARCHAR(100) NOT NULL,
    album_antigo VARCHAR(100) NOT NULL,
    album_novo VARCHAR(100) NOT NULL,
    data_alteracao DATETIME DEFAULT CURRENT_TIMESTAMP NOT NULL
);

/* =====================================================================
ETAPA 2: FUNCTION DE FORMATAÇÃO DO LOG
Crie uma FUNCTION que receba o [id_album] como parâmetro e retorne o [titulo] correspondente da tabela [album].
Regra: caso o ID seja NULL (Single), deve retornar o texto 'Single'.
===================================================================== */

DROP FUNCTION IF EXISTS TituloAlbum;

DELIMITER //

CREATE FUNCTION TituloAlbum(p_id_album INT)
RETURNS VARCHAR(100)
READS SQL DATA
BEGIN
    DECLARE v_titulo VARCHAR(100);

    IF p_id_album IS NULL THEN
        SET v_titulo = 'Single';
    ELSE
        SELECT titulo INTO v_titulo
        FROM album
        WHERE id_album = p_id_album
        LIMIT 1;
    END IF;

    RETURN v_titulo;
END //

DELIMITER ;

/* =====================================================================
ETAPA 3: TRIGGER DE REGISTRO AUTOMÁTICO
Crie uma TRIGGER disparada após qualquer atualização (AFTER UPDATE) na tabela [musica]. Ela deve inserir na tabela de logs:
id da música, título da música, título do álbum antigo, título do álbum novo (ambos usando a Function da Etapa 2) e data/hora atual.

Lembrando que as FUNCTIONS podem ser chamadas em praticamente qualquer lugar onde o SQL espera um valor ou uma expressão, como:
SELECT, WHERE, SET, ORDER BY, GROUP BY, HAVING, VALUES, IF, entr outros momentos
===================================================================== */

DROP TRIGGER IF EXISTS trg_log_alteracao_album;

DELIMITER //

CREATE TRIGGER trg_log_alteracao_album
AFTER UPDATE ON musica
FOR EACH ROW
BEGIN
    INSERT INTO logs_alteracao_album (id_musica, titulo_musica, album_antigo, album_novo, data_alteracao)
    VALUES (OLD.id_musica, NEW.titulo, TituloAlbum(OLD.id_album), TituloAlbum(NEW.id_album), NOW());
END //

DELIMITER ;

/* =====================================================================
ETAPA 4: STORED PROCEDURE COM TRANSACTION
Crie uma PROCEDURE que receba [id_musica] e [id_album] de destino.
1. Capture o álbum atual e a duração da música escolhida.
2. Dentro de uma TRANSACTION:
	- Subtraia 1 de [qtd_musicas] e a duração de [duracao_total] do álbum antigo (se houver).
	- Atualize o [id_album] da música na tabela [musica] (Trigger será disparada automaticamente nesse momento).
	- Some 1 em [qtd_musicas] e a duração em [duracao_total] no álbum novo.
3. Confirme a transação com COMMIT.
===================================================================== */

DROP PROCEDURE IF EXISTS TransferirMusicaAlbum;

DELIMITER //

CREATE PROCEDURE TransferirMusicaAlbum(p_id_musica INT, p_id_album INT)
BEGIN
    DECLARE v_id_album_antigo INT;
    DECLARE v_duracao INT;

    SELECT id_album, duracao INTO v_id_album_antigo, v_duracao
    FROM musica
    WHERE id_musica = p_id_musica
    LIMIT 1;

    START TRANSACTION;

        IF v_id_album_antigo IS NOT NULL THEN
            UPDATE album
            SET qtd_musicas = qtd_musicas - 1,
                duracao_total = duracao_total - v_duracao
            WHERE id_album = v_id_album_antigo;
        END IF;

        UPDATE musica
        SET id_album = p_id_album
        WHERE id_musica = p_id_musica;

        UPDATE album
        SET qtd_musicas = qtd_musicas + 1,
            duracao_total = duracao_total + v_duracao
        WHERE id_album = p_id_album;

    COMMIT;

END //

DELIMITER ;

/* =====================================================================
ETAPA 5: TESTES E VALIDAÇÃO
Execute dois testes chamando a Procedure:
1. Mover um Single (id_album NULL) para um álbum existente.
2. Mover uma música que já pertence a um álbum para outro álbum.
Por fim, consulte as tabelas [album] e [logs_alteracao_album] para ver se os valores foram atualizados e inseridos corretamente.
===================================================================== */

SELECT id_musica, titulo, duracao, id_album FROM musica WHERE id_musica = 124;
SELECT id_album, titulo, qtd_musicas, duracao_total FROM album WHERE id_album IN (1, 2);

CALL TransferirMusicaAlbum(124, 1);

SELECT id_musica, titulo, duracao, id_album FROM musica WHERE id_musica = 124;
SELECT id_album, titulo, qtd_musicas, duracao_total FROM album WHERE id_album IN (1, 2);

CALL TransferirMusicaAlbum(124, 2);

SELECT id_musica, titulo, duracao, id_album FROM musica WHERE id_musica = 124;
SELECT id_album, titulo, qtd_musicas, duracao_total FROM album WHERE id_album IN (1, 2);

SELECT * FROM album;
SELECT * FROM logs_alteracao_album;
