# Mapa de memoria y E/S

Este documento define qué direcciones usa el programa con `lw` y `sw`, y qué pasa con cada una. Es el contrato entre el procesador (Mario, Angel, Edson) y la parte de tarjeta (Moisés). Si algo cambia aquí, se registra en `DOCS/acuerdos.md`.

## Reglas generales

- **Dos espacios separados.** La memoria de instrucciones (la que usa el PC) y la memoria de datos (la que usan `lw` y `sw`) son independientes. Las direcciones de datos empiezan en 0 sin chocar con el programa.
- **Todo cabe en 0x0000 a 0x7FFF.** El ISA mínimo no tiene `lui` ni desplazamientos, así que el programa no puede construir direcciones grandes. Con `$zero` como base y un offset de 16 bits con signo se alcanza de 0x0000 a 0x7FFF, y todo el mapa se queda dentro de ese rango.
- **Acceso por palabra.** `lw` y `sw` siempre leen o escriben 32 bits en una dirección múltiplo de 4. Un registro de E/S ocupa una palabra completa.
- **Orden de bytes: big-endian**, igual que la memoria de instrucciones.
- **Acceso inválido = el procesador se detiene.** Se detiene de forma visible (`LEDR[9]` encendido y el estado congelado), sin escribir nada. Es inválido si ocurre cualquiera de estos casos:
  - la dirección no es múltiplo de 4;
  - algún bit de `addr[31:16]` vale 1;
  - la dirección cae en una zona reservada o fuera de las tablas de abajo;
  - se hace `sw` a un registro de solo lectura.

## Memoria de instrucciones (solo la usa el PC)

| Rango | Tamaño | Uso |
|-------|--------|-----|
| 0x0000 a 0x0FFF | 4 KB (1024 instrucciones) | Programa. Un byte por dirección, big-endian. |

Un PC fuera de este rango o no múltiplo de 4 detiene el procesador (fetch inválido).

## Memoria de datos (`lw` y `sw`)

| Rango | Tamaño | Zona | Acceso |
|-------|--------|------|--------|
| 0x0000 a 0x0FFF | 4 KB (1024 palabras) | RAM de datos | lectura y escritura |
| 0x1000 a 0x3FFF | — | Reservada | inválida |
| 0x4000 a 0x40FF | — | E/S de la tarjeta | según registro |
| 0x4100 a 0x41FF | — | Registros de video (VGA) | según registro |
| 0x4200 en adelante | — | Reservada | inválida |

En las zonas de E/S y de video solo son válidas las direcciones de las tablas de abajo. Cualquier otra palabra dentro de esas zonas (por ejemplo 0x4010) es inválida.

La RAM inicia en 0. Si el programa necesita constantes, se cargan con una imagen de datos o se construyen con `addi` y `ori`. No se precargan registros.

## Registros de E/S de la tarjeta (0x4000)

| Dirección | Nombre | Acceso | Bits | Qué hace |
|-----------|--------|--------|------|----------|
| 0x4000 | LEDR | lectura y escritura | [9:0] | Enciende los LED rojos. |
| 0x4004 | HEX | lectura y escritura | [23:0] | Cada grupo de 4 bits es un dígito hexadecimal: HEX0 en [3:0], HEX1 en [7:4], hasta HEX5 en [23:20]. El puntaje del juego va aquí. |
| 0x4008 | SW | solo lectura | [9:0] | Estado de los interruptores SW[9:0]. |
| 0x400C | KEY | solo lectura | [1:0] | Estado de KEY[1:0] (1 = presionado). |

Los displays solo muestran el registro HEX cuando `SW[4:3] = 00`. Con los otros valores muestran información de depuración del procesador:

| SW[4:3] | Displays muestran |
|---------|-------------------|
| 00 | Registro HEX (lo que escribe el programa) |
| 01 | PC |
| 10 | Resultado de la ALU (ALUOut) |
| 11 | Estado de la FSM y opcode |

### Controles del juego

