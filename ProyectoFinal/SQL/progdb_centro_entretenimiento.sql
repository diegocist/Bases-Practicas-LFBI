------------------------- DISPARADORES -------------------------

-- Disparador trg_partida_maquina_disponible
-- Impide registrar partidas en máquinas que no estén 'activo'.
-- Se ejecuta antes de insertar una partida o de cambiar su máquina; se usa un
-- disparador porque el estado está en Maquina y un CHECK no puede consultarlo.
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


-- Disparador valida_administrar
-- Verifica que los atributos de dirección y cédula coincidan con las llaves foráneas
CREATE OR REPLACE FUNCTION valida_administrar()
RETURNS TRIGGER AS $$
DECLARE
    v_cedula_gerente VARCHAR(20);
    v_sucursal RECORD;
BEGIN
    -- Se obtiene la cédula asociada al CURP
    SELECT Cedula INTO v_cedula_gerente
    FROM Gerente
    WHERE CURP = NEW.CURP;

    -- Se valida la existencia del gerente adicionalmente a la restricción del FK
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El gerente con CURP % no existe.', NEW.CURP;
    END IF;

    -- Se verifica la coincidencia
    IF NEW.Cedula IS DISTINCT FROM v_cedula_gerente THEN
        RAISE EXCEPTION 'La cédula (%) no coincide con la registrada para el gerente con CURP % (%).',
            NEW.Cedula, NEW.CURP, v_cedula_gerente;
    END IF;

    -- Se obtienen los datos de la sucursal
    SELECT Telefono, Nombre, Colonia, Estado, Calle, NumExterior, NumInterior
    INTO v_sucursal
    FROM Sucursal
    WHERE idSucursal = NEW.idSucursal;

    -- Se valida existencia de la sucursal adicionalmente a la restricción del FK
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La sucursal con ID % no existe.', NEW.idSucursal;
    END IF;

    -- Se verifica la coincidencia
    IF 
        NEW.Telefono IS DISTINCT FROM v_sucursal.Telefono OR
        NEW.Nombre IS DISTINCT FROM v_sucursal.Nombre OR
        NEW.Colonia IS DISTINCT FROM v_sucursal.Colonia OR
        NEW.Estado IS DISTINCT FROM v_sucursal.Estado OR
        NEW.Calle IS DISTINCT FROM v_sucursal.Calle OR
        NEW.NumExterior IS DISTINCT FROM v_sucursal.NumExterior OR
        NEW.NumInterior IS DISTINCT FROM v_sucursal.NumInterior THEN
            RAISE EXCEPTION 'La dirección proporcionada no coincide con la registrada para la sucursal %.',
                NEW.idSucursal;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_administrar
BEFORE INSERT OR UPDATE ON Administrar
FOR EACH ROW
EXECUTE FUNCTION valida_administrar();

------------------ PROCEDIMIENTOS ALMACENADOS ------------------

-- Procedimiento registrar_juego_y_maquinas
-- Registra un juego en Juego y en su tabla hija según la categoría,
-- e instala el número indicado de máquinas en la sucursal elegida.

CREATE OR REPLACE PROCEDURE registrar_juego_y_maquinas(
    p_nombre VARCHAR(50),
    p_costo INT,
    p_categoria INT,
    p_idSucursal INT,
    p_numMaquinas INT DEFAULT 1,
    p_estadoInicial VARCHAR(20) DEFAULT 'activo'
)
AS $$
DECLARE
    v_sucursal Sucursal%ROWTYPE;
    v_idJuego INT;
    v_categoria VARCHAR(20);
    v_i INT;
