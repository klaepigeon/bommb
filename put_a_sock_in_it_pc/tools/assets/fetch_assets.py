#!/usr/bin/env python3
"""Fetch the PC build's CC0 assets (docs/ASSETS.md): PBR materials from ambientCG and Poly Haven,
furniture and props from Poly Haven, as listed in tools/assets/manifest.json.

  python3 tools/assets/fetch_assets.py [--res 2k] [names...]

Materials land in assets/materials/<name>/ as albedo.jpg normal.jpg rough.jpg ao.jpg (and
metal.jpg, height.jpg when there are any); models in assets/models/<id>/<id>.gltf with their
textures. assets/CREDITS.md lists everything. Already-fetched things are skipped."""
import io, json, os, sys, urllib.request, zipfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MAN = json.load(open(os.path.join(ROOT, "tools/assets/manifest.json")))
UA = {"User-Agent": "asset-fetch/1.0"}

def get(url, tries=4):
    for i in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r:
                return r.read()
        except Exception as e:
            if i == tries - 1: raise
            time.sleep(2 * (i + 1))

def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(data)

# what each source calls its maps -> our names
ACG = {"Color": "albedo", "NormalGL": "normal", "Roughness": "rough", "AmbientOcclusion": "ao", "Metalness": "metal", "Displacement": "height"}
PH = {"Diffuse": "albedo", "nor_gl": "normal", "Rough": "rough", "AO": "ao", "Metal": "metal", "Displacement": "height"}

def fetch_material(name, spec, res):
    out = os.path.join(ROOT, "assets/materials", name)
    if os.path.exists(os.path.join(out, "albedo.jpg")): return "have"
    if spec["src"] == "acg":
        z = zipfile.ZipFile(io.BytesIO(get("https://ambientcg.com/get?file=%s_%s-JPG.zip" % (spec["id"], res.upper()))))
        for n in z.namelist():
            for k, v in ACG.items():
                if n.endswith("_%s.jpg" % k): save(os.path.join(out, v + ".jpg"), z.read(n))
        return "https://ambientcg.com/view?id=" + spec["id"]
    files = json.loads(get("https://api.polyhaven.com/files/" + spec["id"]))
    for k, v in PH.items():
        if k in files and res in files[k] and "jpg" in files[k][res]:
            save(os.path.join(out, v + ".jpg"), get(files[k][res]["jpg"]["url"]))
    return "https://polyhaven.com/a/" + spec["id"]

def fetch_model(mid, res):
    out = os.path.join(ROOT, "assets/models", mid)
    if os.path.exists(os.path.join(out, mid + ".gltf")): return "have"
    files = json.loads(get("https://api.polyhaven.com/files/" + mid))
    g = files["gltf"].get(res) or files["gltf"]["1k"]
    gl = g["gltf"]
    save(os.path.join(out, mid + ".gltf"), get(gl["url"]))
    for rel, f in gl.get("include", {}).items():
        save(os.path.join(out, rel), get(f["url"]))
    return "https://polyhaven.com/a/" + mid

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    res = "2k"
    if "--res" in sys.argv: res = sys.argv[sys.argv.index("--res") + 1]; args = [a for a in args if a != res]
    credits = []
    for name, spec in MAN["materials"].items():
        if args and name not in args: continue
        try: r = fetch_material(name, spec, res); print("material", name, r); credits.append((name, spec["id"], spec["src"]))
        except Exception as e: print("FAILED material", name, e)
    for mid in MAN["models"]:
        if args and mid not in args: continue
        try: r = fetch_model(mid, "1k" if res == "1k" else "2k"); print("model", mid, r); credits.append((mid, mid, "ph"))
        except Exception as e: print("FAILED model", mid, e)
    lines = ["# Credits", "", "Everything in assets/materials and assets/models is CC0 (public domain).", "",
             "| asset | source |", "|---|---|"]
    for n, i, s in sorted(set(credits)):
        url = ("https://ambientcg.com/view?id=" if s == "acg" else "https://polyhaven.com/a/") + i
        lines.append("| %s | [%s](%s) (%s) |" % (n, i, url, "ambientCG" if s == "acg" else "Poly Haven"))
    lines += ["", "People: MakeHuman / MPFB (CC0 output and system assets), see docs/PEOPLE_PC.md.", ""]
    if not args: open(os.path.join(ROOT, "assets/CREDITS.md"), "w").write("\n".join(lines))

main()
