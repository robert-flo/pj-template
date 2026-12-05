#!/usr/bin/env python3
"""Expande los extras de proyecto.yml contra los archivos versionados.

Un extra es un archivo literal o un patrón glob (``*``, ``?``, ``[..]``) estilo
fnmatch: ``*`` también cruza ``/``, así que ``docs/*`` cubre todo docs/.
Imprime un archivo por línea, sin repetir, o sale con 1 explicando el problema.
"""
import fnmatch
import pathlib
import subprocess
import sys

import yaml

# Archivos que manda pj-template: el hijo no puede declararlos como propios.
RESERVADOS = {
    ".github/workflows/pj-template.yml",
    ".gitignore",
    "AGENTS.md",
    "Makefile",
    "README.md",
    "pj",
    "proyecto.yml",
}


def main():
    ruta = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "proyecto.yml")
    doc = yaml.safe_load(ruta.read_text()) or {}
    raw = doc.get("extras") or []
    tracked = subprocess.check_output(["git", "ls-files"], text=True).splitlines()

    vistos, salida = set(), []
    for pat in raw:
        if pat.startswith("/") or ".." in pathlib.PurePosixPath(pat).parts:
            sys.exit(f"extras: {pat!r} sale del repo")
        if pat in RESERVADOS:
            sys.exit(f"extras: {pat!r} es un archivo de pj-template")
        if any(c in pat for c in "*?["):
            match = sorted(f for f in tracked if fnmatch.fnmatchcase(f, pat))
            if not match:
                sys.exit(f"extras: {pat!r} no matchea ningún archivo versionado")
            malos = [f for f in match if f in RESERVADOS]
            if malos:
                sys.exit(f"extras: {pat!r} incluye un archivo de pj-template: {malos[0]}")
        else:
            if pat not in tracked:
                sys.exit(f"extras: {pat!r} no está versionado")
            match = [pat]
        for f in match:
            if f not in vistos:
                vistos.add(f)
                salida.append(f)
    print("\n".join(salida))


if __name__ == "__main__":
    main()
