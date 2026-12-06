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