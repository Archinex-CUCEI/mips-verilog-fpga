# Ficha individual

**Nombre:** Moisés Sandoval Gallegos
**Usuario de GitHub:** `Moisespoi333`
**Rol en el proyecto:** FPGA, VGA, E/S, integración, repositorio y tablero
**Fecha:** 29-nov-2026

---

## 1. Mi commit

| Campo | Valor |
|---|---|
| Hash | `[hash corto del commit]` |
| Mensaje | `[mensaje del commit]` |
| Archivo(s) | `[ruta, por ejemplo RTL/core/control_fsm.v]` |
| Enlace | `[URL del commit en GitHub]` |

**¿Qué cambia el commit?** (2 o 3 líneas)

> [Describe en tus palabras qué había antes, qué cambia ahora y en qué parte del código.]

**Fragmento del cambio** (pega las líneas antes/después del `git diff`):

```diff
- [línea anterior]
+ [línea nueva]
```

---

## 2. Traza anotada

**Instrucción trazada:** `[por ejemplo add $t2, $t0, $t1]`
**Tipo:** `[R / I / J]`
**Dirección:** `[0x...]`   **Código de máquina:** `[0x........]`
**Campos:** `[opcode | rs | rt | rd | shamt | funct]` = `[valores]`

**Condiciones iniciales:** `[valores de los registros que usa la instrucción antes de ejecutarla]`

**Captura de ModelSim:** `[inserta aquí la imagen de la forma de onda: estado, PC, IR, A, B y el registro destino]`

| # | Estado | Qué hace la FSM | Señales de control activas | PC | IR | A | B | Resultado |
|---|--------|-----------------|---------------------------|----|----|---|---|-----------|
| 1 | FETCH | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` |
| 2 | DEC | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` |
| 3 | `[EXR / EXI / ADDR / BR / J]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` |
| 4 | `[WBR / WBI / LW / SW]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` |
| 5 | `[WBLW, solo en lw]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` | `[ ]` |

Estados por tipo de instrucción, para guiarte:

| Instrucción | Estados | Ciclos |
|---|---|---|
| add, sub, and, or, slt | FETCH, DEC, EXR, WBR | 4 |
| addi, ori | FETCH, DEC, EXI, WBI | 4 |
| lw | FETCH, DEC, ADDR, LW, WBLW | 5 |
| sw | FETCH, DEC, ADDR, SW | 4 |
| beq, bne | FETCH, DEC, BR | 3 |
| j | FETCH, DEC, J | 3 |

**Anotaciones.** Una línea por estado:

1. FETCH: `[qué se lee, de dónde, y a qué se suma el PC]`
2. DEC: `[qué registros se leen y qué se calcula por adelantado]`
3. `[Estado]`: `[qué hace la ALU, con qué operación (código ALU) y por qué]`
4. `[Estado]`: `[qué se escribe y dónde]`

**Verificación:** `[cómo comprobaste el resultado: valor esperado calculado a mano frente a lo que muestra la simulación]`

---

## 3. Conclusión sobre una decisión o corrección propia

**Decisión o corrección elegida:** `[por ejemplo: avanzar la FSM solo con en / usar multiciclo / framebuffer de 32×32 / aceptar el Plan B]`

**Situación anterior.** ¿Qué había y cuál era el problema?

> [ ]

**Alternativas que consideré.** ¿Qué otras opciones había y por qué no las elegí?

> Hacer el trabajo con 4 personas en lugar de 5 para no realizar la pagina.
> Hacer un proyecto mas simple en el D-10 donde solo mostrabamos el funcionamiento con los led de los displays.

**Evidencia de que funcionó.** Pruebas, simulación o la placa (con el commit o la captura de la sección anterior).

> [ ]

**Qué haría distinto.**

> Haria mas simple todo creo que deje demaciados items en tablero y eligimos un proyecto complejo para el nivel de conocimiento que teniamos

**Qué aprendí.** (2 o 3 líneas, en tus palabras)

> A usar Github con los commits, los tableros y su funcionamiento en general.
> 

---

### Lista antes de entregar

- [ ] El hash del commit existe en el repositorio y es mío.
- [ ] La traza coincide con una simulación que yo ejecuté.
- [ ] Puedo explicar cada fila de la traza sin ayuda.
- [ ] La conclusión está escrita con mis palabras.
- [ ] La sección de IA coincide con la declaración del proyecto.
