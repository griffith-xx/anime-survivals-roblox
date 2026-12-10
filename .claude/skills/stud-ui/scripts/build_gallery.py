import os, re
from PIL import Image
B="G:/My Drive/claude skill/ui/Stud UI ทุกเวอร์ชั่น"
out={"rejected":"assets/gallery/rejected","approved":"assets/gallery/approved"}
import shutil
for d in out.values():
    shutil.rmtree(d,ignore_errors=True); os.makedirs(d,exist_ok=True)  # rebuild from scratch (no stale files)
APPROVED_HINT=["(ชอบ","07 สีสดขึ้น","11 ","17 ตู้หมุน","19 ตู้หมุน","20 ตู้หมุน","18 ไอคอนปุ่มซ้ายสมส่วน","4 ไอคอนสติกเกอร์","2 วงล้อเฟือง สมส่วน","3 ตู้กาชาปอง สมส่วน","3 ตู้หุ่นยนต์ สีเต็มถึงขอบ","3a ซูม สีเต็ม",
  "1 วงล้อใหญ่ + คันโยก","2 หมุนได้กุญแจ","6 Lucky Spin ไอคอนเล็กลงนิด","4 Gear Spin ใหม่ พื้นม่วง","5 เฟรมต่อเฟรม หมุนทั้งสองวง","3 สุดท้าย","2 แก้แล้ว","2 ไอคอนขวา แสงสีตามข้อเสนอ","9 หลังแก้","8 เลื่อนทีละแถว","1 เฟรมต่อเฟรม คันโยกหด","4 สุดท้าย"]
rows=[]
for root,dirs,files in os.walk(B):
    for f in sorted(files):
        if not f.lower().endswith((".png",".jpg",".jpeg")): continue
        full=os.path.join(root,f); rel=os.path.relpath(full,B).replace("\\","/")
        parts=rel.split("/")
        folder=parts[0] if len(parts)>1 else ""
        num=(folder or f).split(" ")[0]
        reason=""
        m=re.search(r"\((ไม่ชอบ[^)]*|ยังสวยไม่พอ|ชอบ[^)]*|พลาด)\)", rel)
        if m: reason=m.group(1)
        stem=os.path.splitext(f)[0]
        stem=re.sub(r"\s*\((ไม่ชอบ[^)]*|ยังสวยไม่พอ|ชอบ[^)]*|พลาด)\)","",stem)
        if not folder: stem=" ".join(stem.split(" ")[1:])
        if "ใช้ต่อ" in reason: kind="approved"
        elif ("ไม่ชอบ" in rel) or ("ยังสวยไม่พอ" in rel) or ("พลาด" in rel) or (num=="18" and "ก่อน" in f) or ("ก่อนแก้" in f) or ("ใหญ่ไปนิด" in f) or ("แก้ต่อ" in f): kind="rejected"
        elif any(h in rel for h in APPROVED_HINT): kind="approved"
        else: continue
        name=f"{num} {stem}"[:60].rstrip(" .-")
        if reason: name+=f" ({reason[:45].rstrip(' .-')})"
        name=re.sub(r'[<>:"|?*/]','',name).replace(chr(92),'')+".jpg"
        im=Image.open(full).convert("RGB"); im.thumbnail((1280,1280))
        im.save(os.path.join(out[kind],name),quality=85)
        rows.append(f"{kind}: {name}  <-  {rel}")
open("assets/gallery/_index.txt","w",encoding="utf-8").write("Gallery index: kind: file  <-  original in 'Stud UI ทุกเวอร์ชั่น'\n"+"\n".join(rows))
print(sum(r.startswith("approved") for r in rows), sum(r.startswith("rejected") for r in rows))
