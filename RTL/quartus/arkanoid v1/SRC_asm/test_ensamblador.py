"""Pruebas del ensamblador. Ejecutar:  python -m unittest test_ensamblador -v"""
import os
import subprocess
import sys
import tempfile
import unittest

import ensamblador as E


def pal(src, mem=4096):
    p, _, _, _, errs = E.ensamblar(src, 't.asm', mem)
    return [w for _, w in p], errs


class Codificacion(unittest.TestCase):
    def test_tipo_r(self):
        w, e = pal("add $t2,$t0,$t1\nsub $t3,$t0,$t1\nand $t4,$t0,$t1\nor $t5,$t0,$t1\nslt $t6,$t1,$t0")
        self.assertEqual(e, [])
        self.assertEqual(w, [0x01095021, 0x01095823, 0x01096024, 0x01096825, 0x0128702A])

    def test_tipo_i(self):
        w, e = pal("addi $t0,$zero,10\nori $s0,$zero,0xFFFF\naddi $s1,$zero,-1\nlw $s2,4($t0)\nsw $t2,-4($sp)")
        self.assertEqual(e, [])
        self.assertEqual(w, [0x2408000A, 0x3410FFFF, 0x2411FFFF, 0x8D120004, 0xAFAAFFFC])

    def test_alias_y_numeros_son_equivalentes(self):
        a, _ = pal("add $t2, $t0, $t1")
        b, _ = pal("add $10, $8, $9")
        c, _ = pal("add t2, t0, t1")
        self.assertEqual(a, b)
        self.assertEqual(a, c)

    def test_etiquetas_adelante_y_atras(self):
        src = "inicio: beq $t0,$t1,fin\n addi $t0,$t0,1\n j inicio\nfin: j fin"
        w, e = pal(src)
        self.assertEqual(e, [])
        self.assertEqual(w[0], 0x11090002)          # beq: salta 2 instrucciones adelante
        self.assertEqual(w[2], 0x08000000)          # j inicio (direccion 0)
        self.assertEqual(w[3], 0x08000003)          # j fin (direccion 0xC = indice 3)

    def test_salto_hacia_atras(self):
        w, e = pal("lp: addi $a0,$a0,1\n bne $a0,$a1,lp")
        self.assertEqual(e, [])
        self.assertEqual(w[1] & 0xFFFF, 0xFFFE)     # -2

    def test_equ_y_seudoinstrucciones(self):
        w, e = pal(".equ SW, 0x4008\nlw $t0, SW($zero)\nnop\nmove $t1, $t0\nli $t2, 5\nli $t3, 0xFFFF\nli $t4, -1")
        self.assertEqual(e, [])
        self.assertEqual(w[0], 0x8C084008)
        self.assertEqual(w[1], 0x00000021)
        self.assertEqual(w[2], 0x01004821)          # add $t1, $t0, $zero
        self.assertEqual(w[3], 0x240A0005)
        self.assertEqual(w[4], 0x340BFFFF)           # ori (no cabe en addi con signo)
        self.assertEqual(w[5], 0x240CFFFF)

    def test_comentarios_y_lineas_vacias(self):
        w, e = pal("# titulo\n\n addi $t0,$zero,1  // uno\n   # otro\n")
        self.assertEqual(e, [])
        self.assertEqual(w, [0x24080001])

    def test_word(self):
        w, e = pal(".word 0xFC000000\n.word -1")
        self.assertEqual(e, [])
        self.assertEqual(w, [0xFC000000, 0xFFFFFFFF])

    def test_imagen_un_byte_por_linea_big_endian(self):
        p, _, _, _, _ = E.ensamblar("addi $t0,$zero,10", 't.asm')
        self.assertEqual(E.imagen_hex(p), "24\n08\n00\n0A\n")


