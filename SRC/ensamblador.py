#!/usr/bin/env python3
"""Ensamblador MIPS (conjunto minimo de 12 instrucciones + bne) para el proyecto."""

import argparse
import re
import sys
from pathlib import Path

R_FUNCT = {
    "add": 0x21,
    "addu": 0x21,
    "sub": 0x23,
    "subu": 0x23,
    "and": 0x24,
    "or": 0x25,
    "slt": 0x2A,
}

I_OP = {
    "addi": 0x09,
    "addiu": 0x09,
    "ori": 0x0D,
    "lw": 0x23,
    "sw": 0x2B,
    "beq": 0x04,
    "bne": 0x05,
}

J_OP = 0x02

REG_ALIASES = {
    "zero": 0, "at": 1,
    "v0": 2, "v1": 3,
    "a0": 4, "a1": 5, "a2": 6, "a3": 7,
    "t0": 8, "t1": 9, "t2": 10, "t3": 11, "t4": 12, "t5": 13, "t6": 14, "t7": 15,
    "s0": 16, "s1": 17, "s2": 18, "s3": 19, "s4": 20, "s5": 21, "s6": 22, "s7": 23,
    "t8": 24, "t9": 25,
    "k0": 26, "k1": 27,
    "gp": 28, "sp": 29, "fp": 30, "s8": 30, "ra": 31,
}


class EnsambleError(Exception):
    def __init__(self, linea: int, texto: str, mensaje: str):
        super().__init__(f"Línea {linea}: {mensaje} -> '{texto}'")
        self.linea = linea
        self.texto = texto
        self.mensaje = mensaje


def parse_reg(tok: str, line_no: int, raw: str) -> int:
    s = tok.strip()
    if not s.startswith("$"):
        raise EnsambleError(line_no, raw, f"Registro inválido '{tok}' (falta '$')")
    name = s[1:]
    if name in REG_ALIASES:
        return REG_ALIASES[name]
    if re.fullmatch(r"\d+", name):
        val = int(name, 10)
        if 0 <= val <= 31:
            return val
    raise EnsambleError(line_no, raw, f"Registro desconocido o fuera de rango: '{tok}'")


def parse_imm(tok: str, line_no: int, raw: str) -> int:
    s = tok.strip()
    try:
        return int(s, 0)
    except ValueError as exc:
        raise EnsambleError(line_no, raw, f"Inmediato inválido: '{tok}'") from exc


def check_signed_16(val: int, line_no: int, raw: str, ctx: str = "inmediato") -> int:
    if not (-32768 <= val <= 32767):
        raise EnsambleError(line_no, raw, f"{ctx} fuera de rango con signo (-32768..32767): {val}")
    return val & 0xFFFF


def check_unsigned_16(val: int, line_no: int, raw: str, ctx: str = "inmediato") -> int:
    if not (0 <= val <= 65535):
        raise EnsambleError(line_no, raw, f"{ctx} fuera de rango sin signo (0..65535): {val}")
    return val & 0xFFFF


def expand_macros_and_eqv(lines: list[str]) -> list[tuple[int, str]]:
    eqv: dict[str, str] = {}
    macros: dict[str, tuple[list[str], list[str]]] = {}
    out: list[tuple[int, str]] = []

    i = 0
    while i < len(lines):
        line_no = i + 1
        raw = lines[i].rstrip("\r\n")
        code = raw.split("#", 1)[0].strip()
        i += 1

        if not code:
            continue
        if code.startswith(".eqv"):
            parts = code.split(None, 2)
            if len(parts) < 3:
                raise EnsambleError(line_no, raw, "Sintaxis inválida en .eqv")
            eqv[parts[1]] = parts[2].strip()
            continue
        if code.startswith(".macro"):
            m = re.match(r"^\.macro\s+(\w+)\(([^)]*)\)$", code)
            if not m:
                raise EnsambleError(line_no, raw, "Sintaxis inválida en .macro")
            mname = m.group(1)
            params = [p.strip() for p in m.group(2).split(",") if p.strip()]
            body: list[str] = []
            while i < len(lines):
                bline_no = i + 1
                braw = lines[i].rstrip("\r\n")
                bcode = braw.split("#", 1)[0].strip()
                i += 1
                if bcode.startswith(".end_macro"):
                    break
                if bcode:
                    body.append(bcode)
            else:
                raise EnsambleError(line_no, raw, f".macro '{mname}' sin .end_macro")
            macros[mname] = (params, body)
            continue
        if code.startswith("."):
            continue

        out.append((line_no, code))

    expanded: list[tuple[int, str]] = []

    def emit(line_no: int, stmt: str) -> None:
        s = stmt.strip()
        for k, v in eqv.items():
            s = re.sub(rf"\b{re.escape(k)}\b", v, s)
        m = re.match(r"^(\w+)\(([^)]*)\)$", s)
        if m and m.group(1) in macros:
            params, body = macros[m.group(1)]
            args = [a.strip() for a in m.group(2).split(",")] if m.group(2).strip() else []
            if len(args) != len(params):
                raise EnsambleError(
                    line_no, s, f"Macro '{m.group(1)}' espera {len(params)} args y recibió {len(args)}"
                )
            for b in body:
                b_sub = b
                for p, a in zip(params, args):
                    b_sub = re.sub(rf"{re.escape(p)}\b", a, b_sub)
                emit(line_no, b_sub)
            return
        expanded.append((line_no, s))

    for ln, st in out:
        emit(ln, st)
    return expanded


