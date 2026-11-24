# Unidad de control (FSM) y ALU Control – MIPS 32 bits multiciclo

Tabla fusionada: estados de la FSM, señales de control y código de ALU Control para las 12 instrucciones mínimas (`add, sub, and, or, slt, addi, ori, lw, sw, beq, j`). `ori` usa **extensión con ceros** (`ExtOp = 0`); `addi`, `lw`, `sw` y el desplazamiento de `beq` usan extensión con signo.

## 1. Decodificación (opcode / funct)

| Instrucción | Tipo | opcode | funct | Estado de ejecución |
|---|---|---|---|---|
| add | R | 000000 | 100001 (21) | EX_R |
| sub | R | 000000 | 100011 (23) | EX_R |
| and | R | 000000 | 100100 (24) | EX_R |
| or  | R | 000000 | 100101 (25) | EX_R |
| slt | R | 000000 | 101010 (2A) | EX_R |
| addi | I | 001001 (09) | – | EX_ADDI |
| ori  | I | 001101 (0D) | – | EX_ORI |
| lw   | I | 100011 (23) | – | ADDR → MEM_RD |
| sw   | I | 101011 (2B) | – | ADDR → MEM_WR |
| beq  | I | 000100 (04) | – | EX_BEQ |
| j    | J | 000010 (02) | – | EX_J |

Cualquier otro opcode, o un funct no listado con opcode 000000, lleva a `HALT` (instrucción ilegal, sin escrituras).

## 2. Definición de señales

| Señal | Ancho | Significado |
|---|---|---|
| PCWrite | 1 | Carga PC incondicionalmente. |
| PCWriteCond | 1 | Carga PC si `Zero = 1` (beq). |
| PCSource | 2 | 00 = PC+4 · 01 = ALUOut (destino de beq) · 10 = `{PC[31:28], idx[25:0], 2'b00}` |
| IRB | 2 | Índice del byte que se escribe en IR (0 = bits 31:24 … 3 = bits 7:0). |
| IRWrite | 1 | Habilita la carga del byte `IRB` de IR. La dirección de la ROM es `{PC[31:2], IRB}`. |
| PCIRWrite | 1 | Guarda PC de la instrucción actual en `PC_IR`. |
| ALUSrcA | 1 | 0 = PC · 1 = A (`R[rs]`) |
| ALUSrcB | 2 | 00 = B (`R[rt]`) · 01 = inmediato extendido (según ExtOp) · 11 = `SignExt(imm) << 2` |
| ExtOp | 1 | 1 = extensión con signo · **0 = extensión con ceros (ori)** |
| ALUOp | 2 | 00 = suma · 01 = resta · 10 = según funct · 11 = OR (ori) |
| MemRead / MemWrite | 1 | Memoria de datos (solo con dirección válida y alineada). |
| RegWrite | 1 | Escribe el banco de registros (se descarta si el destino es `$0`). |
| RegDst | 1 | 0 = rt · 1 = rd |
| MemtoReg | 1 | 0 = ALUOut · 1 = MDR |
| Halt | 1 | Detiene la ejecución y enciende el indicador de error/fin. |

## 3. ALU Control

| ALUOp | funct[5:0] | Operación | ALUControl (4 bits) |
|---|---|---|---|
| 00 | X | ADD | 0010 |
| 01 | X | SUB | 0110 |
| 11 | X | OR (ori) | 0001 |
| 10 | 100001 | ADD | 0010 |
| 10 | 100011 | SUB | 0110 |
| 10 | 100100 | AND | 0000 |
| 10 | 100101 | OR  | 0001 |
| 10 | 101010 | SLT (con signo) | 0111 |
| 10 | otro | ilegal → HALT | – |

Banderas: `Zero = (resultado == 0)`. `SLT` produce `0x00000001` si `A < B` con signo (comparación `A[31]^B[31] ? A[31] : diff[31]`) y `0` en otro caso.

## 4. FSM fusionada con ALU Control (tabla principal)

`—` = no importa / inactivo (valor 0 en la implementación).

