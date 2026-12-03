# Guía rápida: cómo cambiar cosas

## 1. Dónde está cada cosa

| Qué quieres cambiar | Archivo |
|---|---|
| Textos, campos y botones del login | `templates/index.html` |
| Colores, tipografía, tamaños, diseño | `static/css/estilos.css` |
| Pantalla del panel de administración | `templates/administracion.html` |
| Mapa 3D | `templates/mapa_3d.html` y `mapa_3d/Universidad_Modular_Abierta___San_Miguel_3D_optimizado.html` |
| Rutas, login, permisos, API | `app.py` y `modulos/*.py` |
| Conexión a la base de datos | `config.py` y variables de entorno en Render |
| Materias, horarios, aulas, usuarios | Panel `/admin` (no es código) |

> Todo el proyecto se publica desde tu fork: `arguetamartinex-commits/gestion-de-aulas`, rama `main`.

## 2. Cambios de texto o diseño (flujo normal)

### Opción A: desde el navegador (cambios pequeños)
1. Abre <https://github.com/arguetamartinex-commits/gestion-de-aulas>.
2. Entra al archivo y pulsa el lápiz ✏️.
3. **Commit changes** en la rama `main`.
4. En Render: **Manual Deploy → Deploy latest commit**.
5. Recarga el sitio con **Ctrl+F5**.

### Opción B: desde la PC (recomendado para HTML/CSS/JS)
1. Edita el archivo.
2. Prueba en local:
   ```powershell
   cd C:\Users\ADMIN\gestion-de-aulas
   .\venv\Scripts\python.exe app.py
   ```
   Abre <http://127.0.0.1:5000> (Ctrl+C para detener).
3. Publica:
   ```powershell
   git add -A
   git commit -m "Describe el cambio"
   git push origin main
   ```
4. En Render: **Manual Deploy → Deploy latest commit**.
5. **Ctrl+F5** en el link público.

## 3. Cambios de datos (sin tocar código)

Todo lo de materias, horarios, aulas, docentes, estudiantes e inscripciones se hace desde:

**https://gestion-de-aulas.onrender.com/admin** (usuario `admin`)

También se puede editar directamente en TiDB Cloud → SQL Editor.

## 4. Publicar y revertir

- Desplegar: Render → servicio → **Manual Deploy → Deploy latest commit**.
- Si un cambio rompe algo: Render → **Deploys** → abre el deploy anterior → **Rollback**.
- En Git: `git log --oneline` y `git revert <hash>`.

## 5. Reglas de oro

- **Nunca subas `.env`** (contiene contraseñas). Ya está en `.gitignore`.
- Prueba en local antes de publicar cuando el cambio sea grande.
- El plan Free duerme tras 15 minutos sin visitas: la primera carga tarda ~1 minuto.
