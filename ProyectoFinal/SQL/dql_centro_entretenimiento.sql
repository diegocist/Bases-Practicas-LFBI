-- Consulta 1.
-- Identifica a los 10 tecnicos con mas reparaciones de cada especialidad, junto con las maquinas distintas que han atendido,
-- el numero de certificaciones que tienen y la fecha de su ultima reparacion.
SELECT te.Especialidad,
       e.CURP,
       e.Nombre,
       e.ApellidoPaterno,
       rep.total_reparaciones,
       rep.maquinas_distintas,
       COALESCE(cer.certificaciones, 0) AS certificaciones,
       rep.ultima_reparacion,
       1 + (SELECT COUNT(*)
            FROM Tecnico te2
            JOIN (SELECT CURP, COUNT(*) AS total
                  FROM Reparar
                  GROUP BY CURP) r2 ON r2.CURP = te2.CURP
            WHERE te2.Especialidad = te.Especialidad
              AND r2.total > rep.total_reparaciones) AS lugar_en_especialidad
FROM Tecnico te
JOIN Empleado e ON e.CURP = te.CURP
JOIN (SELECT CURP,
             COUNT(*) AS total_reparaciones,
             COUNT(DISTINCT idMaquina) AS maquinas_distintas,
             MAX(Fecha) AS ultima_reparacion
      FROM Reparar
      GROUP BY CURP) rep ON rep.CURP = te.CURP
LEFT JOIN (SELECT CURP, COUNT(*) AS certificaciones
           FROM Certificacion
           GROUP BY CURP) cer ON cer.CURP = te.CURP
WHERE 1 + (SELECT COUNT(*)
           FROM Tecnico te2
           JOIN (SELECT CURP, COUNT(*) AS total
                 FROM Reparar
                 GROUP BY CURP) r2 ON r2.CURP = te2.CURP
           WHERE te2.Especialidad = te.Especialidad
             AND r2.total > rep.total_reparaciones) <= 10
ORDER BY te.Especialidad, lugar_en_especialidad, rep.maquinas_distintas DESC, e.CURP;

-- Consulta 2.
-- Identifica los premios que se han canjeado en mayor cantidad que las unidades recibidas en los almacenes, para saber cuales reabastecer primero.
SELECT p.idPremio,
       p.Nombre,
       p.CategoriaEdad,
       p.CostoPuntos,
       COALESCE(r.recibidas, 0) AS unidades_recibidas,
       COALESCE(c.canjeadas, 0) AS unidades_canjeadas,
       COALESCE(c.canjeadas, 0) - COALESCE(r.recibidas, 0) AS unidades_faltantes
FROM Premio p
LEFT JOIN (SELECT idPremio, SUM(CantidadRecibida) AS recibidas
           FROM Almacenamiento
           GROUP BY idPremio) r ON r.idPremio = p.idPremio
LEFT JOIN (SELECT idPremio, SUM(Cantidad) AS canjeadas
           FROM Incluir
           GROUP BY idPremio) c ON c.idPremio = p.idPremio
WHERE COALESCE(c.canjeadas, 0) > COALESCE(r.recibidas, 0)
ORDER BY unidades_faltantes DESC, p.idPremio;

-- Consulta 3.
-- Clasifica a los estados por el monto total en recargas dentro de la sucursales que abarcan durante el último año, permitiendo priorizar inversiones por región
select
	a.estado,
	sum(r.montoIndividual) as montoEstado
from (
	select
		idsucursal,
		estado
	from administrar
) a
join (
	select
		idsucursal,
		sum(monto) as montoIndividual
	from recarga
	where
		fecha >= date('2026-01-01')
		and fecha < date('2027-01-01')
	group by idsucursal
) r
on a.idsucursal = r.idsucursal
group by estado
order by montoestado desc;

-- Consulta 4.
-- Consulta los porcentajes de género que componen a cada jugador de una partida en la sucursal con más partidas del último mes
WITH sucursal_top AS (
    SELECT s.idSucursal, s.Nombre
    FROM Partida p
    JOIN Maquina m ON p.idMaquina = m.idMaquina
    JOIN Sucursal s ON m.idSucursal = s.idSucursal
    WHERE p.FechaPartida >= CURRENT_DATE - INTERVAL '1 month'
      AND p.FechaPartida <= CURRENT_DATE
    GROUP BY s.idSucursal, s.Nombre
    ORDER BY COUNT(*) DESC
    LIMIT 1
)
SELECT
    st.idSucursal,
    st.Nombre AS NombreSucursal,
    r.Sexo AS Genero,
    COUNT(*) AS TotalPartidas
FROM Partida p
JOIN Maquina m ON p.idMaquina = m.idMaquina
JOIN Registrar r ON p.idTarjeta = r.idTarjeta
JOIN sucursal_top st ON m.idSucursal = st.idSucursal
WHERE p.FechaPartida >= CURRENT_DATE - INTERVAL '1 month'
  AND p.FechaPartida <= CURRENT_DATE
GROUP BY st.idSucursal, st.Nombre, r.Sexo
ORDER BY TotalPartidas DESC
LIMIT 1;

-- Consulta 5.
-- Identifica a los empleados cuyo salario supera el promedio de los salarios de la sucursal donde trabajan.
SELECT e.CURP,
       e.Nombre,
       e.ApellidoPaterno,
       t.idSucursal,
       t.Salario
FROM Empleado e
JOIN Trabajar t ON t.CURP = e.CURP
WHERE t.Salario > (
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
JOIN Registrar r ON r.idCliente = c.idCliente
JOIN Tarjeta t ON t.idTarjeta = r.idTarjeta
WHERE t.Estado = 'Activa'
  AND NOT EXISTS (
      SELECT 1
      FROM Partida pa
      WHERE pa.idTarjeta = t.idTarjeta
  )
ORDER BY c.ApellidoPaterno, c.Nombre;

-- Consulta 7.
-- Compara los ingresos por recargas contra la nomina de cada sucursal, para saber cuales cubren sus costos de personal.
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
    SELECT idSucursal,
           COUNT(*) AS total_empleados,
           SUM(Salario) AS nomina_total
    FROM Trabajar
    GROUP BY idSucursal
) nom ON nom.idSucursal = s.idSucursal
LEFT JOIN (
    SELECT idSucursal,
           SUM(Monto) AS ingresos_recargas
    FROM Recarga
    GROUP BY idSucursal
) rec ON rec.idSucursal = s.idSucursal
ORDER BY balance_operativo DESC, ingresos_recargas DESC, s.idSucursal;

-- Consulta 8.
-- Identifica las horas con menos partidas dentro del horario de apertura de cada sucursal y las compara con su hora pico,
-- para saber en que horarios conviene aplicar promociones o descuentos.
WITH partidas_por_hora AS (
    SELECT m.idSucursal,
           EXTRACT(HOUR FROM p.HoraFin)::INT AS hora,
           COUNT(*) AS partidas
    FROM Partida p
    JOIN Maquina m ON m.idMaquina = p.idMaquina
    WHERE EXISTS (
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