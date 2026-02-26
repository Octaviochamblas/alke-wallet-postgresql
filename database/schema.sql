/* ============================================================
   EVALUACIÓN ALKE WALLET - POSTGRESQL
   Script completo listo para ejecutar
   ============================================================ */

-- ============================================================
-- PASO 1: CREAR BASE DE DATOS
-- ============================================================

-- Ejecuta esto en una ventana/conexión "general" (por ejemplo, conectada a postgres)
-- Si estás en pgAdmin, corre esto primero, luego conéctate a AlkeWallet y sigue con el resto.
DROP DATABASE IF EXISTS "AlkeWallet";
CREATE DATABASE "AlkeWallet";

-- Mostrar base de datos
SELECT current_database();

-- ============================================================
-- PASO 2: CREAR TABLAS (DDL)
-- (Orden: independientes primero, luego dependientes)
-- ============================================================

-- Recomendación: asegurar esquema limpio si re-ejecutas dentro de la BD
DROP TABLE IF EXISTS transaccion;
DROP TABLE IF EXISTS usuario;
DROP TABLE IF EXISTS moneda;

-- Tabla MONEDA
CREATE TABLE moneda (
    currency_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    currency_name    VARCHAR(50) NOT NULL UNIQUE,
    currency_symbol  VARCHAR(10) NOT NULL UNIQUE
);

-- Tabla USUARIO
-- IMPORTANTE: Agrego currency_id para poder responder:
-- "moneda elegida por un usuario" con JOIN (la guía lo sugiere como reflexión)
CREATE TABLE usuario (
    user_id            INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre             VARCHAR(80) NOT NULL,
    correo_electronico VARCHAR(120) NOT NULL UNIQUE,
    contrasena         VARCHAR(200) NOT NULL,
    saldo              NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (saldo >= 0),
    currency_id        INT NOT NULL REFERENCES moneda(currency_id)
);

-- Tabla TRANSACCION
CREATE TABLE transaccion (
    transaction_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sender_user_id     INT NOT NULL REFERENCES usuario(user_id),
    receiver_user_id   INT NOT NULL REFERENCES usuario(user_id),
    importe            NUMERIC(14,2) NOT NULL CHECK (importe > 0),
    transaction_date   TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Evitar transferencias a sí mismo
    CONSTRAINT chk_sender_receiver_distintos CHECK (sender_user_id <> receiver_user_id)
);

-- (Opcional) Índices para acelerar búsquedas por usuario
CREATE INDEX idx_transaccion_sender ON transaccion(sender_user_id);
CREATE INDEX idx_transaccion_receiver ON transaccion(receiver_user_id);


-- ============================================================
-- PASO 3: INSERTAR DATOS DE PRUEBA (DML)
-- - 3 monedas, 4 usuarios, 5 transacciones
-- ============================================================

-- 3 monedas
INSERT INTO moneda (currency_name, currency_symbol) VALUES
('Peso chileno', 'CLP'),
('Dólar estadounidense', 'USD'),
('Bitcoin', 'BTC');

-- 4 usuarios (elige la moneda con currency_id)
-- (Asumiendo IDs 1=CLP, 2=USD, 3=BTC por el orden de inserción)
INSERT INTO usuario (nombre, correo_electronico, contrasena, saldo, currency_id) VALUES
('Lorena', 'lorena@mail.com', 'hash_lorena', 200000.00, 1),
('Mateo',  'mateo@mail.com',  'hash_mateo',  150000.00, 1),
('Sofía',  'sofia@mail.com',  'hash_sofia',   900.00,   2),
('Diego',  'diego@mail.com',  'hash_diego',   0.05,     3);

-- 5 transacciones entre distintos usuarios
INSERT INTO transaccion (sender_user_id, receiver_user_id, importe, transaction_date) VALUES
(1, 2,  15000.00, NOW() - INTERVAL '2 days'),
(2, 1,   5000.00, NOW() - INTERVAL '1 day'),
(1, 3,    100.00, NOW() - INTERVAL '6 hours'),
(3, 2,     50.00, NOW() - INTERVAL '3 hours'),
(2, 4,      1.00, NOW() - INTERVAL '30 minutes');

