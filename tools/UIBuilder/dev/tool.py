"""UI builder / test tool (needs the Luau CLI and, for `gen`, Rojo).

    python tool.py gen                      build Assets/UI/GameMenus.rbxmx
    python tool.py test scenarios/x.luau    run the game scripts against it in the mock
                                            (--studs: with tools/anime-theme.lua applied first;
                                            --phone: on an 844x390 screen)
    python tool.py check out/x.json         list small buttons, small text and overlaps
    python tool.py render out/x.json out/x.png [--blur] [--art map.json]

Environment:
    LUAU  path to the luau CLI     (default: luau on PATH)
    ROJO  path to rojo             (default: rojo on PATH)
"""
import json, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(HERE, "out")
LUAU = os.environ.get("LUAU") or shutil.which("luau") or "luau"
ROJO = os.environ.get("ROJO") or shutil.which("rojo") or "rojo"
GUI_JSON = os.path.join(OUT, "GameMenus.gui.json")
ASSET_DIR = os.path.join(REPO, "Assets", "UI")


def long_str(s):
    level = 0
    while ("]" + "=" * level + "]") in s:
        level += 1
    eq = "=" * level
    return "[" + eq + "[\n" + s + "]" + eq + "]"


def collect_sources():
    sources = {}
    for base in ("ReplicatedStorage", "ServerStorage", "ServerScriptService", "StarterPlayer/StarterPlayerScripts", "tools/UIBuilder"):
        for root, _, files in os.walk(os.path.join(REPO, base)):
            if "/dev" in root.replace(os.sep, "/"):
                continue
            for f in files:
                if f.endswith(".lua"):
                    full = os.path.join(root, f)
                    rel = os.path.relpath(full, REPO).replace(os.sep, "/")
                    sources[rel] = open(full, encoding="utf-8").read()
    sources["tools/anime-theme.lua"] = open(os.path.join(REPO, "tools", "anime-theme.lua"), encoding="utf-8").read()
    return sources


# ------------------------------------------------------------------ value conversion
def to_luau(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v)) if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    t = v[0]
    if t == "C3":
        return "Color3.new(%r,%r,%r)" % tuple(v[1:4])
    if t == "U2":
        return "UDim2.new(%r,%r,%r,%r)" % tuple(v[1:5])
    if t == "U":
        return "UDim.new(%r,%r)" % tuple(v[1:3])
    if t == "V2":
        return "Vector2.new(%r,%r)" % tuple(v[1:3])
    if t == "E":
        return "Enum.%s.%s" % (v[1], v[2])
    if t == "F":
        return "Font.new(%s, Enum.FontWeight.%s, Enum.FontStyle.%s)" % (json.dumps(v[1]), v[2], v[3])
    if t == "R":
        return "Rect.new(%r,%r,%r,%r)" % tuple(v[1:5])
    if t == "NS":
        return "NumberSequence.new({%s})" % ",".join(
            "NumberSequenceKeypoint.new(%r,%r)" % (k[0], k[1]) for k in v[1])
    if t == "CS":
        return "ColorSequence.new({%s})" % ",".join(
            "ColorSequenceKeypoint.new(%r,Color3.new(%r,%r,%r))" % (k[0], k[1], k[2], k[3]) for k in v[1])
    raise ValueError("unknown value " + repr(v))


WEIGHT_NAMES = {"Thin", "ExtraLight", "Light", "Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Heavy"}


def to_rojo(v):
    if isinstance(v, (bool, int, float, str)):
        return v
    t = v[0]
    if t == "C3":
        return {"Color3": [v[1], v[2], v[3]]}
    if t == "U2":
        return {"UDim2": [[v[1], v[2]], [v[3], v[4]]]}
    if t == "U":
        return {"UDim": [v[1], v[2]]}
    if t == "V2":
        return {"Vector2": [v[1], v[2]]}
    if t == "E":
        return {"Enum": v[2]} if False else v[2]
    if t == "F":
        return {"Font": {"family": v[1], "weight": v[2], "style": v[3]}}
    if t == "R":
        return {"Rect": [[v[1], v[2]], [v[3], v[4]]]}
    if t == "NS":
        return {"NumberSequence": {"keypoints": [{"time": k[0], "value": k[1], "envelope": 0} for k in v[1]]}}
    if t == "CS":
        return {"ColorSequence": {"keypoints": [{"time": k[0], "color": [k[1], k[2], k[3]]} for k in v[1]]}}
    raise ValueError("unknown value " + repr(v))


