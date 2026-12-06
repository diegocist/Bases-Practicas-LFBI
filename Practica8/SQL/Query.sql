-- Consulta 2.
select
		p.nombre,
		p.valoraproximado as valor_monetario,
		p.costopuntos as puntos_requeridos
	from premio p
	where p.categoriaedad = 'Adulto'
		and p.costopuntos between 1000 and 3000
	order by p.costopuntos;
	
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
select
		c.idcliente,
		c.nombre,
		c.apellidopaterno,
		c.apellidomaterno
	from cliente c
	where c.idcliente in (
			select r.idcliente
			from registrar r
			join recarga rc
				on rc.idtarjeta = r.idtarjeta
		)
		and c.idcliente in (
			select r.idcliente
			from registrar r
			join canje k
				on k.idtarjeta = r.idtarjeta
		);

-- Consulta 7.
select
		c.idcliente,
		c.nombre,
		c.apellidopaterno,
		c.apellidomaterno
	from cliente c
	where not exists (
		select 1
		from registrar r
		join canje k
			on k.idtarjeta = r.idtarjeta
		where r.idcliente = c.idcliente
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