# =====================================================================
#  ARKANOID - prototipo en MARS con el conjunto minimo de la ISA
#  Instrucciones usadas (codificacion identica a la del proyecto):
#     R: addu(21) subu(23) and(24) or(25) slt(2A)   -> add/sub del proyecto
#     I: addiu(09) ori(0D) lw(23) sw(2B) beq(04)
#     J: j(02)
#  NO se usan: lui, sll, bne, jal, jr, syscall, li, move ni otras pseudoinstrucciones.
#  (el unico recurso del ensamblador es .macro/.eqv, que no genera instrucciones nuevas)
#
#  CONFIGURACION EN MARS
#   1. Settings: desactivar "Delayed branching" (el modelo no tiene ranura de retardo).
#   2. Tools > Bitmap Display:
#        Unit width 8, Unit height 8, Display width 256, Display height 256,
#        Base address = 0x10008000 ($gp)  -> cuadricula de 32 x 32. Connect to MIPS.
#   3. Tools > Keyboard and Display MMIO Simulator: Connect to MIPS.
#   4. Assemble, Run (velocidad al maximo; ajustar DELAY si va muy rapido o lento).
#   5. Teclas (escribir en el area inferior del MMIO Simulator):  a = izquierda, d = derecha, q = salir
#
#  MAPA DE REGISTROS
#   $gp  base del display (0x10008000)      $s0 base MMIO teclado (0xFFFF0000)
#   $s1  x de la pala (0..26, ancho 6)      $s2  x de la bola      $s3  y de la bola
#   $s4  dx (+1/-1)                         $s5  dy (+1/-1)
#   $s6  ladrillos restantes                $s7  vidas
#   $a0 rojo  $a1 blanco  $a2 amarillo  $a3 cian  $v1 verde  (constantes de color)
#   $t0-$t4 temporales, $t9 temporal de la macro calc_addr
#
#  DIRECCION DE PIXEL = $gp + y*128 + x*4   (cuadricula de 32 columnas, 4 bytes por pixel)
#
#  RESULTADO OBSERVABLE (punto final: autosalto 'fin: j fin')
#     0x1000A000($gp+8192) = ladrillos restantes
#     0x1000A004($gp+8196) = vidas restantes
#     0x1000A008($gp+8200) = 1 gana | 0 pierde | 2 salir con 'q'
# =====================================================================

.eqv DELAY 6000

# dir = $gp + 128*y + 4*x     (usa $t9)
.macro calc_addr(%d, %x, %y)
    addu %d, %y, %y          # y*2
    addu %d, %d, %d          # y*4
    addu %d, %d, %d          # y*8
    addu %d, %d, %d          # y*16
    addu %d, %d, %d          # y*32
    addu %d, %d, %d          # y*64
    addu %d, %d, %d          # y*128
    addu $t9, %x, %x         # x*2
    addu $t9, $t9, $t9       # x*4
    addu %d, %d, $t9
    addu %d, %d, $gp
.end_macro

.text
.globl main
main:
    # ---- Constantes de 32 bits sin lui: se desplaza 16 veces sumando consigo mismo ----
    ori   $s0, $zero, 0xFFFF         # -> 0xFFFF0000 (MMIO)
    ori   $a0, $zero, 0x00FF         # -> 0x00FF0000 (rojo)
    ori   $t0, $zero, 16
desp:
    addu  $s0, $s0, $s0
    addu  $a0, $a0, $a0
    addiu $t0, $t0, -1
    beq   $t0, $zero, desp_fin
    j     desp
