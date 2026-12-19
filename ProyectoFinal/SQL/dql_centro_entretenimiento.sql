-- Consulta 1.
-- Identifica a los 10 técnicos con más reparaciones de cada especialidad, junto con las máquinas distintas que han atendido,
-- el número de certificaciones que tienen y la fecha de su última reparación.
-- Los técnicos con el mismo número de reparaciones comparten lugar, por lo que una especialidad puede tener más de 10 filas.
SELECT te.Especialidad,
       e.CURP,
       e.Nombre,
       e.ApellidoPaterno,
       rep.total_reparaciones,
       rep.maquinas_distintas,
       COALESCE(cer.certificaciones, 0) AS certificaciones,
       rep.ultima_reparacion,
       -- Lugar del técnico en su especialidad: 1 más el número de compañeros de la misma
       -- especialidad que tienen más reparaciones que él.
       1 + (SELECT COUNT(*)
            FROM Tecnico te2
            JOIN (SELECT CURP, COUNT(*) AS total
                  FROM Reparar
                  GROUP BY CURP) r2 ON r2.CURP = te2.CURP
            WHERE te2.Especialidad = te.Especialidad
              AND r2.total > rep.total_reparaciones) AS lugar_en_especialidad
FROM Tecnico te
JOIN Empleado e ON e.CURP = te.CURP
JOIN (
      -- Subconsulta para obtener, por técnico, el total de reparaciones, las máquinas distintas
      -- que atendió y la fecha de su última reparación.
      SELECT CURP,
             COUNT(*) AS total_reparaciones,
             COUNT(DISTINCT idMaquina) AS maquinas_distintas,
             MAX(Fecha) AS ultima_reparacion
      FROM Reparar
      GROUP BY CURP) rep ON rep.CURP = te.CURP
LEFT JOIN (
           -- Subconsulta para contar las certificaciones de cada técnico; se usa LEFT JOIN
           -- para no perder a los técnicos que no tienen ninguna.
           SELECT CURP, COUNT(*) AS certificaciones
           FROM Certificacion
           GROUP BY CURP) cer ON cer.CURP = te.CURP
-- Solo se conservan los técnicos que ocupan del lugar 1 al 10 de su especialidad.
WHERE 1 + (SELECT COUNT(*)
           FROM Tecnico te2
           JOIN (SELECT CURP, COUNT(*) AS total
                 FROM Reparar
                 GROUP BY CURP) r2 ON r2.CURP = te2.CURP
           WHERE te2.Especialidad = te.Especialidad
             AND r2.total > rep.total_reparaciones) <= 10
ORDER BY te.Especialidad, lugar_en_especialidad, rep.maquinas_distintas DESC, e.CURP;

-- Consulta 2.
-- Identifica los premios que se han canjeado en mayor cantidad que las unidades recibidas en los almacenes, para saber cuáles reabastecer primero.
-- Un premio sin entradas en almacén o sin canjes se considera con 0 unidades, y el faltante es la diferencia entre canjeadas y recibidas.
SELECT p.idPremio,
       p.Nombre,
       p.CategoriaEdad,
       p.CostoPuntos,
       COALESCE(r.recibidas, 0) AS unidades_recibidas,
       COALESCE(c.canjeadas, 0) AS unidades_canjeadas,
       COALESCE(c.canjeadas, 0) - COALESCE(r.recibidas, 0) AS unidades_faltantes
FROM Premio p
LEFT JOIN (
           -- Subconsulta para sumar las unidades recibidas de cada premio
           -- en los almacenes de todas las sucursales.
           SELECT idPremio, SUM(CantidadRecibida) AS recibidas
           FROM Almacenamiento
           GROUP BY idPremio) r ON r.idPremio = p.idPremio
LEFT JOIN (
           -- Subconsulta para sumar las unidades canjeadas de cada premio.
           SELECT idPremio, SUM(Cantidad) AS canjeadas
           FROM Incluir
           GROUP BY idPremio) c ON c.idPremio = p.idPremio
-- Solo se conservan los premios con más unidades canjeadas que recibidas.
WHERE COALESCE(c.canjeadas, 0) > COALESCE(r.recibidas, 0)
ORDER BY unidades_faltantes DESC, p.idPremio;

-- Consulta 3.
-- Clasifica a los gerentes por el monto total en recargas dentro de la sucursales que administran durante 2025
SELECT
    RANK() OVER (ORDER BY r.MontoTotal DESC) AS Posicion,
    r.*
