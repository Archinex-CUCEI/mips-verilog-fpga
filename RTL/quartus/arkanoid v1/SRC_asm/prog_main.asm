        addi $t0, $zero, 10      # t0 = 10
        addi $t1, $zero, 3       # t1 = 3
        add  $t2, $t0, $t1       # 13
        sub  $t3, $t0, $t1       # 7
        and  $t4, $t0, $t1       # 2
        or   $t5, $t0, $t1       # 11
        slt  $t6, $t1, $t0       # 1
        slt  $t7, $t0, $t1       # 0
        ori  $s0, $zero, 0xFFFF  # 0x0000FFFF (extension con ceros)
        addi $s1, $zero, -1      # 0xFFFFFFFF (extension con signo)
        sw   $t2, 0($zero)       # mem[0] = 13
        sw   $t3, 4($zero)       # mem[4] = 7
        lw   $s2, 0($zero)       # s2 = 13
        lw   $s3, 4($zero)       # s3 = 7
        beq  $s2, $t2, ok1       # se toma
        addi $s4, $zero, 99      # se salta
ok1:    bne  $s2, $s3, ok2       # se toma
        addi $s4, $zero, 98      # se salta
ok2:    beq  $s2, $s3, mal       # no se toma
        bne  $s2, $s2, mal       # no se toma
        addi $a0, $zero, 0
        addi $a1, $zero, 5
lp:     addi $a0, $a0, 1         # ciclo: cuenta hasta 5
        bne  $a0, $a1, lp
        addi $s5, $zero, 1       # marca de exito
        j    fin
        addi $s5, $zero, 77      # se salta
mal:    addi $s5, $zero, 66      # no debe ejecutarse
fin:    j    fin                 # punto final observable
