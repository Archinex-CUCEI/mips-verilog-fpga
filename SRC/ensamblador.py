#!/usr/bin/env python3
"""
Ensamblador del MIPS del proyecto (12 instrucciones).

Uso:
    python ensamblador.py programa.asm -o programa.hex -l programa.lst

Instrucciones:
    add sub and or slt            tipo R   (rd, rs, rt)
    addi ori                      tipo I   (rt, rs, inmediato)
    lw sw                         tipo I   (rt, desplazamiento(rs))
    beq bne                       tipo I   (rs, rt, etiqueta)
    j                             tipo J   (etiqueta)
Seudoinstrucciones (una sola instruccion real cada una):
    nop                -> add $zero, $zero, $zero
    move rd, rs        -> add rd, rs, $zero
    li rt, valor       -> addi rt, $zero, valor   (o ori si valor es 32768..65535)
Directivas:
    .equ NOMBRE, valor     constante con nombre (tambien .eqv NOMBRE valor, como MARS)
    .text, .globl          se ignoran (compatibilidad con MARS)
Sinonimos de MARS: addu = add, subu = sub, addiu = addi (misma codificacion).
    .word valor            palabra de 32 bits literal
Registros: $0..$31 o alias ($zero, $at, $v0-$v1, $a0-$a3, $t0-$t9, $s0-$s7,
           $k0-$k1, $gp, $sp, $fp, $ra), con o sin "$".
Comentarios: desde "#" o "//" hasta el final de la linea.
Numeros: decimal, 0x hexadecimal, 0b binario, con signo "-" opcional.

Salida: imagen de memoria con UN BYTE por linea (2 digitos hexadecimales,
big-endian), lista para $readmemh; y un listado con direccion, palabra y fuente.
"""
import argparse
import re
import sys

ALIAS = {'zero': 0, 'at': 1, 'v0': 2, 'v1': 3, 'a0': 4, 'a1': 5, 'a2': 6, 'a3': 7,
         'k0': 26, 'k1': 27, 'gp': 28, 'sp': 29, 'fp': 30, 'ra': 31}
for _i in range(8):
    ALIAS['t%d' % _i] = 8 + _i
    ALIAS['s%d' % _i] = 16 + _i
ALIAS['t8'] = 24
ALIAS['t9'] = 25

FUNCT = {'add': 0x21, 'sub': 0x23, 'and': 0x24, 'or': 0x25, 'slt': 0x2A}
OPCODE = {'addi': 0x09, 'ori': 0x0D, 'lw': 0x23, 'sw': 0x2B,
          'beq': 0x04, 'bne': 0x05, 'j': 0x02}
SEUDO = {'nop', 'move', 'li'}
# Nombres de MARS con la misma codificacion que las del proyecto (sin trampa: addu = add, etc.)
SINONIMOS = {'addu': 'add', 'subu': 'sub', 'addiu': 'addi', '.eqv': '.equ'}
IGNORAR = {'.text', '.globl', '.global'}
NOMBRE_VALIDO = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*$')


class ErrorEnsamblador(Exception):
    pass


def quitar_comentario(linea):
    for marca in ('#', '//'):
        i = linea.find(marca)
        if i >= 0:
            linea = linea[:i]
    return linea.strip()


def separar_operandos(texto):
    """Separa por comas sin romper los parentesis de desplazamiento(base)."""
    if not texto.strip():
        return []
    partes, nivel, actual = [], 0, ''
    for c in texto:
        if c == '(':
            nivel += 1
        elif c == ')':
            nivel -= 1
        if c == ',' and nivel == 0:
            partes.append(actual.strip())
            actual = ''
        else:
            actual += c
    partes.append(actual.strip())
    return partes


def numero(texto):
    t = texto.strip()
    neg = t.startswith('-')
    if neg:
        t = t[1:].strip()
    if re.fullmatch(r'0[xX][0-9a-fA-F]+', t):
        v = int(t, 16)
    elif re.fullmatch(r'0[bB][01]+', t):
        v = int(t, 2)
    elif re.fullmatch(r'[0-9]+', t):
        v = int(t, 10)
    else:
        raise ValueError
    return -v if neg else v