FROM (
    SELECT 
        g.CURP,
        CONCAT(e.Nombre, ' ', e.ApellidoPaterno, ' ', e.ApellidoMaterno) AS NombreGerente,
        s.Nombre AS SucursalAdministrada,
        COALESCE(SUM(r.Monto), 0.00) AS MontoTotal
    FROM Gerente g
    JOIN Empleado e
        ON g.CURP = e.CURP
    JOIN Administrar a
        ON g.CURP = a.CURP
    JOIN Sucursal s
        ON a.idSucursal = s.idSucursal
    LEFT JOIN (
        SELECT *
        FROM Recarga
        WHERE Fecha >= '2025-01-01' 
        AND Fecha < '2026-01-01'
    ) r
        ON s.idSucursal = r.idSucursal 
    GROUP BY 
        g.CURP, 
        g.Cedula, 
        e.Nombre, 
        e.ApellidoPaterno, 
        e.ApellidoMaterno, 
        s.Nombre
    ORDER BY MontoTotal DESC
) r;

-- Consulta 4.
-- Consulta los porcentajes de género que componen a cada jugador de una partida en la sucursal con más partidas del último mes
SELECT 
    c.idCliente,
    CONCAT(c.Nombre, ' ', c.ApellidoPaterno, COALESCE(' ' || c.ApellidoMaterno, '')) AS NombreCliente,
    COALESCE(SUM(r.Monto) FILTER (WHERE EXTRACT(YEAR FROM r.Fecha) = 2024), 0.00) AS Gasto2023,
    COALESCE(SUM(r.Monto) FILTER (WHERE EXTRACT(YEAR FROM r.Fecha) = 2024), 0.00) AS Gasto2024,
    COALESCE(SUM(r.Monto) FILTER (WHERE EXTRACT(YEAR FROM r.Fecha) = 2025), 0.00) AS Gasto2025,
    COALESCE(SUM(r.Monto) FILTER (WHERE EXTRACT(YEAR FROM r.Fecha) = 2026), 0.00) AS Gasto2026,
    COALESCE(SUM(r.Monto) FILTER (WHERE EXTRACT(YEAR FROM r.Fecha) IN (2023, 2024, 2025, 2026)), 0.00) AS TotalPeriodo
FROM Cliente c
LEFT JOIN Registrar reg 
    ON c.idCliente = reg.idCliente
LEFT JOIN Recarga r 
    ON reg.idTarjeta = r.idTarjeta
GROUP BY 
    c.idCliente, 
    c.Nombre, 
    c.ApellidoPaterno, 
    c.ApellidoMaterno
ORDER BY TotalPeriodo DESC;


-- Consulta 5.
-- Identifica a los empleados cuyo salario supera el promedio de los salarios de la sucursal donde trabajan.
SELECT e.CURP,
       e.Nombre,
       e.ApellidoPaterno,
       t.idSucursal,
       t.Salario
FROM Empleado e
-- Une cada fila de Empleado con sus filas de Trabajar (Solo quedan empleados que trabajan actualmente)
JOIN Trabajar t ON t.CURP = e.CURP
-- Solo se conservan las filas cuyo salario sea mayor que el promedio de su sucursal.
WHERE t.Salario > (
    -- Subconsulta
    -- Para cada fila de t se calcula el promedio de salarios de la sucursal de la fila actual (que depende de t.idSucursal).
    SELECT AVG(t2.Salario)
    FROM Trabajar t2
    WHERE t2.idSucursal = t.idSucursal
)
ORDER BY t.idSucursal, t.Salario DESC;

-- Consulta 6.
-- Identifica a los clientes cuya tarjeta está activa y que no aparecen en ninguna partida.
SELECT c.idCliente,
       c.Nombre,
       c.ApellidoPaterno,
       t.idTarjeta
FROM Cliente c
-- Une a cada cliente con su tarjeta.
JOIN Registrar r ON r.idCliente = c.idCliente
-- Obtiene el estado de la tarjeta en registrar.
JOIN Tarjeta t ON t.idTarjeta = r.idTarjeta
-- Si la tarjeta esta actica y la subconsulta NO devuelve filas conservamos la tarjeta.
WHERE t.Estado = 'Activa'
  -- Busca partidas las de esa tarjeta. Si existe al menos una, la tarjeta se descarta.
  AND NOT EXISTS (
      SELECT 1
      FROM Partida pa
      WHERE pa.idTarjeta = t.idTarjeta
  )
