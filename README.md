## Proyecto: Northwind en PostgreSQL con Docker

Este proyecto levanta un contenedor de PostgreSQL con la base de datos Northwind y realiza una exportación de clientes a CSV mediante scripts para Windows (PowerShell) y Linux/macOS (Bash).

### Requisitos

- Docker Desktop instalado
- Docker Compose instalado (el proyecto usa `docker-compose`)
- En Windows, opcionalmente WSL para ejecutar el script Bash

### Estructura del proyecto

- `docker-compose.yml`: configuración de Docker Compose para PostgreSQL 17
- `setup.sh`: script Bash para Linux/macOS/WSL
- `setup.ps1`: script PowerShell para Windows
- `README.md`: documentación del proyecto

## Instalación (descarga desde GitHub)

Puedes obtener el proyecto de dos formas:

- Clonando con Git:

```bash
git clone https://github.com/ing-edison-inc/PG.git
cd PG
```

Si prefieres usar SSH, ajusta la URL según tu configuración de claves.

- Descargando como ZIP:
  - Ve a la página del repositorio en GitHub
  - Click en “Code” > “Download ZIP”
  - Extrae el ZIP y abre una terminal en la carpeta extraída

## Ejecución local (rápido)

1) Asegúrate de tener Docker Desktop ejecutándose
2) Abre una terminal en la carpeta del proyecto
3) Ejecuta el script según tu sistema:
   - Windows (PowerShell): `./setup.ps1`
   - Linux/macOS/WSL (Bash): `chmod +x setup.sh && ./setup.sh`

Para más detalles y alternativas (incluyendo WSL), revisa la sección "Uso" a continuación.

## Subir el proyecto a GitHub (primer push)

Si ves el error:

```
error: src refspec main does not match any
```

significa que aún no tienes commits ni la rama `main` creada. Solución rápida:

```bash
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/ing-edison-inc/PG.git
git push -u origin main
```

Si el remoto ya existe y quieres reemplazarlo:

```bash
git remote set-url origin https://github.com/ing-edison-inc/PG.git
```

## Uso

### Windows (PowerShell)

1) Abrir PowerShell en la carpeta del proyecto.
2) Permitir scripts temporalmente (si es necesario):

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
```

3) Ejecutar el script:

```powershell
./setup.ps1
```

Notas:
- Si intentas usar `chmod` o `./setup.sh` desde PowerShell verás error. Usa el script de PowerShell, o ejecuta el Bash dentro de WSL.

### Linux / macOS / WSL (Bash)

```bash
chmod +x setup.sh
./setup.sh
```

Desde PowerShell también puedes invocar el script Bash con WSL:

```powershell
wsl -e bash -lc "cd <ruta-del-proyecto> && chmod +x setup.sh && ./setup.sh"
```

## ¿Qué hacen los scripts?

1. Descargan el archivo `northwind.sql` del repositorio público
2. Crean e inician el contenedor PostgreSQL con `docker-compose up -d`
3. Esperan a que el contenedor esté saludable e inicializan la base
4. Ejecutan una consulta y exportan datos de clientes a `customers.csv`
5. Muestran detalles de conexión y estado del contenedor

## Detalles de conexión a la BD

- Host: `localhost`
- Port: `5432`
- Database: `northwind`
- Username: `postgres`
- Password: `postgres`

Para conectarte al contenedor con psql:

```bash
docker-compose exec -T postgres psql -U postgres -d northwind
```

## Archivos de salida

- `northwind.sql`: esquema y datos descargados de Northwind
- `customers.csv`: export de clientes generado por el script

## Administración del contenedor

- Iniciar: `docker-compose up -d`
- Detener y eliminar: `docker-compose down`
- Ver logs: `docker-compose logs`
- Ver estado: `docker-compose ps`

## Consultas SQL útiles

Ejecuta estas consultas dentro de `psql` o desde tu cliente SQL favorito.

### Totales y ubicaciones desde la tabla de clientes (`customers`)

```sql
-- Total de clientes
SELECT COUNT(*) AS total_clientes
FROM customers;

-- Clientes por país
SELECT COALESCE(country, 'Unknown') AS pais,
       COUNT(*) AS clientes
FROM customers
GROUP BY country
ORDER BY clientes DESC;

