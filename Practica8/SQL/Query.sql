-- Consulta 1.
SELECT idJuego, Nombre, Costo, Categoria
FROM Juego
WHERE Categoria IN (2, 3)
	AND Costo <= 30
ORDER BY Costo ASC, Nombre ASC;

-- Consulta 2.
SELECT
		p.nombre,
		p.valoraproximado AS valor_monetario,
		p.costopuntos AS puntos_requeridos
	FROM premio p
	WHERE p.categoriaedad = 'Adulto'
		AND p.costopuntos BETWEEN 1000 AND 3000
	ORDER BY p.costopuntos;
	
-- Consulta 3.
select * from Maquina m
	where m.estadomaquina = 'fuera de servicio'
	or m.estadomaquina = 'mantenimiento';

-- Consulta 5.
select
		e.rfc,
		e.nombre,
		e.apellidopaterno,
		e.apellidomaterno,
		t.horainicio,
		t.horafin
	from (
		select
			curp,
			rfc,
			nombre,
			apellidopaterno, 
			apellidomaterno
		from empleado
			where tipoempleado = 2
			or tipoempleado = 3
		) e
	join Trabajar t
		on e.curp = t.curp;

-- Consulta 6.
SELECT
		c.idcliente,
		c.nombre,
		c.apellidopaterno,
		c.apellidomaterno
	FROM cliente c
	WHERE c.idcliente IN (
			SELECT r.idcliente
			FROM registrar r
			JOIN recarga rc
				ON rc.idtarjeta = r.idtarjeta
		)
		AND c.idcliente IN (
			SELECT r.idcliente
			FROM registrar r
			JOIN canje k
				ON k.idtarjeta = r.idtarjeta
		);

-- Consulta 7.
SELECT
		c.idcliente,
		c.nombre,
		c.apellidopaterno,
		c.apellidomaterno
	FROM cliente c
	WHERE NOT EXISTS (
		SELECT 1
		FROM registrar r
		JOIN canje k
			ON k.idtarjeta = r.idtarjeta
		WHERE r.idcliente = c.idcliente
	);

-- Consulta 10.
SELECT SUM(Monto) AS total_dinero_noviembre_2026
FROM Recarga
WHERE Fecha BETWEEN '2026-11-01' AND '2026-11-30';

-- Consulta 11.
SELECT p.Nombre,
       p.CategoriaEdad AS Categoria,
       SUM(i.Cantidad) AS unidades_canjeadas
FROM Premio AS p
INNER JOIN Incluir AS i ON p.idPremio = i.idPremio
GROUP BY p.idPremio, p.Nombre, p.CategoriaEdad
HAVING SUM(i.Cantidad) >= 10
ORDER BY unidades_canjeadas DESC;

-- Consulta 13.
select *
from (
	select 
		idJuego, 
		nombre 
	from Juego
) j
join (
	select idjuego
	from maquina
	where estadomaquina = 'activo'
) juegosMaqActiva
	on j.idjuego = juegosMaqActiva.idjuego
except (
	select *
	from (
		select 
			idJuego, 
			nombre 
		from Juego
	) j
	join (
		select idJuego
		from (
			select
				idJuego,
				idmaquina
			from maquina
		) m
		join (
			select idmaquina
			from partida
		) p
			on m.idmaquina = p.idmaquina
	) juegosConPartida
		on j.idjuego = juegosConPartida.idjuego
);