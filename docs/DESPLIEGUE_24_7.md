# Publicar el sistema 24/7 (Render + TiDB Cloud)

Esta guía deja el sistema en un link fijo de Render, funcionando aunque la PC esté apagada.
Ambos servicios son gratuitos y no piden tarjeta.

- **Render** ejecuta la aplicación Flask y da el link `https://NOMBRE.onrender.com`.
- **TiDB Cloud Starter** es la base de datos MySQL en la nube (compatible con MySQL).

Limitaciones del plan gratis:

- Render duerme el servicio tras 15 minutos sin visitas. La primera visita después de eso tarda ~1 minuto en cargar.
- Render da 750 horas de instancia al mes (suficiente para un servicio).
- TiDB Cloud Starter incluye 5 GiB y 50 millones de solicitudes al mes.

---

## Parte 1: Crear la base de datos en TiDB Cloud

1. Entra a <https://tidbcloud.com> y crea una cuenta (puedes usar Google o GitHub).
2. Crea un cluster:
   - **Create Cluster** → **Starter** (plan gratis).
   - Modo **MySQL Compatible**.
   - Elige la región más cercana (por ejemplo `us-east-1` o `eu-central-1`).
   - Nombre: `gestion-aulas`.
3. Espera a que el cluster esté **Active** (1-2 minutos).
4. Pulsa **Connect** y copia estos datos (guárdalos):
   - **Host**: algo como `gateway01.us-east-1.prod.aws.tidbcloud.com`
   - **Port**: `4000`
   - **User**: algo como `xxxxxxxx.root`
   - **Password**: pulsa **Generate Password** y guárdala (no se vuelve a mostrar)
   - **Database**: el que muestre (puede ser `test` o `sys`); el proyecto usa `gestion_aulas`.
5. Configura el acceso de red:
   - En el cluster, busca **Network Access** (o **Firewall / IP Access List**).
   - Agrega la regla `0.0.0.0/0` para permitir las IP de Render (son dinámicas) y tu conexión actual.
6. Carga las tablas y los datos:
   - Abre el **SQL Editor** del cluster y conéctate a la base `gestion_aulas`.
   - Si no existe, créala con: `CREATE DATABASE IF NOT EXISTS gestion_aulas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
   - Copia el contenido de `database/schema.sql`, pégalo y ejecútalo.
   - Luego copia el contenido de `database/seed.sql`, pégalo y ejecútalo.
   - Verifica con: `SELECT COUNT(*) FROM materias;` → debe dar `4`.

> Alternativa: si prefieres, puedo importar la base desde tu PC con el cliente MySQL. Solo necesitaría el host, usuario y contraseña de TiDB.

---

## Parte 2: Publicar la app en Render

1. Entra a <https://render.com> y crea una cuenta (GitHub o Google). No hace falta tarjeta.
2. En el dashboard: **+ New** → **Web Service**.
3. Elige **Public Git repository** y pega:
   ```
   https://github.com/NoutryCc/gestion-de-aulas
   ```
   Pulsa **Connect**.
4. Completa el formulario:
   - **Name**: `gestion-de-aulas` (si está ocupado, usa `gestion-aulas-uma`). Este nombre forma el link final.
   - **Region**: la misma o la más cercana a la de TiDB.
   - **Branch**: `main`.
   - **Language**: `Python 3`.
   - **Build Command**:
     ```
     pip install -r requirements.txt gunicorn
     ```
   - **Start Command**:
     ```
     gunicorn app:app --bind 0.0.0.0:$PORT --workers 1 --threads 8 --timeout 120
     ```
   - **Instance Type**: `Free`.
5. En **Environment Variables** agrega:

   | Variable | Valor |
   |---|---|
   | `FLASK_SECRET_KEY` | pulsa **Generate** (valor aleatorio) |
   | `FLASK_DEBUG` | `0` |
   | `DB_HOST` | el host de TiDB |
   | `DB_PORT` | `4000` |
   | `DB_USER` | el usuario de TiDB (ej. `xxxx.root`) |
   | `DB_PASSWORD` | la contraseña de TiDB |
   | `DB_NAME` | `gestion_aulas` |
   | `PYTHON_VERSION` | `3.12.11` |

6. Pulsa **Create Web Service** y espera a que el estado sea **Live**.
7. Abre el link que muestra Render, por ejemplo:
   ```
   https://gestion-de-aulas.onrender.com
   ```
   La primera visita puede tardar ~1 minuto.

---

## Parte 3: Comprobar

1. La página de inicio debe cargar con el formulario de acceso.
2. Entra con `admin` / `admin123`.
3. Abre **Mapa 3D y todos los horarios**.
4. Crea una materia o un estudiante de prueba desde `/admin` y recarga para confirmar que se guarda en TiDB.

---

## Problemas comunes

| Síntoma | Causa probable | Solución |
|---|---|---|
| La página tarda ~1 min y luego carga | Render estaba dormido | Es normal en el plan gratis; ábrela un minuto antes de presentar |
| Error 500 al iniciar sesión | No conecta a TiDB | Revisa `DB_HOST`, `DB_PORT=4000`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` |
| `Can't connect to MySQL server` | Falta permitir IPs | Agrega `0.0.0.0/0` en Network Access de TiDB |
| `Unknown database` | Nombre de base incorrecto | Usa `gestion_aulas` (o el nombre exacto de tu base) |
| `RuntimeError: Falta FLASK_SECRET_KEY` | Falta la variable | Agrégala en Render y redespliega |
| Error de SSL/TLS | TiDB exige TLS | El conector lo usa por defecto; no configures `ssl_disabled` |
| Error 502 | El proceso no arrancó | Revisa los logs de Render (pestaña **Logs**) |

Para ver errores: en Render, abre el servicio → **Logs**. Ahí aparecen los mensajes de Flask y de MySQL.

---

## Opcional: evitar que se duerma

Puedes usar un monitor gratuito como <https://uptimerobot.com> para visitar el link cada 5 minutos.
Ten en cuenta que mantenerlo despierto 24/7 consume casi todas las 750 horas gratuitas del mes.
Para una exposición, basta con abrir el link un minuto antes.

---

## Resultado del despliegue (03/12/2026)

- URL fija: <https://gestion-de-aulas.onrender.com>
- Servicio Render: `srv-dc8o8nk0916s738sb1s0` (plan Free, region Singapore)
- Base de datos: TiDB Cloud, base `gestion_aulas`
- Despliegue automatico desde `https://github.com/NoutryCc/gestion-de-aulas` (rama `main`)

Comprobado en produccion: inicio de sesion de administracion y de estudiante, panel `/admin`, mapa `/mapa-3d` y `/api/mis-horarios` (5 horarios).

> El plan Free duerme tras 15 minutos sin visitas; la primera visita tarda ~1 minuto.
