# Registro de acuerdos

Proyecto final de Arquitectura de Computadoras: MIPS de 32 bits en Verilog sobre FPGA (Terasic DE10-Lite, MAX 10 10M50DAF484C7G, Quartus Prime Lite 25.1).

Equipo: Moisés Sandoval Gallegos, Yamira, Mario, Angel y Edson.

Cada acuerdo lleva fecha, decisión, motivo y quién lo registró. Si un acuerdo cambia, no se borra: se agrega una fila nueva que lo reemplaza.

## Acuerdos vigentes

| # | Fecha | Acuerdo | Motivo | Registró |
|---|-------|---------|--------|----------|
| 1 | 19-nov-2026 | **Algoritmo de demostración: Arkanoid** (versión mínima: una pala, una bola, una fila de ladrillos y puntaje en los displays). | El profesor confirmó que Arkanoid es lo que demuestra la ejecución del algoritmo en la tarjeta. Usa ciclo, decisión y `lw`/`sw`. | Moisés |
| 2 | 19-nov-2026 | **Entrada/salida mapeada a memoria**: el programa accede a periféricos (VGA, displays, botones) con `lw` y `sw` a direcciones de una zona de E/S, a través de un decodificador de direcciones. | Permite que el MIPS controle el juego usando solo las instrucciones del ISA mínimo. La zona de E/S se documenta en `DOCS/mapa_memoria.md`. | Moisés |
| 3 | 19-nov-2026 | **Arquitectura multiciclo** (estados FETCH, DECODE, EXEC, MEM, WB; registros intermedios IR, A, B, ALUOut y MDR). | Es la arquitectura que mejor se explica en la defensa con buffers visibles. | Moisés |
| 4 | 19-nov-2026 | **Plan B: monociclo**, con sus registros documentados, si el multiciclo no simula correctamente el **martes 24-nov**. | Proteger la fecha de entrega. | Moisés |
| 5 | 19-nov-2026 | **Fecha de entrega: domingo 29-nov-2026.** | Indicada por el profesor. | Moisés |
| 6 | 19-nov-2026 | **Defensa individual y demo: lunes 30-nov-2026.** | Indicada por el profesor. La defensa es sin IA. | Moisés |

## Decisiones de diseño tomadas del documento del profesor

- ISA mínimo: `add` (funct 0x21), `sub` (0x23), `and` (0x24), `or` (0x25), `slt` (0x2A), `addi` (opcode 0x09), `ori` (0x0D, inmediato con extensión de ceros), `lw` (0x23), `sw` (0x2B), `beq` (0x04), `j` (0x02).
- Memoria de instrucciones de 1 byte por dirección, big-endian. El PC inicia en 0 y siempre está alineado a 4.
- `beq`: destino = PC + 4 + 4 × signext(imm). `j`: destino = PC+4[31:28] ∥ index ∥ 00. Sin delay slot.
- Los 32 registros inician en 0 y `$zero` siempre vale 0. No se precargan registros.
- Acceso inválido a memoria de datos o fetch inválido: el procesador se detiene de forma visible y no escribe.
- Ensamblador propio, con diagnóstico por línea, listado e imagen de memoria de 1 byte por dirección.

## Reloj y manejo en la tarjeta

- Todo el diseño usa el reloj de 50 MHz con una señal de habilitación `en`. El PC y el banco de registros solo escriben si `en` está activo.
- `SW[2:0]`: velocidad. `SW[9]`: modo paso a paso con `KEY[1]` antirrebote. `KEY[0]`: reset. `SW[4:3]`: qué se muestra en los displays.

## Pendientes por confirmar con el profesor

| Tema | Postura mientras tanto |
|------|------------------------|
| Instrucción número 12 (el texto dice 12 y la lista trae 11) | Se incluye `bne`. |
| Plan B de salida si falla el VGA (mostrar el juego en LEDs y displays) | No se usa sin aceptación del profesor. |
| Formato de la imagen de memoria | `.hex` de 8 bits por línea. |
| Usuario de GitHub del profesor | Pedirlo para invitarlo como colaborador. |

## Responsables principales

| Persona | Responsabilidad |
|---------|-----------------|
| Moisés | FPGA, VGA, E/S, integración, repositorio y tablero. |
| Yamira | Página, reporte, README y documentación. |
| Mario | Banco de registros, memoria de instrucciones, ensamblador y pruebas. |
| Angel | Camino de datos: PC, ALU, extensión, memoria de datos y `MIPS_Top`. |
| Edson | Unidad de control (FSM), ALU Control, pseudocódigo y ensamblador de Arkanoid. |

## Calendario clave

| Fecha | Hito |
|-------|------|
| Mar 24-nov | Multiciclo simulando, o se activa el Plan B. |
| Mié 25 y jue 26-nov | Integración, pruebas, sitio y prueba en la tarjeta. |
| Sáb 28-nov | Etiqueta `v1.0` del repositorio. |
| Dom 29-nov | **Entrega.** |
| Lun 30-nov | **Defensa individual y demo.** |
