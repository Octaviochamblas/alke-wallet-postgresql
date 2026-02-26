# Evaluación Alke Wallet - PostgreSQL

Script SQL completo para crear la base de datos **AlkeWallet**, generar tablas, insertar datos de prueba, ejecutar consultas obligatorias y demostrar transaccionalidad (COMMIT / ROLLBACK).

## Requisitos
- PostgreSQL (ideal 13+)
- Cliente SQL: DBeaver o pgAdmin (o terminal `psql`)
- (Opcional) Python 3.x si usas `main.py` solo como guía

## Estructura del repositorio
- `database/alke_wallet.sql` -> Script principal
- `main.py` -> Guía de ejecución (opcional)
- `README.md`

## Cómo ejecutar

### Opción 1: DBeaver / pgAdmin
1. Conéctate a una BD “general” (por ejemplo `postgres`).
2. Ejecuta el **PASO 1** (DROP/CREATE DATABASE).
3. Conéctate a la BD **AlkeWallet**.
4. Ejecuta el resto del script (PASO 2 al PASO 5).

### Opción 2: Terminal (psql)
```bash
psql -U postgres -f database/alke_wallet.sql