`KEY[0]` es el reset y `KEY[1]` es el paso en modo paso a paso, así que los controles del Arkanoid usan interruptores que el procesador lee en `SW`:

| Interruptor | Función en el juego |
|-------------|---------------------|
| SW[5] | Mover la pala a la izquierda |
| SW[6] | Mover la pala a la derecha |
| SW[7] | Lanzar la bola / reiniciar |

`SW[2:0]` (velocidad), `SW[4:3]` (qué se muestra) y `SW[9]` (modo paso a paso) los usa el hardware de la tarjeta y no el juego. `SW[8]` queda libre.

## Registros de video (0x4100)

Pantalla VGA de 640 x 480. El hardware dibuja a partir de estos registros y el programa solo escribe los valores. Todos son de lectura y escritura, excepto el contador de cuadros.

| Dirección | Nombre | Acceso | Bits | Qué hace |
|-----------|--------|--------|------|----------|
| 0x4100 | PALA_X | lectura y escritura | [9:0] | Posición horizontal de la pala (esquina izquierda), de 0 a 576. |
| 0x4104 | BOLA_X | lectura y escritura | [9:0] | Posición horizontal de la bola, de 0 a 632. |
| 0x4108 | BOLA_Y | lectura y escritura | [9:0] | Posición vertical de la bola, de 0 a 472. |
| 0x410C | LADRILLOS | lectura y escritura | [7:0] | Un bit por ladrillo de la fila. 1 = el ladrillo se dibuja, 0 = ya se rompió. |
| 0x4110 | ESTADO | lectura y escritura | [1:0] | 0 = jugando, 1 = ganó, 2 = perdió. Cambia el color de fondo. |
| 0x4114 | CUADROS | solo lectura | [15:0] | Contador que sube en 1 cada cuadro de video (cada 1/60 s aprox.). |

### Medidas fijas del juego

| Elemento | Tamaño | Posición |
|----------|--------|----------|
| Pala | 64 x 8 px | y = 440 (fija) |
| Bola | 8 x 8 px | la fija el programa |
| Ladrillos | 8 ladrillos de 80 x 24 px | fila en y = 40 |

El ladrillo `i` ocupa de x = 80·i a 80·i + 79.

### Para qué sirve CUADROS

Con el reloj lento (modo de depuración) el programa no puede depender de un flag que dure poco tiempo. Por eso el juego sincroniza su ritmo así: lee `CUADROS`, y espera en un ciclo hasta que el valor cambie. Eso funciona a cualquier velocidad.

## Ejemplos de uso en ensamblador

Todas las direcciones caben en el offset de 16 bits y se usan con `$zero` como base.

```
lw   $t0, 0x4008($zero)    # leer los interruptores
sw   $t1, 0x4004($zero)    # mostrar el puntaje en los displays
sw   $t2, 0x4100($zero)    # mover la pala
lw   $t3, 0x4114($zero)    # leer el contador de cuadros
```

Para saber si el jugador mueve la pala a la derecha, el programa lee `SW` y aísla el bit 6. Como `andi` no está en el ISA, la máscara se pone primero en un registro:

```
addi $t4, $zero, 0x40      # máscara del bit 6
lw   $t0, 0x4008($zero)    # SW
and  $t0, $t0, $t4         # queda 0 o 0x40
beq  $t0, $zero, no_der    # si es 0, no se movió a la derecha
```

## Qué hace el decodificador de direcciones

El módulo `decodificador_direcciones.v` recibe la dirección y las señales `MemRead` y `MemWrite`, y entrega:

- `sel_ram`, `sel_io` y `sel_vga` (cuál zona se eligió);
- el dato leído, tomado de la zona seleccionada;
- `falla`, que sube cuando se cumple cualquier condición de acceso inválido de este documento y detiene el procesador.

| addr[31:16] | addr[15:12] | addr[11:8] | Zona |
|-------------|-------------|------------|------|
| 0 | 0 | cualquiera | RAM |
| 0 | 4 | 0 | E/S de la tarjeta |
| 0 | 4 | 1 | Registros de video |
| otro caso | | | Inválida |