-- Clientes por país y ciudad
SELECT COALESCE(country, 'Unknown') AS pais,
       COALESCE(city, 'Unknown')    AS ciudad,
       COUNT(*) AS clientes
FROM customers
GROUP BY country, city
ORDER BY pais, clientes DESC;
```

### Ubicación “actual” según último pedido (`orders`)

```sql
-- Último pedido por cliente (para ubicar país/ciudad recientes)
WITH ultimos_pedidos AS (
  SELECT
    o.customer_id,
    o.ship_country,
    o.ship_city,
    o.order_date,
    o.order_id,
    ROW_NUMBER() OVER (
      PARTITION BY o.customer_id
      ORDER BY o.order_date DESC, o.order_id DESC
    ) AS rn
  FROM orders o
)
SELECT
  c.customer_id,
  c.company_name,
  up.ship_country AS pais_actual,
  up.ship_city    AS ciudad_actual
FROM customers c
JOIN ultimos_pedidos up
  ON up.customer_id = c.customer_id
 AND up.rn = 1;
```

```sql
-- Conteo de clientes por ubicación “actual” (según último pedido)
WITH ultimos_pedidos AS (
  SELECT
    o.customer_id,
    o.ship_country,
    o.ship_city,
    o.order_date,
    o.order_id,
    ROW_NUMBER() OVER (
      PARTITION BY o.customer_id
      ORDER BY o.order_date DESC, o.order_id DESC
    ) AS rn
  FROM orders o
)
SELECT
  COALESCE(up.ship_country, 'Unknown') AS pais_actual,
  COALESCE(up.ship_city,    'Unknown') AS ciudad_actual,
  COUNT(*) AS clientes
FROM customers c
JOIN ultimos_pedidos up
  ON up.customer_id = c.customer_id
 AND up.rn = 1
GROUP BY up.ship_country, up.ship_city
ORDER BY clientes DESC;
```

## Solución de problemas

- Docker no está ejecutándose: abre Docker Desktop e inténtalo de nuevo
- Puerto 5432 en uso: detén otros servicios de PostgreSQL
- Fallo al descargar `northwind.sql`: verifica tu conexión a Internet
- El contenedor no inicia o no se pone “healthy”: revisa `docker-compose logs`
- En Windows, error con `chmod` en PowerShell: usa `./setup.ps1` o ejecuta Bash dentro de WSL

## Créditos
Ing.Esp. Edison Salinas Camacho
email: ing.edison.inc@gmail.com
user GITHUB: ing-edison-inc

Proyecto creado con ayuda de Cursor IDE y del Ing. Edison Salinas Camacho.
### ¿Cómo ejecutar una consulta SQL en la base Northwind?

Puedes ejecutar cualquier consulta SQL sobre la base de datos Northwind usando el cliente `psql` dentro del contenedor. Por ejemplo:

#### ¿Cómo importar un archivo CSV a una tabla existente?

Supongamos que tienes un archivo llamado `clientes.csv` y quieres importarlo a una tabla existente (por ejemplo, `customers`). Puedes hacerlo usando el comando `\COPY` de `psql` desde el contenedor de Docker.

1. **Copia el archivo CSV al contenedor (si es necesario):**

Si el archivo está en tu máquina local, primero cópialo al contenedor (reemplaza la ruta a tu CSV):

```powershell
# PowerShell (Windows)
docker cp .\clientes.csv northwind_postgres:/tmp/clientes.csv
```

```bash
# Bash (Linux/macOS/WSL)
docker cp ./clientes.csv northwind_postgres:/tmp/clientes.csv
```

2. **Ejecuta la importación con psql usando COPY desde el contenedor:**

```bash
docker-compose exec -T postgres psql -U postgres -d northwind -c \
  "\COPY customers(customer_id, company_name, contact_name, contact_title, address, city, region, postal_code, country, phone, fax)
   FROM '/tmp/clientes.csv' WITH (FORMAT csv, HEADER true)"
```

Ajusta la lista de columnas y el nombre de archivo/ubicación según tu CSV y tabla.

3. **Verifica los datos importados:**

```bash
docker-compose exec -T postgres psql -U postgres -d northwind -c "SELECT COUNT(*) FROM customers;"
```

> Consejo: Si prefieres evitar copiar el archivo al contenedor, también puedes usar `\COPY ... FROM STDIN` y redirigir el CSV desde tu host.