def attr_to_rojo(v):
    if isinstance(v, (bool, int, float, str)):
        return v
    return to_rojo(v)


def node_to_luau(n):
    props = n.get("p") or {}
    if isinstance(props, list):
        props = {}
    attrs = n.get("a") or {}
    if isinstance(attrs, list):
        attrs = {}
    parts = ["{c=%s,n=%s" % (json.dumps(n["c"]), json.dumps(n["n"], ensure_ascii=False))]
    if props:
        parts.append(",p={%s}" % ",".join("[%s]=%s" % (json.dumps(k), to_luau(v)) for k, v in sorted(props.items())))
    if attrs:
        parts.append(",a={%s}" % ",".join("[%s]=%s" % (json.dumps(k), to_luau(v)) for k, v in sorted(attrs.items())))
    kids = n.get("k") or []
    if kids:
        parts.append(",k={%s}" % ",".join(node_to_luau(k) for k in kids))
    parts.append("}")
    return "".join(parts)


def node_to_rojo(n, root=False):
    props = n.get("p") or {}
    if isinstance(props, list):
        props = {}
    out = {"className": n["c"]}
    if not root:
        out["name"] = n["n"]
    rp = {k: to_rojo(v) for k, v in sorted(props.items())}
    if rp:
        out["properties"] = rp
    attrs = n.get("a") or {}
    if isinstance(attrs, list):
        attrs = {}
    if attrs:
        out["attributes"] = {k: attr_to_rojo(v) for k, v in sorted(attrs.items())}
    kids = n.get("k") or []
    if kids:
        out["children"] = [node_to_rojo(k) for k in kids]
    return out


# ------------------------------------------------------------------ running luau
def run_bundle(scenario_src, extra_header="", name="gen"):
    sources = collect_sources()
    proj = json.load(open(os.path.join(REPO, "default.project.json")))
    remotes = [k for k in proj["tree"]["ReplicatedStorage"]["MenuRemotes"] if not k.startswith("$")]
    attrs = {
        "Coins": 48250, "Gems": 1340, "Tickets": 12, "UnitCount": 15, "UnitCapacity": 50,
        "UnitCapacityUpgrades": 0, "DataStatus": "saved", "DataUnitCount": 15,
        "DailyDay": 3, "DailyNextTime": 1760000000 + 3600 * 5,
    }
    parts = ["local MOCK = (function()\n" + open(os.path.join(HERE, "mock.luau")).read() + "\nend)()\n"]
    parts.append("local SOURCES = {\n")
    for k, v in sorted(sources.items()):
        parts.append("[" + json.dumps(k) + "] = " + long_str(v) + ",\n")
    parts.append("}\n")
    parts.append("local REMOTES = {" + ",".join(json.dumps(r) for r in remotes) + "}\n")
    parts.append("local PLAYER_ATTRS = {" + ",".join("[%s]=%s" % (json.dumps(k), json.dumps(v)) for k, v in attrs.items()) + "}\n")
    parts.append(open(os.path.join(HERE, "driver.luau")).read())
    parts.append("\n" + open(os.path.join(HERE, "server.luau")).read())
    parts.append("\n" + extra_header)
    parts.append("\n-- COMMON\n" + open(os.path.join(HERE, "common.luau")).read())
    parts.append("\n-- SCENARIO\n" + scenario_src)
    os.makedirs(OUT, exist_ok=True)
    bundle = os.path.join(OUT, "bundle_%s.luau" % name)  # one per test, so tests can run at the same time
    open(bundle, "w").write("".join(parts))
    p = subprocess.run([LUAU, bundle], capture_output=True, text=True, timeout=900)
    if p.returncode != 0 or p.stderr:
        print("LUAU EXIT", p.returncode)
        print(p.stderr[-6000:])
    return p.stdout


def report(text, show_prints=False):
    dumps = {}
    for m in re.finditer(r"@@DUMP (\S+)\n(.*?)\n@@END", text, re.S):
        dumps[m.group(1)] = m.group(2)
    rep = re.search(r"@@ERRORS\n(.*?)@@WARNINGS\n(.*?)@@PRINTS\n(.*?)@@REMOTES\n(.*?)@@END", text, re.S)
    ok = True
    if rep:
        errs, warns, prints, _ = rep.groups()
        print("==== ERRORS ====")
        print(errs.strip() or "(none)")
        print("==== WARNINGS ====")
        print(warns.strip() or "(none)")
        if show_prints:
            print("==== PRINTS ====")
            print(prints.strip())
        ok = not errs.strip() and not warns.strip()
    else:
        print(text[-4000:])
        ok = False
    return dumps, ok


