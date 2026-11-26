# Issue #31: Renderizador VGA: pala, bola, ladrillos y puntos desde los registros del juego

## Resumen
Implementación del subsistema de video VGA ($640 \times 480$ @ $60\text{ Hz}$) respaldado por un framebuffer de doble puerto de $32 \times 32$ celdas de 12 bits (`RGB 4-4-4`) mapeado en memoria (`0x1000..0x1FFF`). Cada celda se escala en hardware a $20 \times 15$ píxeles en el monitor.

## Mapa de memoria del procesador
- `0x0000 .. 0x0FFF`: RAM de datos del procesador (4 KiB).
- `0x1000 .. 0x1FFF`: Framebuffer VGA $32 \times 32$ (4 KiB). Dirección de celda $(x, y)$: `0x1000 + 128*y + 4*x`. Bits `[11:0]` = `{R[3:0], G[3:0], B[3:0]}`.
- `0x4000 .. 0x4FFF`: Espacio reservado para E/S de la tarjeta (`HEX`, `LEDR`, `SW`, `KEY`, `CUADROS`).

## Archivos incluidos y ubicación en el repositorio
- `RTL/vga_framebuffer.v`: Memoria de doble puerto ($1024 \times 12$ bits) con escalado $20 \times 15$ y salida RGB registrada.
- `RTL/MIPS_Top.v`: Decodificador de direcciones actualizado para enrutar `sw` en `0x1000..0x1FFF` hacia el framebuffer.
- `RTL/DE10_Video_Top.v`: Módulo *top* de integración con el procesador multiciclo, `vga_sync` y `vga_framebuffer`.
- `VERIF/tb_vga_fb.v`: Banco de pruebas que verifica escritura de pala, bola, ladrillos y puntos, escalado $20 \times 15$ y blanking.
- `SRC/arkanoid_fpga.asm`: Programa en ensamblador MIPS adaptado al framebuffer en `0x1000` con barra visual de puntos en la fila 31.

## Criterio de terminado ("Se ve en el monitor")
1. Simulación `VERIF/tb_vga_fb.v` finaliza con `PASA`.
2. Síntesis en Quartus con `DE10_Video_Top` como entidad principal y visualización en monitor VGA de pala, bola, ladrillos, vidas y barra de puntos.