BEGIN
    IF p_nombre IS NULL OR p_nombre = '' THEN
        RAISE EXCEPTION 'El nombre del juego no puede estar vacío.';
    END IF;

    IF p_costo IS NULL OR p_costo <= 0 OR p_costo % 10 <> 0 THEN
        RAISE EXCEPTION 'El costo % no es válido: debe ser mayor a 0 y múltiplo de 10.', p_costo;
    END IF;

    IF p_categoria IS NULL OR p_categoria NOT IN (0, 1, 2, 3) THEN
        RAISE EXCEPTION 'La categoría % no es válida (0: Disparos, 1: Destreza, 2: Ritmo, 3: Velocidad).', p_categoria;
    END IF;

    IF p_numMaquinas IS NULL OR p_numMaquinas <= 0 THEN
        RAISE EXCEPTION 'La cantidad de máquinas (%) debe ser mayor a 0.', p_numMaquinas;
    END IF;

    IF p_estadoInicial IS NULL OR p_estadoInicial NOT IN ('activo', 'fuera de servicio', 'mantenimiento') THEN
        RAISE EXCEPTION 'El estado inicial "%" no es válido.', p_estadoInicial;
    END IF;

    -- Se verifica que exista la sucursal
    SELECT * INTO v_sucursal
    FROM Sucursal
    WHERE idSucursal = p_idSucursal;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La sucursal % no existe.', p_idSucursal;
    END IF;

    -- Se inserta el juego y se guarda el id generado
    INSERT INTO Juego (Nombre, Costo, Categoria)
    VALUES (p_nombre, p_costo, p_categoria)
    RETURNING idJuego INTO v_idJuego;

    -- Se inserta en la subclase correspondiente con sus puntos por regla del negocio
    IF p_categoria = 0 THEN
        v_categoria := 'Disparos';
        INSERT INTO Disparos (idJuego, PuntosPorAcierto)
        VALUES (v_idJuego, 1);
    ELSIF p_categoria = 1 THEN
        v_categoria := 'Destreza';
        INSERT INTO Destreza (idJuego, PuntosPorAcierto)
        VALUES (v_idJuego, 1);
    ELSIF p_categoria = 2 THEN
        v_categoria := 'Ritmo';
        INSERT INTO Ritmo (idJuego, PuntosTop5)
        VALUES (v_idJuego, 20);
    ELSIF p_categoria = 3 THEN
        v_categoria := 'Velocidad';
        INSERT INTO Velocidad (idJuego, PuntosTop5)
        VALUES (v_idJuego, 20);
    END IF;

    -- Se registran las máquinas en la sucursal
    FOR v_i IN 1..p_numMaquinas LOOP
        INSERT INTO Maquina (idSucursal, idJuego, EstadoMaquina)
        VALUES (p_idSucursal, v_idJuego, p_estadoInicial);
    END LOOP;

    RAISE NOTICE 'Se registró el juego % ("%", categoría %, costo $%) con % máquina(s) en la sucursal %.',
                 v_idJuego, p_nombre, v_categoria, p_costo, p_numMaquinas, v_sucursal.Nombre;
END;
$$
LANGUAGE plpgsql;

COMMENT ON PROCEDURE registrar_juego_y_maquinas(VARCHAR, INT, INT, INT, INT, VARCHAR) IS
'Procedimiento que registra un juego en Juego y su subclase, e instala las máquinas indicadas en una sucursal.';

/* Prueba registrar_juego_y_maquinas
SELECT setval(pg_get_serial_sequence('juego', 'idjuego'), COALESCE((SELECT MAX(idJuego) FROM Juego), 1));
SELECT setval(pg_get_serial_sequence('maquina', 'idmaquina'), COALESCE((SELECT MAX(idMaquina) FROM Maquina), 1));

BEGIN;

CALL registrar_juego_y_maquinas('Dance Revolution X', 30, 2, 1, 3, 'activo');

SELECT j.idJuego, j.Nombre, j.Costo, j.Categoria, r.PuntosTop5,
       COUNT(m.idMaquina) AS maquinas_instaladas
FROM Juego j
JOIN Ritmo r ON j.idJuego = r.idJuego
JOIN Maquina m ON j.idJuego = m.idJuego
WHERE j.Nombre = 'Dance Revolution X'
GROUP BY j.idJuego, j.Nombre, j.Costo, j.Categoria, r.PuntosTop5;

ROLLBACK;
*/


-- Procedimiento reabastecer_premio_sucursal
-- Registra o acumula las unidades recibidas de un premio en Almacenamiento
-- para una sucursal y fecha dadas, mostrando su categoría por puntos.

CREATE OR REPLACE PROCEDURE reabastecer_premio_sucursal(
    p_idSucursal INT,
    p_idPremio INT,
    p_cantidadRecibida INT,
    p_fechaRotacion DATE DEFAULT CURRENT_DATE
)
AS $$
DECLARE
    v_sucursal Sucursal%ROWTYPE;
    v_premio Premio%ROWTYPE;
    v_fecha DATE;
    v_cantidad_actual INT;
    v_cantidad_final INT;
    v_categoria_puntos VARCHAR(35);