| Estado | Acción | PCWrite | PCWriteCond | PCSource | IRWrite (IRB) | PCIRWrite | ALUSrcA | ALUSrcB | ExtOp | ALUOp | ALUControl | MemRead | MemWrite | RegWrite | RegDst | MemtoReg | Siguiente estado |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **F0** | `IR[31:24] ← ROM[PC]`; `PC_IR ← PC`; verifica PC alineado y en rango | 0 | 0 | — | 1 (0) | 1 | — | — | — | — | — | 0 | 0 | 0 | — | — | F1 (si PC inválido → HALT) |
| **F1** | `IR[23:16] ← ROM[PC+1]` | 0 | 0 | — | 1 (1) | 0 | — | — | — | — | — | 0 | 0 | 0 | — | — | F2 |
| **F2** | `IR[15:8] ← ROM[PC+2]` | 0 | 0 | — | 1 (2) | 0 | — | — | — | — | — | 0 | 0 | 0 | — | — | F3 |
| **F3** | `IR[7:0] ← ROM[PC+3]`; `PC ← PC+4` | 1 | 0 | 00 | 1 (3) | 0 | — | — | — | — | — | 0 | 0 | 0 | — | — | DEC |
| **DEC** | `A←R[rs]`, `B←R[rt]`; `ALUOut ← PC + (SignExt(imm)<<2)` (destino de beq) | 0 | 0 | — | 0 | 0 | 0 | 11 | — | 00 | 0010 | 0 | 0 | 0 | — | — | según opcode (tabla 5) |
| **EX_R** | `ALUOut ← A op B` | 0 | 0 | — | 0 | 0 | 1 | 00 | — | 10 | por funct (0010/0110/0000/0001/0111) | 0 | 0 | 0 | — | — | WB_R |
| **WB_R** | `R[rd] ← ALUOut` | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 0 | 0 | 1 | 1 | 0 | F0 |
| **EX_ADDI** | `ALUOut ← A + SignExt(imm)` | 0 | 0 | — | 0 | 0 | 1 | 01 | **1** | 00 | 0010 | 0 | 0 | 0 | — | — | WB_I |
| **EX_ORI** | `ALUOut ← A \| ZeroExt(imm)` | 0 | 0 | — | 0 | 0 | 1 | 01 | **0** | 11 | 0001 | 0 | 0 | 0 | — | — | WB_I |
| **WB_I** | `R[rt] ← ALUOut` | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 0 | 0 | 1 | 0 | 0 | F0 |
| **ADDR** | `ALUOut ← A + SignExt(desp)`; valida rango y alineación a 4 | 0 | 0 | — | 0 | 0 | 1 | 01 | 1 | 00 | 0010 | 0 | 0 | 0 | — | — | lw → MEM_RD · sw → MEM_WR · inválido → HALT |
| **MEM_RD** | `MDR ← DMEM[ALUOut]` | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 1 | 0 | 0 | — | — | WB_LW |
| **WB_LW** | `R[rt] ← MDR` | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 0 | 0 | 1 | 0 | 1 | F0 |
| **MEM_WR** | `DMEM[ALUOut] ← B` | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 0 | 1 | 0 | — | — | F0 |
| **EX_BEQ** | `A − B`; si `Zero`, `PC ← ALUOut` (destino calculado en DEC) | 0 | 1 | 01 | 0 | 0 | 1 | 00 | — | 01 | 0110 | 0 | 0 | 0 | — | — | F0 |
| **EX_J** | `PC ← {PC[31:28], idx, 00}` | 1 | 0 | 10 | 0 | 0 | — | — | — | — | — | 0 | 0 | 0 | — | — | F0 |
| **HALT** | Error o fin observable; sin escrituras | 0 | 0 | — | 0 | 0 | — | — | — | — | — | 0 | 0 | 0 | — | — | HALT (Halt = 1) |

Notas de implementación:

- En `EX_BEQ` el PC toma el valor *anterior* del registro `ALUOut` (destino calculado en `DEC`), porque `ALUOut` se actualiza en el mismo flanco de reloj.
- `PC` ya vale `PC_IR + 4` desde `F3`, por lo que el destino de beq es `PC_IR + 4 + (SignExt(imm) << 2)`, como pide la consigna.
- `A`, `B`, `ALUOut` y `MDR` son registros intermedios con reset a cero; `IR` y `PC_IR` se cargan con las habilitaciones indicadas.
- Si `rd = 0` (o `rt = 0` en tipo I), `RegWrite` puede estar en 1 pero el banco de registros descarta la escritura.
- Los accesos inválidos (`ADDR` fuera de rango o desalineado, PC desalineado o fuera del programa, opcode/funct ilegal) pasan a `HALT` sin activar `MemWrite` ni `RegWrite`.

## 5. Transiciones desde DEC y ciclos por instrucción

| opcode | Camino de estados | Ciclos |
|---|---|---|
| R (000000) | F0→F1→F2→F3→DEC→EX_R→WB_R | 7 |
| addi (001001) | F0→F1→F2→F3→DEC→EX_ADDI→WB_I | 7 |
| ori (001101) | F0→F1→F2→F3→DEC→EX_ORI→WB_I | 7 |
| lw (100011) | F0→F1→F2→F3→DEC→ADDR→MEM_RD→WB_LW | 8 |
| sw (101011) | F0→F1→F2→F3→DEC→ADDR→MEM_WR | 7 |
| beq (000100) | F0→F1→F2→F3→DEC→EX_BEQ | 6 |
| j (000010) | F0→F1→F2→F3→DEC→EX_J | 6 |
| otro | …→DEC→HALT | – |

## 6. Control por instrucción (resumen)

| Instrucción | ExtOp | ALUSrcB | ALUOp | ALUControl | RegDst | MemtoReg | RegWrite | MemRead | MemWrite | Salto |
|---|---|---|---|---|---|---|---|---|---|---|
| add | – | 00 | 10 | 0010 | 1 | 0 | 1 | 0 | 0 | PC+4 |
| sub | – | 00 | 10 | 0110 | 1 | 0 | 1 | 0 | 0 | PC+4 |
| and | – | 00 | 10 | 0000 | 1 | 0 | 1 | 0 | 0 | PC+4 |
| or  | – | 00 | 10 | 0001 | 1 | 0 | 1 | 0 | 0 | PC+4 |
| slt | – | 00 | 10 | 0111 | 1 | 0 | 1 | 0 | 0 | PC+4 |
| addi | 1 (signo) | 01 | 00 | 0010 | 0 | 0 | 1 | 0 | 0 | PC+4 |
| **ori** | **0 (ceros)** | 01 | 11 | 0001 | 0 | 0 | 1 | 0 | 0 | PC+4 |
| lw | 1 | 01 | 00 | 0010 | 0 | 1 | 1 | 1 | 0 | PC+4 |
| sw | 1 | 01 | 00 | 0010 | – | – | 0 | 0 | 1 | PC+4 |
| beq | – | 00 | 01 | 0110 | – | – | 0 | 0 | 0 | PCWriteCond·Zero → ALUOut |
| j | – | – | – | – | – | – | 0 | 0 | 0 | PCWrite, PCSource=10 |

Verificación de `ori` en pruebas: `ori $t0, $zero, 0xFFFF` debe dejar `$t0 = 0x0000FFFF` (con extensión con signo daría `0xFFFFFFFF`); `addi $t0, $zero, -1` debe dejar `0xFFFFFFFF`.
