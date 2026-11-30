# Ficha individual

**Yamira Celida Canales Gutiérrez** · ICOM · sección D07
Arquitectura de Computadoras · CUCEI, Universidad de Guadalajara
Proyecto final: procesador MIPS monociclo en FPGA DE10-Lite (modalidad A)

## 1. Contribución verificable

| | |
|---|---|
| **Parte del proyecto** | Página web, y ayuda en códigos y documentación del proyecto |
| **Enlace** | FPGA: <https://github.com/Archinex-CUCEI/mips-verilog-fpga.git><br>WEB: <https://github.com/Archinex-CUCEI/mips-web.git> |
| **Qué hace** | La página web explica paso a paso el desarollo del proyecto, la documentación contiene diagramas del proyecto e información de el proyecto, y lo demás en lo que aporte son los códigos para poder hacer nuestro Arkanoid. |

## 2. Traza anotada: `lw $s2, 0($zero)`

Se ejecuta en el PC 0x30 de `prog_main.asm`. Antes, el `sw $t2, 0($zero)` guardó 13 en `mem[0]`.

| Paso | Qué pasa | Por qué |
|---|---|---|
| 1. Búsqueda | PC = 0x30. Se leen los bytes 8C 12 00 00 y forman la palabra 0x8C120000. PC + 4 = 0x34. | Big-endian: `mem[PC]` es el byte más significativo. |
| 2. Campos | opcode 100011 (0x23) · rs 00000 (`$zero`) · rt 10010 (`$s2`) · inmediato 0x0000. | El opcode 0x23 identifica a `lw` (tipo I). |
| 3. Control | RegDst 0 · ALUSrc 1 · MemtoReg 1 · RegWrite 1 · MemRead 1 · MemWrite 0 · Branch 0 · Jump 0 · ALUOp 00. | La unidad de control lee solo el opcode. |
| 4. Operandos | El banco de registros entrega `$zero` = 0. Sign Ext convierte el inmediato a 0x00000000. | `$zero` siempre se lee como 0. |
| 5. ALU | ALUSrc = 1 elige el inmediato. ALUOp 00 → ALU Control 0010 (suma). Dirección = 0 + 0 = 0. | `lw` calcula rs + desplazamiento. |
| 6. Memoria | Con MemRead = 1 se lee `mem[0]` = 13 (0xD). La dirección es múltiplo de 4 y está en rango. | Si no lo fuera, el procesador se detiene sin escribir. |
| 7. Escritura | MemtoReg = 1 elige el dato de memoria y RegDst = 0 elige rt. Con RegWrite = 1, `$s2` = 13. | Branch y Jump valen 0, así que el siguiente PC es PC + 4 = 0x34. |

**Estado antes → después:** `$s2`: 0x00000000 → 0x0000000D. `mem[0]` no cambia. PC: 0x30 → 0x34.

**Cómo reproducirla:** ensambla `prog_main.asm` con `python ensamblador.py prog_main.asm -o prog_main.hex -l prog_main.lst`, carga la imagen, y observa `$s2` y el PC antes y después de esa instrucción (Signal Tap o simulación).

## 3. Decisión o corrección propia

| | |
|---|---|
| **Problema** | Tuvimos un problema casi al final al compilar todos nuestros códigos, ya que subimos un código dos veces y no se sabía en cuál de los dos se estaba ejecutando, y en la pantalla solo nos salía una pantalla negra con líneas blancas de marco, lo que pensamos que era el anterior proyecto ya que la tarjeta no da otro resultado si no compilaba bien nuestros códigos, y guarda el anterior. |
| **Qué decidí o corregí** | La verdad en este paso necesitamos un poco de ayuda de la IA cuando nos aparecía el error y que nos explicara bien que quería decir el error, pero ya después supimos cual poner y ejecutar y cuáles borrar. |
| **Cómo lo comprobé** | Lo comprobamos en la compilación, ya que nos compiló correctamente todo el proyecto y nos apareció por fin el Arkanoid. |
| **Qué aprendí** | Pues la verdad todo el proyecto estuve intentando comprender lo que estabamos haciendo y como funcionaban las cosas, y aunque ahora ya comprendo todo un poco más, no a la perfección, pero comprendí como funciona el banco de registros, la ALU, que es un multiciclo y la diferencia con los otros. |

## Declaración de uso de IA

Se especifica el uso de IA de todo el proyecto en este documento:

<https://github.com/Archinex-CUCEI/mips-verilog-fpga/blob/612339e14413e4fceadf661ee3e2152e13fe663e/DOCS/declaracion_ia.md>
