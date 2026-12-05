#!/usr/bin/env bash
# Decomplexus (GEBAN-ERP) - ERP em AdvPL/X-Polio
# Copyright (C) 2026 Peder Munksgaard
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

# Gera geban-periferico.exe (agente PDV Windows) com PyInstaller.
# DEVE rodar no Windows (PyInstaller não cross-compila).
#
#   ./build-pdv-agent.sh
#
# Pré-requisitos: Python 3.10+ e pip.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd ../../.. && pwd)

python -m venv .venv-build
# shellcheck disable=SC1091
. .venv-build/Scripts/activate   # Windows
pip install --upgrade pip
pip install -r "$ROOT/periferico/requirements.txt" pyinstaller

pyinstaller --noconfirm --clean \
    --name geban-periferico \
    --add-data "$ROOT/periferico:periferico" \
    --hidden-import serial --hidden-import serial.tools.list_ports \
    --hidden-import usb.core --hidden-import usb.util \
    --hidden-import websockets \
    --exclude-module tkinter --exclude-module pytest \
    "$ROOT/periferico/periferico_service.py"

echo "PRONTO: dist/geban-periferico.exe"
ls -lh dist/geban-periferico.exe
