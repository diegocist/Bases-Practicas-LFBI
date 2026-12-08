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
SELECT * FROM Maquina m
	WHERE m.estadomaquina = 'fuera de servicio'
	OR m.estadomaquina = 'mantenimiento';

-- Consulta 4.
SELECT s.Nombre,
	p.Nombre, 
	a.CantidadRecibida
FROM Sucursal s
LEFT JOIN Almacenamiento a ON s.idSucursal = a.idSucursal
LEFT JOIN Premio p ON a.idPremio = p.idPremio
ORDER BY s.Nombre;

-- Consulta 5.
SELECT
		e.rfc,
		e.nombre,
		e.apellidopaterno,
		e.apellidomaterno,
		t.horainicio,
		t.horafin
	FROM (
		SELECT
			curp,
			rfc,
			nombre,
			apellidopaterno, 
			apellidomaterno
		FROM empleado
			WHERE tipoempleado = 2
			OR tipoempleado = 3
		) e
	JOIN Trabajar t
		ON e.curp = t.curp;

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

-- Consulta 8.
SELECT
		s.idsucursal,
		s.nombre,
		(
			SELECT COUNT(*)
			FROM maquina m
			WHERE m.idsucursal = s.idsucursal
				AND m.estadomaquina = 'activo'
		) AS maquinas_activas
	FROM sucursal s
	ORDER BY s.idsucursal;

-- Consulta 9.
SELECT
		j.nombre,
		j.categoria,
		MIN(p.puntosobtenidos) AS puntos_minimos,
		MAX(p.puntosobtenidos) AS puntos_maximos,
		AVG(p.puntosobtenidos) AS promedio_puntos
	FROM juego j
	JOIN maquina m
		ON m.idjuego = j.idjuego
	JOIN partida p
		ON p.idmaquina = m.idmaquina
	GROUP BY j.idjuego, j.nombre, j.categoria
	ORDER BY promedio_puntos DESC;

-- Consulta 10.
SELECT SUM(Monto) AS total_dinero_noviembre_2026
FROM Recarga
WHERE Fecha BETWEEN '2026-11-01' AND '2026-11-30';

-- Para llegar a los registros mínimos que pide la consulta 11, se insertan los siguientes premios y canjes asociados a esos mismos.
-- 1. Nuevos premios
INSERT INTO Premio(Nombre,CategoriaEdad,ValorAproximado,CostoPuntos) VALUES ('Mechanical Gaming Keyboard','Adulto',1450.00,3200);
INSERT INTO Premio(Nombre,CategoriaEdad,ValorAproximado,CostoPuntos) VALUES ('Plush Bear Toy','Infantil',320.50,850);
INSERT INTO Premio(Nombre,CategoriaEdad,ValorAproximado,CostoPuntos) VALUES ('Insulated Stainless Tumbler','Todas',480.00,1200);
INSERT INTO Premio(Nombre,CategoriaEdad,ValorAproximado,CostoPuntos) VALUES ('Retro Arcade Mini Console','Juvenil',890.00,2100);

-- 2. Canjes asociados a esos mismos IDs (151 al 154)
INSERT INTO Incluir(idCanje,idPremio,Cantidad) VALUES (1,151,15);
INSERT INTO Incluir(idCanje,idPremio,Cantidad) VALUES (1,152,14);
INSERT INTO Incluir(idCanje,idPremio,Cantidad) VALUES (1,153,12);
INSERT INTO Incluir(idCanje,idPremio,Cantidad) VALUES (1,154,10);

-- Consulta 11.
SELECT p.Nombre,
       p.CategoriaEdad AS Categoria,
       SUM(i.Cantidad) AS unidades_canjeadas
FROM Premio AS p
INNER JOIN Incluir AS i ON p.idPremio = i.idPremio
GROUP BY p.idPremio, p.Nombre, p.CategoriaEdad
HAVING SUM(i.Cantidad) >= 10
ORDER BY unidades_canjeadas DESC;

-- Consulta 12.
SELECT * FROM empleado AS e 
WHERE e.CURP IN (SELECT t.CURP FROM Trabajar AS t 
      	     	WHERE t.salario > (SELECT avg(salario) FROM Trabajar));

-- Consulta 13.
SELECT
	j.idjuego,
	j.nombre
FROM (
	SELECT 
		idJuego, 
		nombre 
	FROM Juego
) j
JOIN (
	SELECT idjuego
	FROM maquina
	WHERE estadomaquina = 'activo'
) juegosMaqActiva
	ON j.idjuego = juegosMaqActiva.idjuego
EXCEPT (
	SELECT
		j.idjuego,
		j.nombre
	FROM (
		SELECT 
			idJuego, 
			nombre 
		FROM Juego
	) j
	JOIN (
		SELECT idJuego
		FROM (
			SELECT
				idJuego,
				idmaquina
			FROM maquina
		) m
		JOIN (
			SELECT idmaquina
			FROM partida
		) p
			ON m.idmaquina = p.idmaquina
	) juegosConPartida
		ON j.idjuego = juegosConPartida.idjuego
);