GEN_SCENARIO = """
local SS = MOCK.getService("ServerStorage")
local Build = MOCK.require(SS.UIBuilder.Build)
local env = {
	parent = MOCK.playerGui,
	config = MODULE("MenuConfig"),
	summonConfig = MODULE("SummonConfig"),
	passiveConfig = MODULE("PassiveConfig"),
}
local ok, err = pcall(function()
	local screen = Build.build(env)
	DUMP_GUI("GameMenus", screen)
end)
if not ok then table.insert(MOCK.errors, "build: " .. tostring(err)) end
REPORT()
"""


def cmd_gen():
    text = run_bundle(GEN_SCENARIO)
    dumps, ok = report(text)
    if "GameMenus" not in dumps:
        print("no GUI produced")
        sys.exit(1)
    tree = json.loads(dumps["GameMenus"])
    os.makedirs(OUT, exist_ok=True)
    json.dump(tree, open(GUI_JSON, "w"))
    # Rojo model -> rbxmx (Rojo checks every class / property / value)
    model = node_to_rojo(tree, root=True)
    work = os.path.join(OUT, "rojo")
    os.makedirs(work, exist_ok=True)
    json.dump(model, open(os.path.join(work, "GameMenus.model.json"), "w"), indent=1)
    json.dump({"name": "GameMenus", "tree": {"$path": "GameMenus.model.json"}},
              open(os.path.join(work, "default.project.json"), "w"))
    os.makedirs(ASSET_DIR, exist_ok=True)
    target = os.path.join(ASSET_DIR, "GameMenus.rbxmx")
    p = subprocess.run([ROJO, "build", os.path.join(work, "default.project.json"), "-o", target],
                       capture_output=True, text=True)
    print(p.stdout.strip())
    if p.returncode != 0:
        print(p.stderr[-4000:])
        sys.exit(1)
    count = sum(1 for _ in re.finditer(r"<Item class=", open(target).read()))
    print("wrote", os.path.relpath(target, REPO), "(%d instances)" % count)
    if not ok:
        sys.exit(1)


def cmd_test(scenario, show_prints=False, theme=False, phone=False):
    if not os.path.exists(GUI_JSON):
        cmd_gen()
    tree = json.load(open(GUI_JSON))
    header = ("local Enum, Color3, UDim2, UDim, Vector2, Font, Rect = T.Enum, T.Color3, T.UDim2, T.UDim, T.Vector2, T.Font, T.Rect\n"
              "local NumberSequence, NumberSequenceKeypoint = T.NumberSequence, T.NumberSequenceKeypoint\n"
              "local ColorSequence, ColorSequenceKeypoint = T.ColorSequence, T.ColorSequenceKeypoint\n")
    if phone:
        header += "MOCK.setScreen(844, 390)\n"
    header += "GUI_TREE = " + node_to_luau(tree) + "\n"
    header += ("local _sg = MOCK.getService('StarterGui')\n"
               "STARTER_GUI = LOAD_GUI(GUI_TREE, _sg)\n"
               + ("THEME()\n" if theme else "") +
               "local _clone = _sg.GameMenus:Clone()\n"
               "_clone.Parent = MOCK.playerGui\n")
    text = run_bundle(open(scenario).read(), header, os.path.splitext(os.path.basename(scenario))[0] + ("_phone" if phone else ""))
    dumps, ok = report(text, show_prints)
    for k, v in dumps.items():
        k += ("_studs" if theme else "") + ("_phone" if phone else "")
        open(os.path.join(OUT, k + ".json"), "w").write(v)
        print("dump", k)
    return ok


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a or a[0] == "gen":
        cmd_gen()
    elif a[0] == "test":
        ok = cmd_test(a[1], "--prints" in a, "--studs" in a, "--phone" in a)
        sys.exit(0 if ok else 1)
    elif a[0] == "check":
        import render
        sys.exit(1 if render.check(a[1]) else 0)
    elif a[0] == "render":
        sys.argv = [sys.argv[0]] + a[1:]
        sys.path.insert(0, HERE)
        import render
        if "--art" in a:
            render.load_art_ids(a[a.index("--art") + 1])
        render.render(a[1], a[2], scene="--noscene" not in a, blur="--blur" in a)
