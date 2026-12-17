-- Disparador trg_partida_maquina_disponible
-- Impide registrar partidas en máquinas que no estén 'activo'.

CREATE OR REPLACE FUNCTION fn_validar_maquina_disponible()
RETURNS TRIGGER
AS $$
DECLARE
    v_maquina Maquina%ROWTYPE;
BEGIN
    -- Se consulta la máquina donde se quiere registrar la partida
    SELECT * INTO v_maquina
    FROM Maquina
    WHERE idMaquina = NEW.idMaquina;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La máquina % no existe.', NEW.idMaquina;
    END IF;

    -- Solo se puede jugar en máquinas activas
    IF v_maquina.EstadoMaquina <> 'activo' THEN
        RAISE EXCEPTION 'No se puede registrar la partida: la máquina % está en estado "%".',
                        NEW.idMaquina, v_maquina.EstadoMaquina;
    END IF;

    RETURN NEW;
END;
$$
LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_partida_maquina_disponible
BEFORE INSERT OR UPDATE OF idMaquina ON Partida
FOR EACH ROW
EXECUTE PROCEDURE fn_validar_maquina_disponible();