def encode_instruction(line_no: int, raw: str, pc: int, labels: dict[str, int]) -> int:
    parts = raw.strip().split(None, 1)
    mnem = parts[0]
    rest = parts[1].strip() if len(parts) > 1 else ""
    ops = [o.strip() for o in rest.split(",")] if rest else []

    if mnem in R_FUNCT:
        if len(ops) != 3:
            raise EnsambleError(line_no, raw, f"'{mnem}' requiere 3 operandos (rd, rs, rt)")
        rd = parse_reg(ops[0], line_no, raw)
        rs = parse_reg(ops[1], line_no, raw)
        rt = parse_reg(ops[2], line_no, raw)
        funct = R_FUNCT[mnem]
        return (0x00 << 26) | (rs << 21) | (rt << 16) | (rd << 11) | (0 << 6) | funct

    if mnem in ("addi", "addiu", "ori"):
        if len(ops) != 3:
            raise EnsambleError(line_no, raw, f"'{mnem}' requiere 3 operandos (rt, rs, imm)")
        rt = parse_reg(ops[0], line_no, raw)
        rs = parse_reg(ops[1], line_no, raw)
        imm_val = parse_imm(ops[2], line_no, raw)
        imm16 = (
            check_unsigned_16(imm_val, line_no, raw, "Inmediato ori")
            if mnem == "ori"
            else check_signed_16(imm_val, line_no, raw, "Inmediato addi/addiu")
        )
        return (I_OP[mnem] << 26) | (rs << 21) | (rt << 16) | imm16

    if mnem in ("lw", "sw"):
        if len(ops) != 2:
            raise EnsambleError(line_no, raw, f"'{mnem}' requiere 2 operandos (rt, disp($rs))")
        rt = parse_reg(ops[0], line_no, raw)
        m = re.match(r"^([+-]?(?:0x[0-9a-fA-F]+|\d+))\(\s*(\$[^)]+)\s*\)$", ops[1])
        if not m:
            raise EnsambleError(line_no, raw, f"Formato de memoria inválido en '{ops[1]}'")
        disp = parse_imm(m.group(1), line_no, raw)
        rs = parse_reg(m.group(2), line_no, raw)
        disp16 = check_signed_16(disp, line_no, raw, "Desplazamiento")
        return (I_OP[mnem] << 26) | (rs << 21) | (rt << 16) | disp16

    if mnem in ("beq", "bne"):
        if len(ops) != 3:
            raise EnsambleError(line_no, raw, f"'{mnem}' requiere 3 operandos (rs, rt, etiqueta)")
        rs = parse_reg(ops[0], line_no, raw)
        rt = parse_reg(ops[1], line_no, raw)
        target_tok = ops[2]
        if target_tok in labels:
            target_pc = labels[target_tok]
        else:
            target_pc = parse_imm(target_tok, line_no, raw)
        if target_pc % 4 != 0:
            raise EnsambleError(line_no, raw, f"Destino de salto no alineado a 4 bytes: 0x{target_pc:08X}")
        offset_words = (target_pc - (pc + 4)) // 4
        off16 = check_signed_16(offset_words, line_no, raw, "Desplazamiento de rama (en palabras)")
        return (I_OP[mnem] << 26) | (rs << 21) | (rt << 16) | off16

    if mnem == "j":
        if len(ops) != 1:
            raise EnsambleError(line_no, raw, "'j' requiere 1 operando (etiqueta o dirección)")
        target_tok = ops[0]
        if target_tok in labels:
            target_pc = labels[target_tok]
        else:
            target_pc = parse_imm(target_tok, line_no, raw)
        if target_pc % 4 != 0:
            raise EnsambleError(line_no, raw, f"Destino de 'j' no alineado a 4 bytes: 0x{target_pc:08X}")
        pc_plus_4 = pc + 4
        if (target_pc & 0xF0000000) != (pc_plus_4 & 0xF0000000):
            raise EnsambleError(
                line_no,
                raw,
                f"Destino 0x{target_pc:08X} fuera de la región de 256 MiB de PC+4 (0x{pc_plus_4:08X})",
            )
        idx26 = (target_pc >> 2) & 0x03FFFFFF
        return (J_OP << 26) | idx26

    raise EnsambleError(line_no, raw, f"Mnemónico inválido o no soportado: '{mnem}'")


