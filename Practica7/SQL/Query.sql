-- Ejercicio i. Clientes cuyo nombre empiece con la letra R.
SELECT * FROM Cliente
WHERE Nombre LIKE 'R%';

-- Ejercicio ii. Canjes despues del 1 de Octubre de 2026, pero antes del 3 de Noviembre del 2026.
SELECT * FROM Canje
WHERE fecha > '2026/10/01' AND fecha < '2026/11/03';

-- Ejercicio iii. Gerentes que hayan nacido en el mes de noviembre.
SELECT
    e.CURP,
    e.Nombre,
    e.ApellidoPaterno,
    e.ApellidoMaterno,
    e.FechaNacimiento,
    e.RFC,
    g.Cedula
FROM Empleado AS e
INNER JOIN Gerente AS g
    ON e.CURP = g.CURP
WHERE EXTRACT(MONTH FROM e.FechaNacimiento) = 11;

-- Ejercicio iv. Premios cuyo rango de edad sea juvenil y cuyo puntos necesarios sea mayor a 2000.
SELECT * FROM Premio
WHERE CategoriaEdad = 'Juvenil' AND CostoPuntos > 2000;

-- Ejercicio v. Todas las recargas que actualmente se tengan registradas en la base.
SELECT * FROM Recarga
ORDER BY Fecha, Hora;