-- Verificación rápida
SELECT * FROM moneda ORDER BY currency_id;
SELECT * FROM usuario ORDER BY user_id;
SELECT * FROM transaccion ORDER BY transaction_id;


-- ============================================================
-- PASO 4: LAS 5 CONSULTAS OBLIGATORIAS
-- ============================================================

-- (1) Obtener el nombre de la moneda seleccionada por un usuario (SELECT + JOIN)
-- Ejemplo: user_id = 1
SELECT
    u.user_id,
    u.nombre,
    m.currency_name,
    m.currency_symbol
FROM usuario u
JOIN moneda m ON m.currency_id = u.currency_id
WHERE u.user_id = 1;

-- (2) Listar todas las transacciones registradas en el sistema
-- (Incluyo nombres para que sea más legible)
SELECT
    t.transaction_id,
    t.transaction_date,
    t.importe,
    u1.user_id AS sender_id,
    u1.nombre  AS sender_nombre,
    u2.user_id AS receiver_id,
    u2.nombre  AS receiver_nombre
FROM transaccion t
JOIN usuario u1 ON u1.user_id = t.sender_user_id
JOIN usuario u2 ON u2.user_id = t.receiver_user_id
ORDER BY t.transaction_date DESC;

-- (3) Ver todas las transacciones realizadas por un único usuario
-- Ejemplo: todas las que participen con user_id = 2 (como emisor o receptor)
SELECT
    t.transaction_id,
    t.transaction_date,
    t.importe,
    t.sender_user_id,
    t.receiver_user_id
FROM transaccion t
WHERE t.sender_user_id = 2
   OR t.receiver_user_id = 2
ORDER BY t.transaction_date DESC;

-- (4) Modificar el correo electrónico de un usuario (UPDATE)
-- ANTES (captura)
SELECT user_id, nombre, correo_electronico
FROM usuario
WHERE user_id = 3;

-- UPDATE
UPDATE usuario
SET correo_electronico = 'sofia.nuevo@mail.com'
WHERE user_id = 3;

-- DESPUÉS (captura)
SELECT user_id, nombre, correo_electronico
FROM usuario
WHERE user_id = 3;

-- (5) Eliminar una transacción específica (DELETE)
-- ANTES (captura)
SELECT *
FROM transaccion
WHERE transaction_id = 5;

-- DELETE
DELETE FROM transaccion
WHERE transaction_id = 5;

-- DESPUÉS (captura)
SELECT *
FROM transaccion
WHERE transaction_id = 5;


-- ============================================================
-- PASO 5: TRANSACCIONALIDAD (ACID)
-- - Transferencia con START TRANSACTION (Lo mismo que BEGIN) + COMMIT
-- - Error deliberado + ROLLBACK
-- ============================================================

-- Caso A: Transferencia correcta con COMMIT
-- Ejemplo: Lorena (1) envía 2000 a Mateo (2)
BEGIN;

-- Descontar saldo del emisor
UPDATE usuario
SET saldo = saldo - 2000.00
WHERE user_id = 1;

-- Acreditar saldo al receptor
UPDATE usuario
SET saldo = saldo + 2000.00
WHERE user_id = 2;

-- Registrar la transacción
INSERT INTO transaccion (sender_user_id, receiver_user_id, importe)
VALUES (1, 2, 2000.00);

COMMIT;

-- Verificación posterior (para captura)
SELECT user_id, nombre, saldo FROM usuario WHERE user_id IN (1,2);
SELECT * FROM transaccion ORDER BY transaction_id DESC LIMIT 3;


-- Caso B: Forzar un error (violación de FK) y deshacer con ROLLBACK
BEGIN;

-- Intento de inserción inválida: sender_user_id 999 no existe -> rompe FK
INSERT INTO transaccion (sender_user_id, receiver_user_id, importe)
VALUES (999, 2, 123.45);

-- Para volver a restituir:
ROLLBACK;

-- Verificar que NO se insertó nada
SELECT *
FROM transaccion
WHERE importe = 123.45
ORDER BY transaction_id DESC;


-- ============================================================
-- FIN SCRIPT
-- ============================================================