BEGIN
    v_fecha := COALESCE(p_fechaRotacion, CURRENT_DATE);

    -- Se verifica que existan la sucursal y el premio
    SELECT * INTO v_sucursal
    FROM Sucursal
    WHERE idSucursal = p_idSucursal;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La sucursal % no existe.', p_idSucursal;
    END IF;

    SELECT * INTO v_premio
    FROM Premio
    WHERE idPremio = p_idPremio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El premio % no existe.', p_idPremio;
    END IF;

    IF p_cantidadRecibida IS NULL OR p_cantidadRecibida <= 0 THEN
        RAISE EXCEPTION 'La cantidad recibida (%) debe ser mayor a 0.', p_cantidadRecibida;
    END IF;

    IF v_fecha > CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de rotación (%) no puede ser futura.', v_fecha;
    END IF;

    -- Categoría del premio según su costo en puntos
    IF v_premio.CostoPuntos BETWEEN 20 AND 1000 THEN
        v_categoria_puntos := 'Premios Bajos';
    ELSIF v_premio.CostoPuntos BETWEEN 1001 AND 3999 THEN
        v_categoria_puntos := 'Premios Medios';
    ELSIF v_premio.CostoPuntos >= 4000 THEN
        v_categoria_puntos := 'Premios Grandes';
    ELSE
        v_categoria_puntos := 'Menor al mínimo de canje';
    END IF;

    -- Si ya hay un registro ese mismo día se acumula la cantidad; si no, se inserta
    SELECT CantidadRecibida INTO v_cantidad_actual
    FROM Almacenamiento
    WHERE idSucursal = p_idSucursal
      AND idPremio = p_idPremio
      AND FechaRotacion = v_fecha;

    IF FOUND THEN
        v_cantidad_final := v_cantidad_actual + p_cantidadRecibida;

        UPDATE Almacenamiento
        SET CantidadRecibida = v_cantidad_final
        WHERE idSucursal = p_idSucursal
          AND idPremio = p_idPremio
          AND FechaRotacion = v_fecha;

        RAISE NOTICE 'Se agregaron % unidades de "%" (%) en la sucursal %. Total del %: %.',
                     p_cantidadRecibida, v_premio.Nombre, v_categoria_puntos,
                     v_sucursal.Nombre, v_fecha, v_cantidad_final;
    ELSE
        INSERT INTO Almacenamiento (idSucursal, idPremio, FechaRotacion, CantidadRecibida)
        VALUES (p_idSucursal, p_idPremio, v_fecha, p_cantidadRecibida);

        RAISE NOTICE 'Se registró el ingreso de % unidades de "%" (%) en la sucursal % el %.',
                     p_cantidadRecibida, v_premio.Nombre, v_categoria_puntos,
                     v_sucursal.Nombre, v_fecha;
    END IF;
END;
$$
LANGUAGE plpgsql;

COMMENT ON PROCEDURE reabastecer_premio_sucursal(INT, INT, INT, DATE) IS
'Procedimiento que inserta o acumula ingresos de premios en Almacenamiento por sucursal y fecha.';

/* Prueba reabastecer_premio_sucursal
BEGIN;

CALL reabastecer_premio_sucursal(1, 1, 25, CURRENT_DATE);
CALL reabastecer_premio_sucursal(1, 1, 15, CURRENT_DATE);

SELECT a.idSucursal, s.Nombre AS sucursal, a.idPremio, p.Nombre AS premio,
       p.CostoPuntos, a.FechaRotacion, a.CantidadRecibida
FROM Almacenamiento a
JOIN Sucursal s ON a.idSucursal = s.idSucursal
JOIN Premio p ON a.idPremio = p.idPremio
WHERE a.idSucursal = 1 AND a.idPremio = 1 AND a.FechaRotacion = CURRENT_DATE;

ROLLBACK;
*/

-- Procedimiento cambiar_estado_tarjeta
-- Cambia el estado de una tarjeta a Activa, Bloqueada o Cancelada.
-- Una tarjeta Cancelada no puede cambiar de estado.
CREATE OR REPLACE PROCEDURE cambiar_estado_tarjeta(
    p_id_tarjeta   INT,
    p_nuevo_estado VARCHAR(30)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_actual VARCHAR(30);
BEGIN
    IF p_nuevo_estado NOT IN ('Activa', 'Bloqueada', 'Cancelada') THEN
        RAISE EXCEPTION 'Estado inválido: %', p_nuevo_estado;
    END IF;

    SELECT Estado INTO v_estado_actual
    FROM Tarjeta
    WHERE idTarjeta = p_id_tarjeta
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La tarjeta % no existe', p_id_tarjeta;
    END IF;

    IF v_estado_actual = 'Cancelada' THEN
        RAISE EXCEPTION 'La tarjeta % está cancelada y no puede cambiar de estado', p_id_tarjeta;
    END IF;

    UPDATE Tarjeta
    SET Estado = p_nuevo_estado
    WHERE idTarjeta = p_id_tarjeta;
END;
$$;