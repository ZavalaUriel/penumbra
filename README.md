# Penumbra 2.0.0

Videojuego de acción y disparos en 3D en tercera o primera persona, desarrollado en Godot Engine 4.7
para la asignatura Creación de Videojuegos (IDGS1003, Universidad Tecnológica de León).

La Matriarca de las Sombras devoró los recuerdos del reino de Alba. Aurora, la cazadora más joven de la
Guardia del Alba, recorre tres capítulos recuperando los **Ecos** —fragmentos de luz con los recuerdos de
su gente— hasta descubrir quién es en realidad la Matriarca.

## Descargar y jugar

Descarga el paquete de tu sistema en **Releases** (<https://github.com/ZavalaUriel/penumbra/releases/latest>):

| Sistema | Archivo | Cómo se abre |
|---|---|---|
| Windows 10/11 (64 bits) | `Penumbra_2.0.0_windows.zip` | Descomprimir y abrir `Penumbra.exe` (SmartScreen: *Más información → Ejecutar de todas formas*) |
| Linux x86_64 | `Penumbra_2.0.0_linux.tar.gz` | `tar xzf Penumbra_2.0.0_linux.tar.gz && ./Penumbra.x86_64` |
| macOS (Intel y Apple Silicon) | `Penumbra_2.0.0_macos.zip` | Descomprimir; la primera vez, clic derecho sobre *Penumbra* → *Abrir* |
| Navegador | `Penumbra_2.0.0_web.zip` | Servir la carpeta con un servidor web (`python3 -m http.server`) y abrir `index.html` en Chrome |
| Android 7.0 o superior | `Penumbra_2.0.0_android.apk` | Permitir *Instalar apps desconocidas* y abrir el APK. Tiene controles táctiles en pantalla |

Para comprobar que la descarga no está dañada: `sha256sum -c SHA256SUMS.txt`.

Requisitos mínimos: procesador de 4 núcleos, 8 GB de RAM, gráficos compatibles con OpenGL 3.3 (u OpenGL ES 3.0
en Android) y 300 MB libres.

## Controles

| Teclado y mouse | Control | Acción |
|---|---|---|
| W A S D / flechas | Palanca izquierda | Moverse |
| Mouse | Palanca derecha | Mover la cámara |
| Espacio | A | Saltar (doble salto con el Amuleto) |
| Clic izquierdo | RT | Disparar |
| Clic derecho (mantener) | LT | Apuntar: zoom y mira |
| R | X | Recargar |
| Q / rueda / 1-6 | Y / LB / RB | Cambiar de arma |
| V | Select | Primera / tercera persona |
| E | B | Interactuar (vida extra, caja de la suerte) |
| F | Cruceta arriba | Comprar munición en el santuario |
| Esc / P | Start | Pausa |

En teléfono: joystick a la izquierda, arrastrar en la mitad derecha para mirar y botones en pantalla.

## Novedades de la versión 2.0

- **Armas de fuego**: pistola, revólver, escopeta, subfusil, rifle de asalto y francotirador, cada una con
  daño, cadencia, cargador, recarga, dispersión y zoom propios.
- **Munición y su administración**: cargador por arma y reserva por tipo (ligera, magnum, cartuchos y rifle),
  cajas de munición en los niveles, munición que sueltan las Sombras y compra en el Santuario de Nix.
- **Cajas de la suerte**: entregan un arma al azar con poca munición; si te quedas sin balas aparece una cerca.
- **Cámara**: tercera persona sobre el hombro, apuntado con zoom y mira, y primera persona con la tecla V.
- **Modelos 3D animados** para Aurora, las Sombras y la Matriarca, y escenarios decorados con modelos 3D.
- **Historia**: introducción, interludios y epílogo narrados; cada Eco cuenta un recuerdo.
- **Capítulo 3: Corazón de la Sombra** y la pelea final contra la Matriarca (dos fases, ráfagas, ondas e invocaciones).
- «Continuar» desde el último capítulo, soporte para control y controles táctiles.

## Abrir el código en Godot

Abre Godot 4.7 (versión estándar), usa **Importar**, selecciona `project.godot` y presiona **F5**.
Usa el renderizador **Compatibilidad** (OpenGL 3.3), así que corre en laptops con gráficos integrados.

## Prueba automatizada

```
godot --headless -s res://pruebas/prueba_penumbra.gd
```

Recorre 51 casos: historia, movimiento, armas y munición, cajas de la suerte, santuario, vidas, portales,
los tres capítulos y la pelea contra la Matriarca.

## Carpetas

- `scenes/` escenas (niveles, jugador, enemigos, objetos, interfaz, historia y menú)
- `scripts/` código GDScript comentado
- `modelos/` modelos 3D de terceros con licencia CC0 (ver créditos)
- `audio/` efectos y música generados para el proyecto
- `ui/` íconos del HUD y tema visual
- `pruebas/` prueba automatizada
- `herramientas/` scripts para tomar capturas y generar el ícono

## Créditos

Diseño, programación y documentación: José Luis Uriel Zavala Zavala.
Modelos 3D (licencia CC0, dominio público): KayKit Character Pack Adventures, Skeletons y Dungeon Remastered
por Kay Lousberg; Nature Kit por Kenney; Ultimate Gun Pack por Quaternius. Las licencias están en `modelos/`.
Motor: Godot Engine 4.7 (MIT).
