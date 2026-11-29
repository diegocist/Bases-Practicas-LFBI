-- Ejercicio ii. Canjes despues del 1 de Octubre de 2026, pero antes del 3 de Noviembre del 2026.
SELECT * FROM Canje
WHERE fecha > '2026/10/01' AND fecha < '2026/11/03';
