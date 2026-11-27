addi $t0, $zero, 5
sw   $t0, 0x4008($zero)   # SW es solo lectura -> falla 4
addi $s5, $zero, 5
fin: j fin