ORDER BY c.ApellidoPaterno, c.Nombre;


-- Consulta 7.
-- Compara los ingresos por recargas contra la nómina total de cada sucursal
-- y calcula su balance operativo para evaluar si cubren sus costos de personal.
SELECT s.idSucursal,
       s.Nombre AS sucursal,
       s.Estado,
       COALESCE(nom.total_empleados, 0) AS total_empleados,
       ROUND(COALESCE(nom.nomina_total, 0)::NUMERIC, 2) AS nomina_total,
       ROUND(COALESCE(rec.ingresos_recargas, 0)::NUMERIC, 2) AS ingresos_recargas,
       ROUND((COALESCE(rec.ingresos_recargas, 0)
              - COALESCE(nom.nomina_total, 0))::NUMERIC, 2) AS balance_operativo
FROM Sucursal s
LEFT JOIN (
    -- Subconsulta para obtener el total de empleados y el costo total de nómina
    -- registrados en cada sucursal.
    SELECT idSucursal,
           COUNT(*) AS total_empleados,
           SUM(Salario) AS nomina_total
    FROM Trabajar
    GROUP BY idSucursal
) nom ON nom.idSucursal = s.idSucursal
LEFT JOIN (
    -- Subconsulta para calcular el monto total recaudado por recargas
    -- en cada sucursal.
    SELECT idSucursal,
           SUM(Monto) AS ingresos_recargas
    FROM Recarga
    GROUP BY idSucursal
) rec ON rec.idSucursal = s.idSucursal
ORDER BY balance_operativo DESC, ingresos_recargas DESC, s.idSucursal;

-- Consulta 8.
-- Identifica las horas con menor cantidad de partidas dentro del horario de apertura
-- de cada sucursal y las compara con su hora pico, para detectar franjas de baja afluencia.
WITH partidas_por_hora AS (
    -- Subconsulta para contar las partidas jugadas por hora en cada sucursal
    -- dentro de su horario de funcionamiento registrado en DiaApertura.
    SELECT m.idSucursal,
           EXTRACT(HOUR FROM p.HoraFin)::INT AS hora,
           COUNT(*) AS partidas
    FROM Partida p
    JOIN Maquina m ON m.idMaquina = p.idMaquina
    WHERE EXISTS (
        -- Subconsulta para verificar que la hora de fin de la partida
        -- se encuentre dentro del horario de apertura de la sucursal.
        SELECT 1
        FROM DiaApertura da
        WHERE da.idSucursal = m.idSucursal
          AND p.HoraFin >= da.HoraApertura
          AND p.HoraFin <  da.HoraCierre
    )
    GROUP BY m.idSucursal, EXTRACT(HOUR FROM p.HoraFin)::INT
)
SELECT s.idSucursal,
       s.Nombre AS sucursal,
       s.Estado,
       STRING_AGG(ph.hora::TEXT || ':00', ', ' ORDER BY ph.hora) AS horas_valle,
       r.min_partidas AS partidas_valle,
       r.max_partidas AS partidas_pico
FROM partidas_por_hora ph
JOIN (
    -- Subconsulta para obtener la cantidad mínima y máxima de partidas por hora
    -- registradas en cada sucursal.
    SELECT idSucursal,
           MIN(partidas) AS min_partidas,
           MAX(partidas) AS max_partidas
    FROM partidas_por_hora
    GROUP BY idSucursal
) r ON r.idSucursal = ph.idSucursal
   AND r.min_partidas = ph.partidas
JOIN Sucursal s ON s.idSucursal = ph.idSucursal
GROUP BY s.idSucursal, s.Nombre, s.Estado, r.min_partidas, r.max_partidas
ORDER BY (r.max_partidas - r.min_partidas) DESC, r.max_partidas DESC, s.idSucursal;

-- Consulta 9.
-- Identifica los premios con un abastecimiento mayor y una cantidad de canjes menor o igual 
-- respecto al promedio de su propia sucursal, así como las sucursales que registran el mayor 
-- número de canjes para cada premio.
SELECT s1.idSucursal AS idSucursalOrigen,
       s1.Nombre AS SucursalOrigen,
       p.idPremio,
       p.Nombre AS PremioARotar,
       abasto.TotalAbastecimiento AS Abastecimiento,
       GREATEST(canjeado.TotalCanjeado, 0) AS CanjesRecibidos,
       abasto.TotalAbastecimiento - GREATEST(canjeado.TotalCanjeado, 0) AS StockSobranteOrigen,
       s2.idSucursal AS idSucursalDestino,
       s2.Nombre AS SucursalDestino