desp_fin:
    ori   $a1, $a0, 0xFFFF           # blanco   0xFFFFFF
    ori   $a2, $a0, 0xFF00           # amarillo 0xFFFF00
    ori   $a3, $zero, 0xFFFF         # cian     0x00FFFF
    ori   $v1, $zero, 0xFF00         # verde    0x00FF00

    # ---- Estado inicial ----
    ori   $s1, $zero, 13             # x pala
    ori   $s2, $zero, 16             # x bola
    ori   $s3, $zero, 20             # y bola
    ori   $s4, $zero, 1              # dx
    addiu $s5, $zero, -1             # dy
    ori   $s6, $zero, 0              # ladrillos (se cuentan al dibujar)
    ori   $s7, $zero, 3              # vidas

    # ---- Indicador de vidas (fila 31, columnas 0..2) ----
    sw    $a0, 3968($gp)
    sw    $a0, 3972($gp)
    sw    $a0, 3976($gp)

    # ---- Ladrillos: filas 2..4, columnas 2..29 (3 x 28 = 84) ----
    addiu $t0, $gp, 264              # dir de (2,2)
    ori   $t1, $zero, 3              # filas por dibujar
fila:
    addu  $t2, $zero, $a3            # cian por defecto
    addiu $t3, $t1, -2
    beq   $t3, $zero, col_amar
    addiu $t3, $t1, -3
    beq   $t3, $zero, col_rojo
    j     col_ok
col_amar:
    addu  $t2, $zero, $a2
    j     col_ok
col_rojo:
    addu  $t2, $zero, $a0
col_ok:
    ori   $t4, $zero, 28
col:
    sw    $t2, 0($t0)
    addiu $t0, $t0, 4
    addiu $s6, $s6, 1
    addiu $t4, $t4, -1
    beq   $t4, $zero, col_fin
    j     col
col_fin:
    addiu $t0, $t0, 16               # 128 - 28*4: salta al inicio de la fila siguiente
    addiu $t1, $t1, -1
    beq   $t1, $zero, ladr_fin
    j     fila
ladr_fin:

    # ---- Pala (fila 30, 6 pixeles) ----
    addu  $t0, $s1, $s1
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    addiu $t0, $t0, 3840
    ori   $t1, $zero, 6
pala_ini:
    sw    $v1, 0($t0)
    addiu $t0, $t0, 4
    addiu $t1, $t1, -1
    beq   $t1, $zero, pala_ini_fin
    j     pala_ini
pala_ini_fin:

    # ---- Bola ----
    calc_addr($t0, $s2, $s3)
    sw    $a1, 0($t0)

# ======================= BUCLE PRINCIPAL =======================
bucle:
    ori   $t0, $zero, DELAY
retardo:
    addiu $t0, $t0, -1
    beq   $t0, $zero, retardo_fin
    j     retardo
retardo_fin:

    # ---- Teclado (MMIO): bit 0 de 0xFFFF0000 = tecla lista ----
    lw    $t0, 0($s0)
    ori   $t1, $zero, 1
    and   $t0, $t0, $t1
    beq   $t0, $zero, sin_tecla
    lw    $t0, 4($s0)                # tecla (0xFFFF0004)
    addiu $t1, $t0, -97              # 'a'
    beq   $t1, $zero, izq
    addiu $t1, $t0, -100             # 'd'
    beq   $t1, $zero, der
    addiu $t1, $t0, -113             # 'q'
    beq   $t1, $zero, fin_quit
    j     sin_tecla

izq:                                  # mover pala a la izquierda
    beq   $s1, $zero, sin_tecla
    addu  $t0, $s1, $s1
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    addiu $t0, $t0, 3840             # dir del pixel izquierdo de la pala
    sw    $v1, -4($t0)               # pinta x-1
    sw    $zero, 20($t0)             # borra x+5
    addiu $s1, $s1, -1
    j     sin_tecla

der:                                  # mover pala a la derecha
    ori   $t1, $zero, 26
    beq   $s1, $t1, sin_tecla
    addu  $t0, $s1, $s1
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    addiu $t0, $t0, 3840
    sw    $v1, 24($t0)               # pinta x+6
    sw    $zero, 0($t0)              # borra x
    addiu $s1, $s1, 1

