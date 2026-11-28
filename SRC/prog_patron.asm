# Prueba de VGA: pinta las 1024 celdas del framebuffer con color = indice * 4
# (degradado de colores). No usa el juego: sirve para separar "VGA funciona"
# de "el juego funciona".
        addi $t0, $zero, 0          # indice de celda
        addi $t1, $zero, 0x1000     # direccion de la celda
        addi $t2, $zero, 0x2000     # fin del framebuffer
lazo:   add  $t3, $t0, $t0          # indice * 2
        add  $t3, $t3, $t3          # indice * 4  -> 0xRGB
        sw   $t3, 0($t1)
        addi $t0, $t0, 1
        addi $t1, $t1, 4
        beq  $t1, $t2, listo
        j    lazo
listo:  addi $t4, $zero, 0x0ACE
        sw   $t4, 0x4004($zero)     # HEX = 0ACE (SW[4]=1 para verlo)
fin:    j    fin
