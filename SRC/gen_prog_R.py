#!/usr/bin/env python3
"""Regenera SRC/prog_R.hex (un byte por linea, big-endian) y SRC/prog_R.lst
   a partir del programa de prueba tipo R. Ejecutar desde la raiz del repo:
       python3 SRC/gen_prog_R.py
"""
def R(rs, rt, rd, funct): return (rs << 21) | (rt << 16) | (rd << 11) | funct
t0,t1,t2,t3,t4,t5,t6,t7,s0,s1 = 8,9,10,11,12,13,14,15,16,17
prog = [
    (R(t0,t1,t2,0x21), "add $t2,$t0,$t1"), (R(t0,t1,t3,0x23), "sub $t3,$t0,$t1"),
    (R(t0,t1,t4,0x24), "and $t4,$t0,$t1"), (R(t0,t1,t5,0x25), "or  $t5,$t0,$t1"),
    (R(t1,t0,t6,0x2A), "slt $t6,$t1,$t0"), (R(t0,t1,t7,0x2A), "slt $t7,$t0,$t1"),
    (R(t0,t1,0,0x21),  "add $zero,$t0,$t1"), (R(t1,t0,s0,0x23), "sub $s0,$t1,$t0"),
    (R(s0,t1,s1,0x2A), "slt $s1,$s0,$t1"),
]
with open("SRC/prog_R.hex", "w") as f:
    for w, _ in prog:
        for sh in (24, 16, 8, 0): f.write("%02X\n" % ((w >> sh) & 0xFF))
with open("SRC/prog_R.lst", "w") as f:
    f.write("addr      word        instruccion\n")
    for i, (w, n) in enumerate(prog): f.write("%08X  %08X    %s\n" % (4*i, w, n))
