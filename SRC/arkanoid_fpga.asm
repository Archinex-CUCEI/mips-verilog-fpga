# =====================================================================
#  ARKANOID FPGA - Framebuffer 32x32 en 0x1000..0x1FFF (RGB 12 bits)
#  Direccion de celda (x, y) = $gp + 128*y + 4*x, con $gp = 0x1000
#
#  MAPA EN PANTALLA (32 x 32 celdas -> 640 x 480 px en monitor VGA):
#   Filas 2..4, cols 2..29 : 84 ladrillos (rojo, amarillo, cian)
#   Fila 30, ancho 6       : Pala verde
#   Fila 31, cols 0..2     : Vidas (3 celdas rojas)
#   Fila 31, cols 4..31    : Barra de puntos (1 celda azul por cada 3 ladrillos rotos)
#
#  RESULTADO OBSERVABLE EN RAM (0x0000..0x0008):
#   0($zero) = ladrillos restantes
#   4($zero) = vidas restantes
#   8($zero) = resultado (1 gana | 0 pierde)
# =====================================================================

.eqv FRAMES_POR_PASO 3   # 60 cuadros VGA/s / 3 = 20 pasos de bola por segundo
.eqv CUADROS 0x4010      # registro de E/S: +1 por cuadro VGA (16 bits)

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
    # ---- Base del framebuffer y paleta RGB 4-4-4 (12 bits) ----
    ori   $gp, $zero, 0x1000         # base framebuffer 0x1000..0x1FFF
    ori   $a0, $zero, 0x0F00         # rojo     (ladrillos fila 2 y vidas)
    ori   $a1, $zero, 0x0FFF         # blanco   (bola)
    ori   $a2, $zero, 0x0FF0         # amarillo (ladrillos fila 3)
    ori   $a3, $zero, 0x00FF         # cian     (ladrillos fila 4)
    ori   $v1, $zero, 0x00F0         # verde    (pala)
    ori   $t8, $zero, 0x000F         # azul     (barra de puntos)
    ori   $k0, $zero, CUADROS        # direccion del contador de cuadros
    ori   $k1, $zero, 0xFFFF         # mascara de 16 bits (el contador da la vuelta)
    lw    $s0, 0($k0)                # ultimo cuadro en que se movio la bola

    # ---- Estado inicial ----
    ori   $s1, $zero, 13             # x pala (0..26)
    ori   $s2, $zero, 16             # x bola
    ori   $s3, $zero, 20             # y bola
    ori   $s4, $zero, 1              # dx
    addiu $s5, $zero, -1             # dy
    ori   $s6, $zero, 0              # ladrillos restantes (se cuentan al dibujar)
    ori   $s7, $zero, 3              # vidas
    ori   $t6, $zero, 0              # ladrillos destruidos (para barra de puntos)
    ori   $t7, $zero, 4              # columna actual de barra de puntos (4..31)
    ori   $t5, $zero, 0              # semilla del generador pseudoaleatorio (zona de golpe en la pala)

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
    # Ritmo del juego: espera FRAMES_POR_PASO cuadros VGA (el MIPS corre a 50 MHz)
espera:
    lw    $t0, 0($k0)
    subu  $t1, $t0, $s0
    and   $t1, $t1, $k1              # diferencia modulo 65536
    ori   $t2, $zero, FRAMES_POR_PASO
    slt   $t3, $t1, $t2
    bne   $t3, $zero, espera
    addu  $s0, $zero, $t0

    # ---- Seguimiento automatico suave de la pala (demo autonoma en FPGA) ----
    # Mueve la pala hacia la bola desplazada 1 o 4 celdas ($s2 - off). $t5 es un
    # generador pseudoaleatorio (se actualiza en cada golpe a la pala): su bit 8 elige
    # golpear con el borde izquierdo o derecho de la pala. Sin esto la bola cae siempre
    # en la misma zona y se queda en un ciclo sin romper todos los ladrillos.
    ori   $t2, $zero, 0x100
    and   $t2, $t5, $t2
    ori   $t3, $zero, 1
    beq   $t2, $zero, off_ok
    ori   $t3, $zero, 4
off_ok:
    subu  $t1, $s2, $t3
    slt   $t3, $t1, $s1              # objetivo < x_pala ?
    beq   $t3, $zero, chk_der
    beq   $s1, $zero, sin_mov
    addu  $t0, $s1, $s1
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    addiu $t0, $t0, 3840
    sw    $v1, -4($t0)
    sw    $zero, 20($t0)
    addiu $s1, $s1, -1
    j     sin_mov
chk_der:
    slt   $t3, $s1, $t1              # x_pala < objetivo ?
    beq   $t3, $zero, sin_mov
    ori   $t4, $zero, 26
    beq   $s1, $t4, sin_mov
    addu  $t0, $s1, $s1
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    addiu $t0, $t0, 3840
    sw    $v1, 24($t0)
    sw    $zero, 0($t0)
    addiu $s1, $s1, 1
sin_mov:

    # ---- Borra la bola y calcula la posicion siguiente (nx=$t1, ny=$t2) ----
    calc_addr($t0, $s2, $s3)
    sw    $zero, 0($t0)
    addu  $t1, $s2, $s4
    addu  $t2, $s3, $s5

    # paredes laterales
    slt   $t3, $t1, $zero
    beq   $t3, $zero, nx_pos
    subu  $s4, $zero, $s4
    addu  $t1, $s2, $s4
    j     nx_ok
nx_pos:
    ori   $t4, $zero, 31
    slt   $t3, $t4, $t1
    beq   $t3, $zero, nx_ok
    subu  $s4, $zero, $s4
    addu  $t1, $s2, $s4
