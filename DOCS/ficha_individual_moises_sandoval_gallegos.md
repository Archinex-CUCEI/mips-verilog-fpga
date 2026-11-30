# Ficha individual

## 1. Datos del integrante

| Campo | Dato |
| :--- | :--- |
| **Nombre** | Moisés Sandoval Gallegos |
| **Código** | 221607207 |
| **Repositorio (versión evaluable)** | **FPGA:** https://github.com/Archinex-CUCEI/mips-verilog-fpga.git <br> **WEB:** https://github.com/Archinex-CUCEI/mips-web.git |

---

## 2. Contribución verificable

Fui el encargado del manejo del GitHub, además de hacer las simulaciones en Quartus de la tarjeta DE10-Lite como la prueba RARO, una prueba del funcionamiento y junto a Yamira se realizó la simulación del juego de Arkanoid.

| Módulo / tarea | Qué hice | Evidencia / Enlace |
| :--- | :--- | :--- |
| **Banco de registros + testbench** | Revisé las descripciones hechas por la IA. | [Link del GitHub](#) |
| **Integración en la FPGA: DE10_Top, VGA, framebuffer, E/S mapeada** | Revisé la integración de módulos y la conexión de señales/mapeo de E/S en el entorno del core y FPGA. | [Link del GitHub](#) |
| **Programa Arkanoid (`SRC/arkanoid_fpga.asm`) y su hex** | Revisé los archivos del proyecto en Quartus y se realizó la simulación del juego de Arkanoid. | [Link del GitHub](#) |
| **Ensamblador** | Revisé las descripciones hechas por la IA y verifiqué su coherencia con el diseño del núcleo. | [Link del GitHub](#) |

*(Nota: Reemplaza los `#` en la columna de enlaces con las URLs directas a los commits o archivos correspondientes en tu repositorio).*

---

## 3. Traza anotada reproducible

* **Instrucción:** `add $t2, $t0, $t1` (palabra `0x01095021`) *(Ejemplo de formato R; también aplica para instrucciones tipo I como `addi $s5, $zero, -1` -> `0x2415FFFF`)*.
* **Cómo reproducirla:** *(Completar con el comando o pasos exactos: simulador, testbench, `SW[1]=1 + KEY[1]` en la tarjeta, etc.)*

### Traza de ejecución etapa por etapa (FSM)

| # | Estado | Qué hace la FSM | PC | IR | A | B | Resultado |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **1** | **FETCH (0)** | Lee la instrucción de la memoria en `PC = 0x08` y la guarda en `IR`. Suma 4 al `PC`. | `0x0C` | `0x01095021` | *(anterior)* | *(anterior)* | `IR` cargado |
| **2** | **DEC (1)** | Decodifica y lee `$t0` y `$t1` del banco de registros hacia `A` y `B`. | `0x0C` | `0x01095021` | `0x0A` | `0x03` | `A = 10`, `B = 3` |
| **3** | **EXR (2)** | La ALU opera `A` y `B`. El campo `funct` (`0x21`) selecciona la suma. | `0x0C` | `0x01095021` | `0x0A` | `0x03` | `ALUOut = 0x0D` |
| **4** | **WBR (3)** | Escribe `ALUOut` en el registro `rd` (`$t2`) y regresa a `FETCH`. | `0x0C` | `0x01095021` | `0x0A` | `0x03` | `$t2 = 0x0D` (13) |

---

## 4. Conclusión sobre una decisión o corrección propia

* **Problema:** El Arkanoid corría demasiado rápido en la tarjeta (el retardo `DELAY 6000` venía del prototipo en MARS; a 50 MHz con MIPS multiciclo daba ~800 pasos de bola por segundo) y la bola quedaba en un ciclo sin romper todos los ladrillos.
* **Causa:** El reloj era demasiado rápido haciendo que la pantalla se congele o que vaya demasiado rápido.
* **Decisión:** *Pacing* con el contador de cuadros VGA en `0x4010` (3 cuadros por paso) y zona de golpe variable de la pala.
* **Comprobación:** *(Completar con la forma en que se verificó el arreglo en la simulación o en la tarjeta física).*
* **Qué aprendí / qué haría distinto:** Aprendí a cómo ir buscando las posibles causas del problema. Además, tomaría más días para realizar las pruebas finales, ya que al final se tuvo una presión innecesaria con la fecha límite de entrega.

---

## 5. Declaración de uso de IA

Se especifica el uso de IA de todo el proyecto en el siguiente documento:
* [Declaración de uso de IA - Archinex-CUCEI](https://github.com/Archinex-CUCEI/mips-verilog-fpga/blob/6f2339e14413e4fceadf661ee3e2152e13fe663e/DOCS/declaracion_ia.md)