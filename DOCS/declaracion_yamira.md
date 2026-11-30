# Declaración de uso de inteligencia artificial, por módulo

Proyecto final de Arquitectura de Computadoras: MIPS de 32 bits multiciclo en Verilog sobre DE10-Lite.
Equipo que entrega: Moisés Sandoval Gallegos y Yamira (yamgtz). Los demás integrantes dejaron de participar.

## Herramienta

- Asistente de IA: **Claude** (Anthropic), usado desde la app de Claude y en sesiones de trabajo con herramientas (archivos, simulación, ensamblador). Modelo configurado: Claude Sonnet 5.5.
- Periodo de uso: del 19 al 29 de noviembre de 2026.`

## Cómo leer las tablas

- **Humano**: lo que escribió o decidió el equipo.
- **IA**: lo que escribió, corrigió o revisó Claude.
- **Verificación**: cómo se comprobó que funciona. Si dice "no verificado", no se probó.

## Módulos de hardware (Verilog)

| Módulo | Archivo | Humano | IA (Claude) | Verificación |
|---|---|---|---|---|
| Banco de registros | `banco_registros.v` | Había una versión propia previa (`BR.v`). `[CONFIRMAR autoría]` | Revisó esa versión y entregó una nueva: reset a 0, `$zero` fijo, habilitación `en`, puertos de depuración. | `tb_banco_registros`, ModelSim |
| PC y siguiente PC | `pc.v`, `siguiente_pc.v` | Definió la regla de saltos (PC+4, beq, bne, j). | Escribió ambos módulos y el testbench. | `tb_pc`, ModelSim |
| Memoria de instrucciones | `memoria_instrucciones.v` | Definió el formato (1 byte por dirección, big-endian). | Escribió el módulo y el testbench. | `tb_memoria_instrucciones` |
| ALU y extensión | `alu.v`, `extension.v` |  versión propia de `alu.v` que se revisó. | Revisó `alu.v` propio (el contenido era correcto) y escribió `extension.v` y el testbench. | `tb_alu` |
| Control de la ALU | `alu_control.v` | **Escrito por Moisés.** | Solo lo revisó y confirmó que era correcto. | `tb_MIPS_Top` |
| Unidad de control (FSM) | `control_fsm.v` | Moisés escribió el primer borrador. | Detectó que el borrador ignoraba `en` y avanzaba cada reloj. Reescribió la FSM para las 12 instrucciones, con códigos de falla. | `tb_MIPS_Top` |
| Procesador completo | `MIPS_Top.v` | Moisés escribió el borrador. | Corrigió la conexión de fallas y agregó los puertos de periféricos y el bus de datos. | `tb_MIPS_Top`, ModelSim |
| Memoria de datos | `memoria_datos.v` | Definió el rango y las reglas de falla. | Escribió el módulo. | `tb_MIPS_Top` |
| Bus de datos (RAM, E/S, framebuffer) | `bus_datos.v` | Decidió el mapa de memoria. | Escribió el decodificador de direcciones. | `tb_MIPS_Top` (prog_io, f7, f8) |
| Framebuffer y salida VGA | `framebuffer.v`, `vga_sync.v`, `vga_fb.v` | Decidió usar un framebuffer de 32×32 celdas (opción A). | Escribió los tres módulos. | `tb_vga_sync`, `tb_vga_fb`; probado en la placa con un degradado de colores |
| Envoltura para la placa | `DE10_Top.v`, `de10_utils.v` | Moisés escribió el primer borrador. | Corrigió el paso por instrucción y las señales de falla. Agregó VGA y sincronización de entradas. | `tb_DE10_Top`; probado en la placa |
| Pines | `pines_de10_vga.qsf` | Pines tomados del `.qsf` oficial de Terasic. | Los combinó en un solo archivo. | Probado en la placa |

## Software y verificación

| Elemento | Archivo | Humano | IA (Claude) | Verificación |
|---|---|---|---|---|
| Ensamblador | `ensamblador.py` | Definió los requisitos del profesor. | Escribió el ensamblador completo. | 18 pruebas unitarias; imágenes idénticas a las verificadas a mano |
| Testbenches | `tb_*.v` | Revisó y ejecutó en ModelSim. | Escribió los testbenches y corrigió errores de ModelSim. | Ejecución en ModelSim |
| Programas de prueba | `prog_main.asm`, `f1`–`f8`, `prog_io`, `prog_patron` | `[CONFIRMAR si el prueba principal es de Moisés]` | Escribió los programas de fallas, E/S y patrón. | `tb_MIPS_Top`, `tb_patron`, placa |
| Arkanoid | `arkanoid_mars.asm`, `gen_arkanoid.py` | **El prototipo en MARS (`arkanoid_mars.asm`) es del equipo.** `[CONFIRMAR]` | Revisó el prototipo y lo portó al mapa de memoria con framebuffer. Generó `arkanoid.asm` con la macro expandida. | **No verificado.** Ensambla (219 instrucciones), pero no se simuló ni se probó en la placa. |

## Documentación

| Elemento | Humano | IA (Claude) |
|---|---|---|
| `acuerdos.md` y `mapa_memoria.md` | Moisés tomó las decisiones. | Claude redactó los documentos. |
| Explicaciones de Quartus, ModelSim y diagnóstico en placa | Moisés ejecutó cada paso. | Claude indicó los pasos y ayudó a interpretar errores. |
| Página web, reporte, README | Yamira diseñó la página: definió el estilo visual, la organización de las secciones y el contenido. También agregó elementos que faltaban y que estaban en otras versiones. | Claude revisó la página y corrigió errores (ortografía, redacción y detalles de contenido). También propuso sugerencias para mejorar el contenido, que el equipo evaluó y decidió si aplicar |

## Estado real del proyecto (resumen honesto)

- El procesador de 12 instrucciones, su ensamblador y sus pruebas pasaron en simulación.
- En la placa: el procesador corre, y la VGA muestra el degradado de colores. Es decir, el framebuffer, los pines y la salida de video funcionan.
- El juego Arkanoid **no corrió** en la placa.

## Declaración

- Reconocemos que Claude escribió una parte sustancial del código y de los testbenches listados arriba.
- No se usó IA para fabricar resultados: las pruebas listadas se ejecutaron en ModelSim y las de placa, en la DE10-Lite.
- También se uso en la parte de el código para nuestra página web.
- Y completar la información de algunas tablas