FROM Sucursal AS s1
JOIN (
   --Calculo del abastecimiento total de cada premio por sucursal.
   SELECT idSucursal, idPremio, SUM(CantidadRecibida) AS TotalAbastecimiento
   FROM Almacenamiento
   GROUP BY idSucursal, idPremio
   HAVING SUM(CantidadRecibida) > 0
) AS abasto
ON abasto.idSucursal = s1.idSucursal
JOIN Premio AS p ON abasto.idPremio = p.idPremio
LEFT JOIN (
   --Calculo de los canjes totales por cada premio abastecido
   SELECT ca.idSucursal, inc.idPremio, SUM(inc.Cantidad) AS TotalCanjeado
   FROM Canje AS ca
   JOIN Incluir AS inc ON ca.idCanje = inc.idCanje
   GROUP BY ca.idSucursal, inc.idPremio
) AS canjeado ON abasto.idSucursal = canjeado.idSucursal
       AND abasto.idPremio = canjeado.idPremio       
JOIN (
   -- Calculo del promedio de abastecimiento y de canjes de todos los premios de cada sucursal
   SELECT e2.idSucursal,
          AVG(e2.TotalAbastecido) AS PromAbastecido,
          AVG(GREATEST(s2.TotalCanjeado, 0)) AS PromCanjeado
   FROM (
       SELECT idSucursal, idPremio, SUM(CantidadRecibida) AS TotalAbastecido
       FROM Almacenamiento
       GROUP BY idSucursal, idPremio
       HAVING SUM(CantidadRecibida) > 0
   ) AS e2
   LEFT JOIN (
       SELECT ca2.idSucursal, inc2.idPremio, SUM(inc2.Cantidad) AS TotalCanjeado
       FROM Canje AS ca2
       JOIN Incluir AS inc2 ON ca2.idCanje = inc2.idCanje
       GROUP BY ca2.idSucursal, inc2.idPremio
   ) AS s2 ON e2.idSucursal = s2.idSucursal
          AND e2.idPremio = s2.idPremio
   GROUP BY e2.idSucursal
) AS prom ON abasto.idSucursal = prom.idSucursal
LEFT JOIN (
   -- Calculo de la sucursal con mas canjes de cada premio
	SELECT c1.idPremio, c1.idSucursal, c1.TotalCanjeado
   	FROM (
        SELECT ca3.idSucursal, inc3.idPremio, SUM(inc3.Cantidad) AS TotalCanjeado
       	FROM Canje AS ca3
       	JOIN Incluir AS inc3 ON ca3.idCanje = inc3.idCanje
       	GROUP BY ca3.idSucursal, inc3.idPremio
   	) AS c1
   	JOIN (
       SELECT idPremio, MAX(TotalCanjeado) AS MaxCanjes
       FROM (
           SELECT ca4.idSucursal, inc4.idPremio, SUM(inc4.Cantidad) AS TotalCanjeado
           FROM Canje AS ca4
           JOIN Incluir AS inc4 ON ca4.idCanje = inc4.idCanje
           GROUP BY ca4.idSucursal, inc4.idPremio
       ) AS c2
       GROUP BY idPremio
   ) AS mx ON c1.idPremio = mx.idPremio
          AND c1.TotalCanjeado = mx.MaxCanjes
) AS destino
 ON destino.idPremio = abasto.idPremio
AND destino.idSucursal <> abasto.idSucursal
AND destino.TotalCanjeado > GREATEST(canjeado.TotalCanjeado, 0)
--Recuperacion del nombre de cada sucursal.
LEFT JOIN Sucursal AS s2 ON destino.idSucursal = s2.idSucursal
--Filtramos a las tuplas con problemas de almacenamiento
WHERE abasto.TotalAbastecimiento > prom.PromAbastecido
 AND GREATEST(canjeado.TotalCanjeado, 0) <= prom.PromCanjeado
ORDER BY s1.idSucursal ASC;

