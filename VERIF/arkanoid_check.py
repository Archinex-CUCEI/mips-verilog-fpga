#!/usr/bin/env python3
"""Verifica SRC/arkanoid_mars.asm sin MARS: mini-ensamblador/simulador de la ISA minima.
   - Rechaza cualquier mnemonico fuera del conjunto.
   - Simula display (0x10008000) y teclado MMIO (0xFFFF0000) con un 'bot' o sin teclas.
   Uso: python3 VERIF/arkanoid_check.py [bot|idle]
"""
import re, sys, random
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
ALLOWED = {"addu","subu","and","or","slt","addiu","ori","lw","sw","beq","j"}
REGS = {"zero":0,"v1":3,"a0":4,"a1":5,"a2":6,"a3":7,"t0":8,"t1":9,"t2":10,"t3":11,"t4":12,"t5":13,
        "t6":14,"t7":15,"s0":16,"s1":17,"s2":18,"s3":19,"s4":20,"s5":21,"s6":22,"s7":23,"t8":24,"t9":25,"gp":28}
def reg(x): return REGS[x.strip().lstrip("$")]
def s32(v): v&=0xFFFFFFFF; return v-(1<<32) if v>>31 else v

src = open("SRC/arkanoid_mars.asm").read().split("\n")
eqv, macros, lines, i = {}, {}, [], 0
while i < len(src):                              # .eqv y .macro
    l = src[i].split("#")[0].strip(); i += 1
    if l.startswith(".eqv"):
        _, k, v = l.split(); eqv[k] = v
    elif l.startswith(".macro"):
        m = re.match(r"\.macro (\w+)\((.*)\)", l); body=[]
        while not src[i].strip().startswith(".end_macro"):
            body.append(src[i].split("#")[0].strip()); i += 1
        i += 1; macros[m.group(1)] = ([p.strip() for p in m.group(2).split(",")], [b for b in body if b])
    elif l and not l.startswith("."): lines.append(l)
prog, labels = [], {}
def emit(l):
    for k, v in eqv.items(): l = re.sub(r"\b%s\b" % k, v, l)
    m = re.match(r"(\w+)\((.*)\)$", l)
    if m and m.group(1) in macros:
        ps, body = macros[m.group(1)]; args = [a.strip() for a in m.group(2).split(",")]
        for b in body:
            for p, a in zip(ps, args): b = b.replace(p, a)
            emit(b)
        return
    while re.match(r"^\w+:", l):
        lab, l = l.split(":", 1); labels[lab] = len(prog); l = l.strip()
    if not l: return
    op, _, rest = l.partition(" ")
    assert op in ALLOWED, "Instruccion fuera del conjunto: " + l
    prog.append((op, [a.strip() for a in rest.split(",")]))
for l in lines: emit(l)
print("Instrucciones:", len(prog), "=", 4*len(prog), "bytes")

mode = sys.argv[1] if len(sys.argv) > 1 else "bot"
R = [0]*32; R[28] = 0x10008000
mem = {}; pend = [0]; calls = [0]; zone = [2]
def load(a):
    if a == 0xFFFF0000:
        if mode != "bot": return 0
        calls[0] += 1; px = R[17]
        bx, by, dx, dy = R[18], R[19], s32(R[20]), s32(R[21])
        if by <= 6: zone[0] = random.randrange(6)          # elige donde golpear la pala
        x, y, d, e = bx, by, dx, dy                         # prediccion identica a la logica del .asm (sin ladrillos)
        for _ in range(300):
            nx, ny = x + d, y + e
            if nx < 0 or nx > 31: d = -d; nx = x + d
            if ny < 0: e = -e; ny = y + e; nx = x
            if e > 0 and ny == 30: x = nx; break
            x, y = nx, ny
        tx = max(0, min(26, x - zone[0]))
        pend[0] = 97 if px > tx else 100 if px < tx else 0
        return 1 if pend[0] else 0
    if a == 0xFFFF0004: return pend[0]
    return mem.get(a, 0)
pc = labels["main"] if "main" in labels else 0; steps = 0
while steps < 30_000_000:
    op, a = prog[pc]; pc += 1; steps += 1
    if op in ("addu","subu","and","or","slt"):
        d, s, t = reg(a[0]), reg(a[1]), reg(a[2]); x, y = R[s], R[t]
        r = {"addu":x+y,"subu":x-y,"and":x&y,"or":x|y,"slt":int(s32(x)<s32(y))}[op]
        if d: R[d] = r & 0xFFFFFFFF
    elif op in ("addiu","ori"):
        d, s, v = reg(a[0]), reg(a[1]), int(a[2], 0)
        if d: R[d] = ((R[s] + v) if op=="addiu" else (R[s] | (v & 0xFFFF))) & 0xFFFFFFFF
    elif op in ("lw","sw"):
        m = re.match(r"(-?\w+)\((\$\w+)\)", a[1]); addr = (R[reg(m.group(2))] + int(m.group(1), 0)) & 0xFFFFFFFF
        assert addr % 4 == 0, "acceso desalineado"
        if op == "lw":
            if reg(a[0]): R[reg(a[0])] = load(addr)
        else: mem[addr] = R[reg(a[0])]
    elif op == "beq":
        if R[reg(a[0])] == R[reg(a[1])]: pc = labels[a[2]]
    elif op == "j":
        if labels[a[0]] == pc - 1: break          # autosalto = punto final
        pc = labels[a[0]]
print("Pasos:", steps, "(NO TERMINA)" if steps >= 30_000_000 else "")
res = lambda o: mem.get(0x10008000 + o, 0)
print("ladrillos restantes =", res(8192), "| vidas =", res(8196), "| resultado =", res(8200), "(1 gana, 0 pierde, 2 salir)")
print("ladrillos en pantalla =", sum(1 for y in range(2,5) for x in range(32) if mem.get(0x10008000 + 128*y + 4*x, 0)))
for y in range(32):
    print("".join(("#" if mem.get(0x10008000 + 128*y + 4*x, 0) else ".") for x in range(32)))
