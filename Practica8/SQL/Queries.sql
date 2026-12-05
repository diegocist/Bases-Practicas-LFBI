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