-- Consulta 10.
-- Obtiene las máquinas con dos o más reparaciones dentro de un intervalo de 60 días 
-- durante los últimos dos años registrados.
SELECT m.idMaquina,
      s.Nombre AS Sucursal,
      j.Nombre AS Juego,
      m.EstadoMaquina,
      MAX(numreparaciones.CantidadReparaciones) AS CTReparaciones
FROM Maquina AS m
JOIN Sucursal AS s ON s.idSucursal = m.idSucursal
JOIN Juego AS j ON j.idJuego = m.idJuego
JOIN (
   -- Subconsulta para obtener el numero de reparaciones de las maquinas  en los 60 dias siguientes a cada fecha de reparacion
   -- durante los últimos dos años registrados.
   SELECT es.idMaquina,
          es.Fecha,
          COUNT(*) AS CantidadReparaciones
   FROM (
   	   -- Subconsulta para obtener las fechas distintas de reparaciones de cada maquina 
   	   -- durante los últimos dos años registrados.
       SELECT DISTINCT idMaquina, Fecha
       FROM Reparar
       WHERE Fecha BETWEEN (SELECT MAX(Fecha) FROM Reparar) - INTERVAL '2 YEAR'
                AND (SELECT MAX(Fecha) FROM Reparar)
   ) AS es
   JOIN Reparar AS es2
     ON es.idMaquina = es2.idMaquina
    AND es2.Fecha BETWEEN es.Fecha AND es.Fecha + INTERVAL '60 DAYS'
   GROUP BY es.idMaquina, es.Fecha
   HAVING COUNT(*) >= 2
) AS numreparaciones ON numreparaciones.idMaquina = m.idMaquina
GROUP BY m.idMaquina, s.Nombre, j.Nombre, m.EstadoMaquina
ORDER BY CTReparaciones DESC, idMaquina ASC;


-- Consulta 11.
-- Obtiene los clientes con una tarjeta activa y sin actividad durante los últimos 90 días 
-- respecto a la última actividad registrada en la base de datos.
SELECT c.idCliente,
       c.Nombre,
       c.ApellidoPaterno,
       c.ApellidoMaterno,
       r.idTarjeta,
       ultima.FechaUltimaActividad
FROM Cliente AS c
JOIN Registrar AS r ON c.idCliente = r.idCliente
JOIN Tarjeta AS t ON r.idTarjeta = t.idTarjeta
LEFT JOIN (
	-- Subconsulta para recuperar la fecha de la ultima actividad de cada tarjeta
    SELECT idTarjeta, MAX(Fecha) AS FechaUltimaActividad
    FROM (
        SELECT idTarjeta, FechaPartida AS Fecha FROM Partida
        UNION ALL
        SELECT idTarjeta, Fecha FROM Recarga
        UNION ALL
        SELECT idTarjeta, Fecha FROM Canje
    ) AS actividad
    GROUP BY idTarjeta
) AS ultima ON r.idTarjeta = ultima.idTarjeta
WHERE t.Estado = 'Activa'
  AND (
      ultima.FechaUltimaActividad IS NULL
      OR ultima.FechaUltimaActividad < (
      	  -- Subconsulta para obtener la fecha de 90 dias antes de
      	  -- la actividad mas reciente registrada.
          SELECT MAX(Fecha) - INTERVAL '90 days'
          FROM (
              SELECT MAX(FechaPartida) AS Fecha FROM Partida
              UNION ALL
              SELECT MAX(Fecha) FROM Recarga
              UNION ALL
              SELECT MAX(Fecha) FROM Canje
          ) AS fechas
      )
  )
ORDER BY ultima.FechaUltimaActividad DESC;


-- Consulta 12.
-- Muestra el premio más canjeado de cada sucursal, junto con las unidades canjeadas del premio, 
-- el total de unidades canjeadas en la sucursal y el porcentaje que representa respecto a dicho total. 
SELECT s.idSucursal,
       s.Nombre AS Sucursal,
       p.idPremio,
       p.Nombre AS Premio,
       total.TotalCanjeado,
       totalps.TotalSucursal,
       (100.0 * total.TotalCanjeado / totalps.TotalSucursal)::NUMERIC(5,2) AS PorcentajeDelTotal
