# Cam to HD

App nativa sencilla para macOS que:

- escanea una carpeta de origen, por ejemplo una camara DJI o una tarjeta SD montada;
- usa un destino principal de copia, por ejemplo tu disco externo;
- puede revisar una o varias carpetas o discos de referencia al mismo tiempo;
- compara los videos por `nombre + tamano`;
- muestra solo los videos que faltan;
- copia al destino solo los archivos pendientes.

## Como abrirla

Desde la carpeta del proyecto:

```bash
swift run
```

## Como generar la `.app`

Desde la carpeta del proyecto:

```bash
chmod +x scripts/build_app.sh
./scripts/build_app.sh
open "dist/Cam to HD.app"
```

Eso genera una app lista para abrir con doble clic en:

`dist/Cam to HD.app`

Tambien puedes abrir la carpeta en Xcode si luego quieres evolucionarla mas.

## Flujo

1. Elige la carpeta de origen.
2. Elige el `Destino de copia`.
3. Añade una o varias `Ubicaciones a revisar`.
4. Pulsa `Analizar`.
5. Revisa la lista de videos pendientes.
6. Pulsa `Copiar faltantes`.

## Como funciona ahora el destino

- El `Destino de copia` es donde se guardaran los videos que falten.
- Las `Ubicaciones a revisar` son todos los discos o carpetas donde quieres buscar si ese video ya existe.
- El `Destino de copia` tambien se incluye automaticamente en la revision.

## Detalle importante

Ahora mismo el criterio de comparacion es `nombre del archivo + tamano`.

Eso funciona bien para muchos flujos de camara, pero en una siguiente version podriamos mejorar la deteccion con:

- hash parcial del archivo;
- fecha de creacion;
- deteccion de duplicados con el mismo nombre en distintas sesiones;
- copia automatica a una estructura por fecha o proyecto.
