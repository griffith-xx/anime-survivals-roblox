"""Pack Lua files into one .rbxmx (a Folder of ModuleScripts) so Studio can load them without copy-paste.
Usage: python pack_rbxmx.py <out.rbxmx> <FolderName> <file.lua> [<file.lua> ...]
Each file becomes a ModuleScript named after the file (without .lua / .client.lua).
Load in Studio: drag the file in, or (local preview) copy it into <Studio>\\content\\textures\\... and run
game:GetObjects("rbxasset://textures/.../file.rbxmx")[1].Parent = game.ReplicatedStorage"""
import sys, os
from xml.sax.saxutils import escape

out, folder, files = sys.argv[1], sys.argv[2], sys.argv[3:]
ref = [0]
def nref():
    ref[0] += 1
    return "RBX%08X" % ref[0]
items = []
for f in files:
    name = os.path.basename(f)
    for ext in (".client.lua", ".server.lua", ".lua"):
        if name.endswith(ext):
            name = name[: -len(ext)]
            break
    src = open(f, encoding="utf-8").read()
    items.append(
        '<Item class="ModuleScript" referent="%s"><Properties><string name="Name">%s</string>'
        '<ProtectedString name="Source">%s</ProtectedString></Properties></Item>' % (nref(), escape(name), escape(src))
    )
xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4"><Item class="Folder" referent="%s">'
       '<Properties><string name="Name">%s</string></Properties>%s</Item></roblox>') % (nref(), escape(folder), "".join(items))
open(out, "w", encoding="utf-8").write(xml)
print("packed", len(files), "->", out)