def ensamblar(texto, nombre='programa.asm', mem_bytes=4096):
    """Devuelve (palabras, listado, errores). errores = [(linea, mensaje, fuente)]."""
    errores = []
    simbolos = {}          # etiquetas y .equ
    etiquetas = {}
    instrucciones = []     # (direccion, num_linea, fuente, mnemonico, operandos)
    lineas = texto.splitlines()

    def err(n, msg):
        errores.append((n, msg, lineas[n - 1].strip()))

    # ---------------- Pasada 1: etiquetas, constantes y direcciones ----------------
    direccion = 0
    for n, cruda in enumerate(lineas, 1):
        linea = quitar_comentario(cruda)
        if not linea:
            continue
        while True:
            m = re.match(r'^([^\s:]+)\s*:\s*(.*)$', linea)
            if not m:
                break
            etq, linea = m.group(1), m.group(2)
            if not NOMBRE_VALIDO.match(etq):
                err(n, "nombre de etiqueta invalido: '%s'" % etq)
            elif etq in simbolos:
                err(n, "etiqueta o constante repetida: '%s'" % etq)
            else:
                simbolos[etq] = direccion
                etiquetas[etq] = direccion
        if not linea:
            continue
        partes = linea.split(None, 1)
        mnem = partes[0].lower()
        ops = separar_operandos(partes[1]) if len(partes) > 1 else []
        if mnem in IGNORAR:
            continue
        if mnem == '.eqv' and len(ops) == 1 and len(ops[0].split()) == 2:
            ops = ops[0].split()          # .eqv NOMBRE valor  (sin coma, como en MARS)
        mnem = SINONIMOS.get(mnem, mnem)
        if mnem == '.equ':
            if len(ops) != 2:
                err(n, ".equ necesita NOMBRE, valor")
                continue
            nom = ops[0]
            if not NOMBRE_VALIDO.match(nom):
                err(n, "nombre de constante invalido: '%s'" % nom)
                continue
            if nom in simbolos:
                err(n, "etiqueta o constante repetida: '%s'" % nom)
                continue
            try:
                simbolos[nom] = numero(ops[1]) if not NOMBRE_VALIDO.match(ops[1]) else simbolos[ops[1]]
            except (ValueError, KeyError):
                err(n, "valor invalido para .equ: '%s'" % ops[1])
            continue
        if mnem == '.word' or mnem in FUNCT or mnem in OPCODE or mnem in SEUDO:
            instrucciones.append((direccion, n, linea, mnem, ops))
            direccion += 4
        else:
            err(n, "instruccion desconocida: '%s'" % partes[0])

    if direccion > mem_bytes:
        errores.append((0, "el programa mide %d bytes y la memoria de instrucciones tiene %d"
                        % (direccion, mem_bytes), ''))

    # ---------------- Pasada 2: codificacion ----------------
    def registro(tok, n):
        t = tok.strip()
        if t.startswith('$'):
            t = t[1:]
        if re.fullmatch(r'[0-9]+', t):
            v = int(t)
            if 0 <= v <= 31:
                return v
        elif t.lower() in ALIAS:
            return ALIAS[t.lower()]
        raise ErrorEnsamblador("registro invalido: '%s'" % tok)

    def valor(tok, n):
        t = tok.strip()
        try:
            return numero(t)
        except ValueError:
            pass
        if t in simbolos:
            return simbolos[t]
        if t.startswith('-') and t[1:] in simbolos:
            return -simbolos[t[1:]]
        raise ErrorEnsamblador("valor o simbolo no definido: '%s'" % tok)

    def entero(tok, n, minimo, maximo, que):
        v = valor(tok, n)
        if not (minimo <= v <= maximo):
            raise ErrorEnsamblador("%s fuera de rango (%d): permitido %d a %d" % (que, v, minimo, maximo))
        return v

    def exigir(ops, cuantos, mnem, forma):
        if len(ops) != cuantos:
            raise ErrorEnsamblador("'%s' espera %d operandos (%s), recibio %d"
                                   % (mnem, cuantos, forma, len(ops)))

    palabras, listado = [], []
    for direccion, n, fuente, mnem, ops in instrucciones:
        try:
            if mnem == '.word':
                exigir(ops, 1, mnem, 'valor')
                w = entero(ops[0], n, -2**31, 2**32 - 1, 'valor') & 0xFFFFFFFF
            elif mnem in FUNCT:
                exigir(ops, 3, mnem, 'rd, rs, rt')
                rd, rs, rt = (registro(o, n) for o in ops)
                w = (rs << 21) | (rt << 16) | (rd << 11) | FUNCT[mnem]
            elif mnem == 'nop':
                exigir(ops, 0, mnem, '')
                w = FUNCT['add']
            elif mnem == 'move':
                exigir(ops, 2, mnem, 'rd, rs')
                rd, rs = registro(ops[0], n), registro(ops[1], n)
                w = (rs << 21) | (rd << 11) | FUNCT['add']
            elif mnem == 'li':
                exigir(ops, 2, mnem, 'rt, valor')
                rt = registro(ops[0], n)
                v = entero(ops[1], n, -32768, 65535, 'valor de li (sin lui, maximo 16 bits)')
                if v < 0x8000 and v >= -32768:
                    w = (OPCODE['addi'] << 26) | (rt << 16) | (v & 0xFFFF)
                else:
                    w = (OPCODE['ori'] << 26) | (rt << 16) | (v & 0xFFFF)
            elif mnem in ('addi', 'ori'):
                exigir(ops, 3, mnem, 'rt, rs, inmediato')
                rt, rs = registro(ops[0], n), registro(ops[1], n)
                if mnem == 'addi':
                    v = entero(ops[2], n, -32768, 32767, 'inmediato de addi')
                else:
                    v = entero(ops[2], n, 0, 65535, 'inmediato de ori')
                w = (OPCODE[mnem] << 26) | (rs << 21) | (rt << 16) | (v & 0xFFFF)
            elif mnem in ('lw', 'sw'):
                exigir(ops, 2, mnem, 'rt, desplazamiento(rs)')
                rt = registro(ops[0], n)
                m = re.fullmatch(r'(.*)\(\s*([^)]+)\s*\)', ops[1])
                if not m:
                    raise ErrorEnsamblador("direccion invalida '%s': use desplazamiento($registro)" % ops[1])
                desp = m.group(1).strip() or '0'
                rs = registro(m.group(2), n)
                v = entero(desp, n, -32768, 32767, 'desplazamiento')
                w = (OPCODE[mnem] << 26) | (rs << 21) | (rt << 16) | (v & 0xFFFF)
            elif mnem in ('beq', 'bne'):
                exigir(ops, 3, mnem, 'rs, rt, etiqueta')
                rs, rt = registro(ops[0], n), registro(ops[1], n)
                if ops[2] not in etiquetas:
                    raise ErrorEnsamblador("etiqueta no definida: '%s'" % ops[2])
                off = (etiquetas[ops[2]] - (direccion + 4)) // 4
                if not (-32768 <= off <= 32767):
                    raise ErrorEnsamblador("salto fuera de alcance (%d instrucciones)" % off)
                w = (OPCODE[mnem] << 26) | (rs << 21) | (rt << 16) | (off & 0xFFFF)
            elif mnem == 'j':
                exigir(ops, 1, mnem, 'etiqueta')
                if ops[0] not in etiquetas:
                    raise ErrorEnsamblador("etiqueta no definida: '%s'" % ops[0])
                destino = etiquetas[ops[0]]
                if destino >= mem_bytes:
                    raise ErrorEnsamblador("la etiqueta '%s' (0x%X) cae fuera de la memoria de instrucciones"
                                           % (ops[0], destino))
                w = (OPCODE['j'] << 26) | ((destino >> 2) & 0x3FFFFFF)
            else:
                raise ErrorEnsamblador("instruccion no soportada: '%s'" % mnem)
        except ErrorEnsamblador as e:
            err(n, str(e))
            continue
        palabras.append((direccion, w))
        listado.append("%04X  %08X  %4d  %s" % (direccion, w, n, fuente))

    return palabras, listado, simbolos, etiquetas, errores