FROM (
	-- Calculo del total de unidades canjeadas por cada premio en cada sucursal
   SELECT c1.idSucursal,
          inc1.idPremio,
          SUM(inc1.Cantidad) AS TotalCanjeado
   FROM Canje AS c1
   JOIN Incluir AS inc1 ON c1.idCanje = inc1.idCanje
   GROUP BY c1.idSucursal, inc1.idPremio
) AS total
JOIN (
	-- Calculo del total de unidades canjeadas del premio mas canjeado y el total de unidades canjeadas en una sucursal.
   SELECT total2.idSucursal,
          MAX(total2.TotalCanjeado) AS MaxCanjes,
          SUM(total2.TotalCanjeado) AS TotalSucursal
   FROM (
       SELECT c2.idSucursal,
              inc2.idPremio,
              SUM(inc2.Cantidad) AS TotalCanjeado
       FROM Canje AS c2
       JOIN Incluir AS inc2 ON c2.idCanje = inc2.idCanje
       GROUP BY c2.idSucursal, inc2.idPremio
   ) AS total2
   GROUP BY total2.idSucursal
) AS totalps
 ON total.idSucursal = totalps.idSucursal
AND total.TotalCanjeado = totalps.MaxCanjes
-- Para recuperar el nombre de la sucursal
JOIN Sucursal AS s ON total.idSucursal = s.idSucursal
-- Para recuperar el nombre del premio
JOIN Premio AS p ON total.idPremio = p.idPremio
-- Ordenamos para mostrar a las sucursales con mas dependencia de un premio primero.
ORDER BY PorcentajeDelTotal DESC;


-- Consulta 13.
-- Obtiene la cantidad de máquinas activas, en mantenimiento y fuera de servicio de las sucursales  en donde el número 
-- de máquinas inactivas (en mantenimiento o fuera de servicio) supere al número de máquinas activas. 
SELECT s.idSucursal, 
	s.Nombre AS Sucursal,
	-- Se filtran y cuentan las maquinas de acuerdo a su estado
      COUNT(m.idMaquina) FILTER (WHERE m.EstadoMaquina = 'activo') AS Activas,
      COUNT(m.idMaquina) FILTER (WHERE m.EstadoMaquina = 'mantenimiento') AS Mantenimiento,
      COUNT(m.idMaquina) FILTER (WHERE m.EstadoMaquina = 'fuera de servicio') AS FueraDeServicio,
      COUNT(m.idMaquina) FILTER (WHERE m.EstadoMaquina IN ('mantenimiento', 'fuera de servicio')) AS TotalInactivas,
      -- Se cuenta el total de maquinas
      COUNT(m.idMaquina) AS TotalMaquinas
FROM Sucursal s
JOIN Maquina m ON s.idSucursal = m.idSucursal
GROUP BY s.idSucursal, s.Nombre
-- Se seleccionan solo las sucursales con mas de la mitad de sus maquinas inactivas.
HAVING (COUNT(m.idMaquina) FILTER (WHERE m.EstadoMaquina IN ('mantenimiento', 'fuera de servicio'))) * 2
      > COUNT(m.idMaquina)
ORDER BY TotalMaquinas DESC;


-- Consulta 14.
-- Calcula el trimestre con mas visitas de cada año por estado y el numero de visitas de dicho trimestre.
SELECT visitas.Estado,
       visitas.Anio,
       visitas.Trimestre,
       visitas.TotalVisitas