sin_tecla:
    # ---- Borra la bola y calcula la posicion siguiente (nx=$t1, ny=$t2) ----
    calc_addr($t0, $s2, $s3)
    sw    $zero, 0($t0)
    addu  $t1, $s2, $s4
    addu  $t2, $s3, $s5

    # paredes laterales
    slt   $t3, $t1, $zero            # nx < 0 ?
    beq   $t3, $zero, nx_pos
    subu  $s4, $zero, $s4
    addu  $t1, $s2, $s4
    j     nx_ok
nx_pos:
    ori   $t4, $zero, 31
    slt   $t3, $t4, $t1              # 31 < nx ?
    beq   $t3, $zero, nx_ok
    subu  $s4, $zero, $s4
    addu  $t1, $s2, $s4
nx_ok:

    # techo
    slt   $t3, $t2, $zero            # ny < 0 ?
    beq   $t3, $zero, ny_ok
    subu  $s5, $zero, $s5
    addu  $t2, $s3, $s5
    addu  $t1, $zero, $s2            # rebota en vertical (x no cambia): varia la trayectoria
ny_ok:

    # fila de la pala (y = 30)
    addiu $t3, $t2, -30
    beq   $t3, $zero, fila_pala
    j     sin_pala
fila_pala:
    slt   $t3, $t1, $s1              # nx < px ?
    beq   $t3, $zero, pala_der
    j     pierde
pala_der:
    addiu $t4, $s1, 5
    slt   $t3, $t4, $t1              # px+5 < nx ?
    beq   $t3, $zero, rebote_pala
    j     pierde
rebote_pala:
    addiu $s5, $zero, -1             # sube
    addu  $t2, $s3, $s5
    addu  $t1, $zero, $s2            # sube en vertical: cambia la paridad de x+y (si no, la mitad de los
                                     # ladrillos serian inalcanzables con movimiento solo diagonal)
    subu  $t4, $s2, $s1              # zona de impacto 0..5 dentro de la pala
    ori   $t0, $zero, 3
    slt   $t3, $t4, $t0              # zona izquierda (0..2)?
    ori   $s4, $zero, 1              # derecha -> dx = +1
    beq   $t3, $zero, zona_ok
    addiu $s4, $zero, -1             # izquierda -> dx = -1
zona_ok:
sin_pala:

    # ladrillo en (nx, ny): cualquier pixel distinto de cero
    calc_addr($t0, $t1, $t2)
    lw    $t3, 0($t0)
    beq   $t3, $zero, sin_ladr
    sw    $zero, 0($t0)              # destruye el ladrillo
    addiu $s6, $s6, -1
    subu  $s5, $zero, $s5            # rebote vertical
    addu  $t1, $zero, $s2            # la bola se queda un ciclo donde estaba (casilla libre):
    addu  $t2, $zero, $s3            # asi nunca se dibuja sobre otro ladrillo
    beq   $s6, $zero, gana
sin_ladr:

    # confirma posicion y dibuja la bola
    addu  $s2, $zero, $t1
    addu  $s3, $zero, $t2
    calc_addr($t0, $s2, $s3)
    sw    $a1, 0($t0)
    j     bucle

# ---- La bola paso de largo: pierde una vida ----
pierde:
    addiu $s7, $s7, -1
    addu  $t0, $s7, $s7
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    sw    $zero, 3968($t0)           # apaga un indicador de vida
    beq   $s7, $zero, game_over
    ori   $s2, $zero, 16             # reinicia la bola
    ori   $s3, $zero, 20
    ori   $s4, $zero, 1
    addiu $s5, $zero, -1
    calc_addr($t0, $s2, $s3)
    sw    $a1, 0($t0)
    j     bucle

# ---- Final observable ----
gana:
    ori   $t0, $zero, 1
    j     guardar
game_over:
    ori   $t0, $zero, 0
    j     guardar
fin_quit:
    ori   $t0, $zero, 2
guardar:
    sw    $t0, 8200($gp)
    sw    $s6, 8192($gp)
    sw    $s7, 8196($gp)
fin:
    j     fin