def imagen_hex(palabras):
    """Un byte por linea, big-endian (mem[dir] es el byte mas significativo)."""
    lineas = []
    for _, w in sorted(palabras):
        for sh in (24, 16, 8, 0):
            lineas.append('%02X' % ((w >> sh) & 0xFF))
    return '\n'.join(lineas) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description='Ensamblador del MIPS del proyecto')
    ap.add_argument('fuente')
    ap.add_argument('-o', '--salida', help='imagen de memoria (un byte por linea)')
    ap.add_argument('-l', '--listado', help='listado con direccion, palabra y fuente')
    ap.add_argument('--mem-bytes', type=int, default=4096, help='tamano de la memoria de instrucciones')
    a = ap.parse_args(argv)

    try:
        texto = open(a.fuente, encoding='utf-8').read()
    except OSError as e:
        print('no se pudo abrir %s: %s' % (a.fuente, e), file=sys.stderr)
        return 2

    palabras, listado, simbolos, etiquetas, errores = ensamblar(texto, a.fuente, a.mem_bytes)

    if errores:
        for n, msg, fuente in sorted(errores, key=lambda e: e[0]):
            ubic = '%s:%d' % (a.fuente, n) if n else a.fuente
            print('%s: error: %s' % (ubic, msg), file=sys.stderr)
            if fuente:
                print('    > %s' % fuente, file=sys.stderr)
        print('%d error(es); no se genero la imagen.' % len(errores), file=sys.stderr)
        return 1

    if a.salida:
        with open(a.salida, 'w') as f:
            f.write(imagen_hex(palabras))
    if a.listado:
        with open(a.listado, 'w', encoding='utf-8') as f:
            f.write('Dir   Palabra   Linea  Fuente\n')
            f.write('\n'.join(listado) + '\n\nEtiquetas:\n')
            for e, d in sorted(etiquetas.items(), key=lambda x: x[1]):
                f.write('  %-20s 0x%04X\n' % (e, d))
            constantes = {k: v for k, v in simbolos.items() if k not in etiquetas}
            if constantes:
                f.write('\nConstantes (.equ):\n')
                for k, v in sorted(constantes.items()):
                    f.write('  %-20s %d (0x%X)\n' % (k, v, v & 0xFFFFFFFF))
    print('OK: %d instrucciones, %d bytes.' % (len(palabras), 4 * len(palabras)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