FROM (
	-- Subconsulta para obtener la cantidad de visitas por cada estado, año y trimestre. 
    SELECT operaciones.Estado,
           EXTRACT(YEAR FROM operaciones.Fecha) AS Anio,
           EXTRACT(QUARTER FROM operaciones.Fecha) AS Trimestre,
           COUNT(*) AS TotalVisitas
    FROM (
        SELECT s.Estado, p.idTarjeta, p.FechaPartida AS Fecha
        FROM Partida AS p
        JOIN Maquina AS m ON p.idMaquina = m.idMaquina
        JOIN Sucursal AS s ON m.idSucursal = s.idSucursal
        UNION
        SELECT s.Estado, r.idTarjeta, r.Fecha
        FROM Recarga AS r
        JOIN Sucursal AS s ON r.idSucursal = s.idSucursal
        UNION
        SELECT s.Estado, c.idTarjeta, c.Fecha
        FROM Canje AS c
        JOIN Sucursal AS s ON c.idSucursal = s.idSucursal
    ) AS operaciones
    GROUP BY operaciones.Estado,
             EXTRACT(YEAR FROM operaciones.Fecha),
             EXTRACT(QUARTER FROM operaciones.Fecha)
) AS visitas
WHERE visitas.TotalVisitas = (
	-- Subconsulta para calcular el maximo numero de visitas en un trimestre para el estado y año evaluados.
    SELECT MAX(visitas2.TotalVisitas)
    FROM (
    	-- Subconsulta para obtener la cantidad de visitas de cada estado, año y trimestre
        SELECT operaciones2.Estado,
               EXTRACT(YEAR FROM operaciones2.Fecha)::INT AS Anio,
               COUNT(*) AS TotalVisitas
        FROM (
            SELECT s.Estado, p.idTarjeta, p.FechaPartida AS Fecha
            FROM Partida AS p
            JOIN Maquina AS m ON p.idMaquina = m.idMaquina
            JOIN Sucursal AS s ON m.idSucursal = s.idSucursal
            UNION
            SELECT s.Estado, r.idTarjeta, r.Fecha
            FROM Recarga AS r
            JOIN Sucursal AS s ON r.idSucursal = s.idSucursal
            UNION
            SELECT s.Estado, c.idTarjeta, c.Fecha
            FROM Canje AS c
            JOIN Sucursal AS s ON c.idSucursal = s.idSucursal
        ) AS operaciones2
        GROUP BY operaciones2.Estado,
                 EXTRACT(YEAR FROM operaciones2.Fecha),
                 EXTRACT(QUARTER FROM operaciones2.Fecha)
    ) AS visitas2
    WHERE visitas2.Estado = visitas.Estado
      AND visitas2.Anio = visitas.Anio
)
ORDER BY visitas.Anio, visitas.Estado, visitas.Trimestre ASC;


-- Consulta 15.
-- Obtiene el tipo de juego con más partidas y la cantidad de partidas registradas en dicho tipo,
-- por estado y por categoría de edad: Infantil, Juvenil y Adulto.
SELECT s.Estado,
       ce.CategoriaEdad,
       tj.TipoJuego,
       COUNT(p.numPartida) AS TotalPartidas
FROM Cliente c
JOIN Registrar r ON c.idCliente = r.idCliente
JOIN Partida p ON r.idTarjeta = p.idTarjeta
JOIN Maquina m ON p.idMaquina = m.idMaquina
JOIN Sucursal s ON m.idSucursal = s.idSucursal
JOIN Juego j ON m.idJuego = j.idJuego
JOIN (
    -- Join para asignar el nombre del tipo de juego de acuerdo con su codigo en Juego (0 a 3).
    VALUES (0, 'Disparos'),
           (1, 'Destreza'),
           (2, 'Ritmo'),
           (3, 'Velocidad')
) AS tj(Categoria, TipoJuego)
  ON j.Categoria = tj.Categoria
JOIN (
    -- Join para agregar las categorias de edad e identificar cada partida de acuerdo con su categoria.
    VALUES (1, 'Infantil', 0, 12),
           (2, 'Juvenil', 13, 17),
           (3, 'Adulto', 18, 150)
) AS ce(Orden, CategoriaEdad, MinEdad, MaxEdad)
  ON EXTRACT(YEAR FROM AGE(p.FechaPartida, c.FechaNacimiento))
     BETWEEN ce.MinEdad AND ce.MaxEdad
GROUP BY s.Estado, ce.Orden, ce.CategoriaEdad, ce.MinEdad, ce.MaxEdad, tj.TipoJuego
HAVING COUNT(p.numPartida) >= ALL (
    -- Subconsulta para calcular el numero de partidas por categoria de juego para el estado y categoria de edad evaluados.
    SELECT COUNT(p2.numPartida)
    FROM Cliente c2
    JOIN Registrar r2 ON c2.idCliente = r2.idCliente
    JOIN Partida p2 ON r2.idTarjeta = p2.idTarjeta
    JOIN Maquina m2 ON p2.idMaquina = m2.idMaquina
    JOIN Sucursal s2 ON m2.idSucursal = s2.idSucursal
    JOIN Juego j2 ON m2.idJuego = j2.idJuego
    WHERE s2.Estado = s.Estado
      AND EXTRACT(YEAR FROM AGE(p2.FechaPartida, c2.FechaNacimiento))
          BETWEEN ce.MinEdad AND ce.MaxEdad
    GROUP BY j2.Categoria
)
ORDER BY s.Estado, ce.Orden, tj.TipoJuego;



