addi $t0, $zero, 0x0ABC
sw   $t0, 0x4004($zero)   # HEX
lw   $s0, 0x4004($zero)   # 0xABC
lw   $s1, 0x4008($zero)   # SW
lw   $s2, 0x400C($zero)   # KEY
lw   $s3, 0x4010($zero)   # CUADROS
addi $t1, $zero, 0x0F0F
sw   $t1, 0x1000($zero)   # primer pixel
sw   $t0, 0x1FFC($zero)   # ultimo pixel
lw   $s4, 0x1000($zero)
lw   $s5, 0x1FFC($zero)
addi $t2, $zero, -1
sw   $t2, 0x1004($zero)   # solo se guardan 12 bits
lw   $s6, 0x1004($zero)   # 0xFFF
sw   $t0, 0($zero)
lw   $s7, 0($zero)        # RAM despues de leer el framebuffer
fin: j fin