nx_ok:

    # techo
    slt   $t3, $t2, $zero
    beq   $t3, $zero, ny_ok
    subu  $s5, $zero, $s5
    addu  $t2, $s3, $s5
    addu  $t1, $zero, $s2
ny_ok:

    # fila de la pala (y = 30)
    addiu $t3, $t2, -30
    beq   $t3, $zero, fila_pala
    j     sin_pala
fila_pala:
    slt   $t3, $t1, $s1
    beq   $t3, $zero, pala_der
    j     pierde
pala_der:
    addiu $t4, $s1, 5
    slt   $t3, $t4, $t1
    beq   $t3, $zero, rebote_pala
    j     pierde
rebote_pala:
    addu  $t2, $t5, $t5              # $t5 = 5*$t5 + 1  (congruencial lineal)
    addu  $t2, $t2, $t2
    addu  $t5, $t5, $t2
    addiu $t5, $t5, 1
    addiu $s5, $zero, -1
    addu  $t2, $s3, $s5
    addu  $t1, $zero, $s2
    subu  $t4, $s2, $s1
    ori   $t0, $zero, 3
    slt   $t3, $t4, $t0
    ori   $s4, $zero, 1
    beq   $t3, $zero, zona_ok
    addiu $s4, $zero, -1
zona_ok:
sin_pala:

    # ladrillo en (nx, ny): en lugar de lw al framebuffer, revisa filas 2..4 y cols 2..29
    # (o mantiene tabla en RAM 0x0100 + 128*y + 4*x para poder leer con lw)
    addiu $t0, $gp, -3840            # 0x1000 - 0x0F00 = 0x0100 (espejo en RAM)
    addu  $t3, $t2, $t2
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3              # y*128
    addu  $t4, $t1, $t1
    addu  $t4, $t4, $t4              # x*4
    addu  $t3, $t3, $t4
    addu  $t0, $t0, $t3
    # Solo revisa colision con ladrillos si ny esta entre 2 y 4
    ori   $t4, $zero, 2
    slt   $t3, $t2, $t4
    beq   $t3, $zero, chk_y4
    j     sin_ladr
chk_y4:
    ori   $t4, $zero, 4
    slt   $t3, $t4, $t2
    beq   $t3, $zero, chk_x2
    j     sin_ladr
chk_x2:
    ori   $t4, $zero, 2
    slt   $t3, $t1, $t4
    beq   $t3, $zero, chk_x29
    j     sin_ladr
chk_x29:
    ori   $t4, $zero, 29
    slt   $t3, $t4, $t1
    beq   $t3, $zero, hay_celda_ladr
    j     sin_ladr
hay_celda_ladr:
    # Usa 0x0400 + 4*(y*32 + x) en RAM para saber si el ladrillo sigue vivo (0=vivo, 1=roto)
    addu  $t3, $t2, $t2
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3
    addu  $t3, $t3, $t3              # y*128
    addu  $t4, $t1, $t1
    addu  $t4, $t4, $t4              # x*4
    addu  $t0, $t3, $t4
    addiu $t0, $t0, 0x0400           # mapa de ladrillos en RAM (0x0400..0x06FF)
    lw    $t3, 0($t0)
    beq   $t3, $zero, rompe_ladr
    j     sin_ladr
rompe_ladr:
    ori   $t3, $zero, 1
    sw    $t3, 0($t0)                # marca ladrillo como destruido en RAM
    calc_addr($t0, $t1, $t2)
    sw    $zero, 0($t0)              # borra ladrillo en el framebuffer VGA
    addiu $s6, $s6, -1
    addiu $t6, $t6, 1                # +1 ladrillo roto (puntos)

    # Cada 3 ladrillos rotos enciende 1 celda azul en fila 31 (cols 4..31)
    addiu $t3, $t6, -3
    beq   $t3, $zero, suma_barra_pts
    j     rebote_ladr
suma_barra_pts:
    ori   $t6, $zero, 0
    ori   $t3, $zero, 31
    slt   $t4, $t3, $t7
    beq   $t4, $zero, pinta_pto
    j     rebote_ladr
pinta_pto:
    addu  $t0, $t7, $t7
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    sw    $t8, 3968($t0)             # fila 31, columna $t7
    addiu $t7, $t7, 1

rebote_ladr:
    subu  $s5, $zero, $s5
    addu  $t1, $zero, $s2
    addu  $t2, $zero, $s3
    beq   $s6, $zero, gana
sin_ladr:

    # confirma posicion y dibuja la bola
    addu  $s2, $zero, $t1
    addu  $s3, $zero, $t2
    calc_addr($t0, $s2, $s3)
    sw    $a1, 0($t0)
    j     bucle

# ---- Pierde una vida ----
pierde:
    addiu $s7, $s7, -1
    addu  $t0, $s7, $s7
    addu  $t0, $t0, $t0
    addu  $t0, $t0, $gp
    sw    $zero, 3968($t0)
    beq   $s7, $zero, game_over
    ori   $s2, $zero, 16
    ori   $s3, $zero, 20
    ori   $s4, $zero, 1
    addiu $s5, $zero, -1
    calc_addr($t0, $s2, $s3)
    sw    $a1, 0($t0)
    j     bucle

# ---- Final observable en RAM (0x0000..0x0008) ----
gana:
    ori   $t0, $zero, 1
    j     guardar
game_over:
    ori   $t0, $zero, 0
guardar:
    sw    $s6, 0($zero)
    sw    $s7, 4($zero)
    sw    $t0, 8($zero)
fin:
    j     fin
