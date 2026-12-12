#!/usr/bin/env python3
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.
"""Extrae del registro HCI de Android el tráfico con el MagCooler 6Pro (BR62).

Uso:
  python3 -I tools/parse_btsnoop.py <btsnoop_hci.log | bugreport.zip> [--hb] [--csv salida.csv]

Muestra una línea por trama: hora local, dirección (→ app→cooler, ← cooler→app),
bytes en hex y una decodificación con lo que sabemos del protocolo (PROTOCOL.md).
Por defecto oculta el heartbeat (0x05); --hb lo muestra.
"""
import csv
import datetime as dt
import os
import subprocess
import sys
import tempfile
import zipfile

CMDS = {
    0x01: "firmware", 0x02: "modelo", 0x05: "heartbeat", 0x06: "set escritorio",
    0x07: "get escritorio", 0x08: "set apagado", 0x09: "get apagado",
    0x10: "set modo luz", 0x11: "get modo luz", 0x12: "set params luz",
    0x13: "evento modo luz", 0x14: "get params luz", 0x30: "TEC", 0x31: "get TEC",
    0x40: "set modo trabajo", 0x41: "get modo trabajo", 0x42: "set protección",
    0x43: "get protección", 0x44: "set umbral", 0x45: "get umbral",
}
WORK = {0: "OC", 1: "Smart", 2: "Silencioso", 3: "Personalizado"}
LIGHT = {0: "Estándar", 1: "Temperatura", 2: "PixelCanvas", 3: "Apagado"}


def s8(v):
    return v - 256 if v >= 128 else v


def decode(b, outgoing):
    if len(b) < 4 or b[0] != 0xA5:
        return "(no es trama A5)"
    cmd = b[2]
    name = CMDS.get(cmd, f"cmd 0x{cmd:02X}?")
    p = b[3:-1]
    ok = (sum(b[:-1]) & 0xFF) == b[-1]
    extra = ""
    if cmd == 0x05 and not outgoing and len(p) >= 6:
        extra = (f"frío={s8(p[0])}°C caliente={s8(p[1])}°C rpm={p[2] | p[3] << 8} "
                 f"potencia={p[4]} voltaje={p[5]} resto={p[6:].hex(' ')}")
    elif cmd in (0x40, 0x41) and len(p) >= 2:
        extra = f"modo={WORK.get(p[0], p[0])} nivel={p[1]}"
    elif cmd in (0x10, 0x11, 0x13) and p:
        extra = f"luz={LIGHT.get(p[0], p[0])}"
    elif cmd in (0x12, 0x14) and len(p) >= 6:
        if p[0] == 0:
            n = p[5]
            cols = [p[6 + i * 3:9 + i * 3].hex() for i in range((len(p) - 6) // 3)]
            extra = (f"ESTÁNDAR efecto={p[1]} vel={p[2] | p[3] << 8}ms brillo={p[4]} "
                     f"byte8={n} colores={cols}")
        elif p[0] == 1:
            cols = [p[5 + i * 3:8 + i * 3].hex() for i in range((len(p) - 5) // 3)]
            extra = (f"TEMPERATURA nTemps={p[1]} baja={s8(p[2])} alta={s8(p[3])} "
                     f"nCol={p[4]} colores={cols}")
    elif cmd in (0x44, 0x45) and p:
        extra = f"umbral={s8(p[0])}°C"
    elif cmd in (0x06, 0x07, 0x42, 0x43) and p:
        extra = f"valor={p[0]}"
    elif cmd in (0x08, 0x09) and p:
        extra = f"valor={p[0] | (p[1] << 8) if len(p) > 1 else p[0]}"
    return f"{name:18} {extra}{'' if ok else '  [checksum!]'}"


def find_log(path, tmp):
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            names = [n for n in z.namelist() if "btsnoop_hci.log" in n and not n.endswith("/")]
            if not names:
                sys.exit("El bugreport no contiene btsnoop_hci.log (¿está activado el registro HCI?)")
            names.sort(key=lambda n: z.getinfo(n).file_size, reverse=True)
            out = os.path.join(tmp, "btsnoop_hci.log")
            with open(out, "wb") as f:
                f.write(z.read(names[0]))
            return out
    return path


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    show_hb = "--hb" in args
    csv_out = args[args.index("--csv") + 1] if "--csv" in args else None
    src = args[0]
    with tempfile.TemporaryDirectory() as tmp:
        log = find_log(src, tmp)
        fields = ["frame.time_epoch", "btatt.opcode", "btatt.handle", "btatt.value"]
        cmd = ["tshark", "-r", log, "-Y", "btatt.opcode == 0x12 || btatt.opcode == 0x52 || btatt.opcode == 0x1b", "-T", "fields",
               "-E", "separator=|"] + sum((["-e", f] for f in fields), [])
        res = subprocess.run(cmd, capture_output=True, text=True)
        if res.returncode != 0:
            sys.exit(res.stderr)

    rows = []
    for line in res.stdout.splitlines():
        t, op, handle, value = (line.split("|") + ["", "", "", ""])[:4]
        if not value:
            continue
        b = bytes.fromhex(value.replace(":", ""))
        if not b or b[0] != 0xA5:
            continue
        outgoing = op.strip().lower() in ("0x12", "0x52")
        if not show_hb and len(b) > 2 and b[2] == 0x05:
            continue
        ts = dt.datetime.fromtimestamp(float(t)).strftime("%H:%M:%S.%f")[:-3]
        rows.append((ts, "→" if outgoing else "←", handle, b.hex(" ").upper(), decode(b, outgoing)))

    for r in rows:
        print(f"{r[0]}  {r[1]}  {r[3]:<60} {r[4]}")
    if csv_out:
        with open(csv_out, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["hora", "dir", "handle", "hex", "decodificado"])
            w.writerows(rows)
    print(f"\n{len(rows)} tramas", file=sys.stderr)


if __name__ == "__main__":
    main()
