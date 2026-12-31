"""Run the offline behavior tests for ProfessionSkillUpChance.

Requires `lupa` (pip install lupa). The addon's Lua files are executed in a
mocked WoW environment (see harness.lua); no game client is needed.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ADDON = HERE.parent

import lupa  # noqa: E402

L = lupa.LuaRuntime(unpack_returned_tuples=True)
g = L.globals()
g["SRC_LOCALES"] = (ADDON / "Locales.lua").read_text(encoding="utf-8")
g["SRC_BREAKPOINTS"] = (ADDON / "Breakpoints.lua").read_text(encoding="utf-8")
g["SRC_CORE"] = (ADDON / "Core.lua").read_text(encoding="utf-8")
harness = (HERE / "harness.lua").read_text(encoding="utf-8")
try:
    L.execute(harness)
except lupa.LuaError as e:
    print("FAILED:", e)
    sys.exit(1)