class Diagnosticos(unittest.TestCase):
    def errores(self, src, mem=4096):
        return pal(src, mem)[1]

    def test_varios_errores_con_numero_de_linea(self):
        src = "addi $t0,$zero,10\nfoo $t0\naddi $t1,$zero,99999\nadd $t0,$t1\nj nada\n"
        e = self.errores(src)
        self.assertEqual([x[0] for x in sorted(e)], [2, 3, 4, 5])

    def test_mensajes(self):
        casos = {
            "foo $t0": "desconocida",
            "addi $t0,$zero,40000": "fuera de rango",
            "addi $t0,$zero,-40000": "fuera de rango",
            "ori $t0,$zero,-1": "fuera de rango",
            "li $t0, 70000": "fuera de rango",
            "lw $t0, 40000($zero)": "fuera de rango",
            "lw $t0, 4": "desplazamiento($registro)",
            "add $t0,$t1": "espera 3 operandos",
            "add $t0,$t1,$t99": "registro invalido",
            "add $t0,$t1,$q1": "registro invalido",
            "beq $t0,$t1,nada": "no definida",
            "j nada": "no definida",
            "addi $t0,$zero,SIN_DEFINIR": "no definido",
            "a: nop\na: nop": "repetida",
            "1abc: nop": "invalido",
        }
        for src, trozo in casos.items():
            e = self.errores(src)
            self.assertTrue(e, "debia fallar: %r" % src)
            self.assertIn(trozo, e[0][1], "%r -> %r" % (src, e[0][1]))

    def test_programa_mas_grande_que_la_memoria(self):
        e = self.errores("nop\nnop\nnop", mem=8)
        self.assertTrue(any('memoria de instrucciones' in m for _, m, _ in e))

    def test_j_fuera_de_la_memoria(self):
        e = self.errores("j fin\nnop\nnop\nfin: nop", mem=8)
        self.assertTrue(any('fuera de la memoria' in m for _, m, _ in e))

    def test_ori_acepta_extremos(self):
        _, e = pal("ori $t0,$zero,0\nori $t0,$zero,65535\naddi $t0,$zero,32767\naddi $t0,$zero,-32768")
        self.assertEqual(e, [])


class LineaDeComandos(unittest.TestCase):
    def correr(self, src):
        d = tempfile.mkdtemp()
        asm, hx, lst = (os.path.join(d, n) for n in ('p.asm', 'p.hex', 'p.lst'))
        with open(asm, 'w') as f:
            f.write(src)
        r = subprocess.run([sys.executable, 'ensamblador.py', asm, '-o', hx, '-l', lst],
                           capture_output=True, text=True)
        return r, hx, lst

    def test_exito_genera_imagen_y_listado(self):
        r, hx, lst = self.correr("inicio: addi $t0,$zero,1\n j inicio\n")
        self.assertEqual(r.returncode, 0)
        with open(hx) as f:
            self.assertEqual(f.read().split(), ['24', '08', '00', '01', '08', '00', '00', '00'])
        with open(lst) as f:
            self.assertIn('inicio', f.read())

    def test_error_no_genera_imagen_y_devuelve_1(self):
        r, hx, lst = self.correr("addi $t0,$zero,1\nfoo\n")
        self.assertEqual(r.returncode, 1)
        self.assertFalse(os.path.exists(hx))
        self.assertIn(':2: error:', r.stderr)


if __name__ == '__main__':
    unittest.main()


# ---- compatibilidad con los nombres de MARS ----
class TestMars(unittest.TestCase):
    def test_sinonimos_misma_codificacion(self):
        a = pal("addu $t0, $t1, $t2\nsubu $t0, $t1, $t2\naddiu $t0, $t1, -4\n")
        b = pal("add $t0, $t1, $t2\nsub $t0, $t1, $t2\naddi $t0, $t1, -4\n")
        self.assertEqual(a, b)

    def test_eqv_text_globl(self):
        a = pal(".eqv DELAY 6000\n.text\n.globl main\nmain: ori $t0, $zero, DELAY\n")
        b = pal("ori $t0, $zero, 6000\n")
        self.assertEqual(a, b)