def assemble_lines(raw_lines: list[str]) -> tuple[list[tuple[int, int, str, int]], bytearray]:
    statements = expand_macros_and_eqv(raw_lines)
    labels: dict[str, int] = {}
    insts: list[tuple[int, int, str]] = []

    pc = 0
    for line_no, stmt in statements:
        cur = stmt
        while True:
            m = re.match(r"^([A-Za-z_]\w*):(.*)$", cur)
            if not m:
                break
            label_name = m.group(1)
            if label_name in labels:
                raise EnsambleError(line_no, stmt, f"Etiqueta duplicada: '{label_name}'")
            labels[label_name] = pc
            cur = m.group(2).strip()
            if not cur:
                break
        if cur:
            insts.append((line_no, pc, cur))
            pc += 4

    listing: list[tuple[int, int, str, int]] = []
    mem_bytes = bytearray()

    for line_no, inst_pc, cur in insts:
        word = encode_instruction(line_no, cur, inst_pc, labels) & 0xFFFFFFFF
        listing.append((line_no, inst_pc, cur, word))
        # Big-endian: byte 0 es bits [31:24], byte 3 es bits [7:0]
        mem_bytes.extend(word.to_bytes(4, byteorder="big", signed=False))

    return listing, mem_bytes


def main() -> int:
    parser = argparse.ArgumentParser(description="Ensamblador MIPS del proyecto")
    parser.add_argument("input_asm", nargs="?", default="SRC/arkanoid_fpga.asm", help="Archivo .asm")
    parser.add_argument("-o", "--hex-out", default="SRC/hex/programa.hex", help="Salida .hex (1 byte/línea)")
    parser.add_argument("-l", "--lst-out", default="SRC/hex/programa.lst", help="Salida de listado")
    parser.add_argument("--demo-error", action="store_true", help="Ejecuta un ejemplo de error de línea")
    args = parser.parse_args()

    if args.demo_error:
        sample_bad = [
            "ori $t0, $zero, 5",
            "addi $t1, $t0, 40000",   # fuera de rango (-32768..32767)
            "j etiqueta_inexistente",
        ]
        try:
            assemble_lines(sample_bad)
        except EnsambleError as err:
            print(f"ERROR DETECTADO -> {err}")
            return 1

    asm_path = Path(args.input_asm)
    if not asm_path.exists():
        print(f"ERROR: No se encontró el archivo {asm_path}", file=sys.stderr)
        return 2

    try:
        raw_lines = asm_path.read_text(encoding="utf-8").splitlines()
        listing, mem_bytes = assemble_lines(raw_lines)
    except EnsambleError as err:
        print(f"ERROR DE ENSAMBLAJE -> {err}", file=sys.stderr)
        return 1

    lst_lines = ["ADDR       WORD_HEX  WORD_BIN                          LINE  INSTRUCTION"]
    for line_no, inst_pc, cur, word in listing:
        lst_lines.append(f"0x{inst_pc:08X}  {word:08X}  {word:032b}  {line_no:4d}  {cur}")
    lst_text = "\n".join(lst_lines) + "\n"

    hex_text = "\n".join(f"{b:02X}" for b in mem_bytes) + ("\n" if mem_bytes else "")

    if args.lst_out:
        lst_p = Path(args.lst_out)
        lst_p.parent.mkdir(parents=True, exist_ok=True)
        lst_p.write_text(lst_text, encoding="utf-8")

    if args.hex_out:
        hex_p = Path(args.hex_out)
        hex_p.parent.mkdir(parents=True, exist_ok=True)
        hex_p.write_text(hex_text, encoding="utf-8")

    print(f"Ensamblado OK: {len(listing)} instrucciones ({len(mem_bytes)} bytes).")
    print(f"Listado -> {args.lst_out} | Imagen -> {args.hex_out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())