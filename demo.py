import pya, os
layout = pya.Layout()
filename = os.environ["DEMO_FILE"]
if os.environ.get("DEMO_EDIT"):
    layout.read(filename)
    cell = layout.top_cell()
else:
    layout.dbu = 0.001
    cell = layout.create_cell("BRIDGE")
def box(layer,x,y,w,h):
    cell.shapes(layout.layer(layer,0)).insert(pya.DBox(x,y,x+w,y+h))
if os.environ.get("DEMO_EDIT"):
    box(3,36,31,48,18)
else:
    box(1,0,0,120,80)
    for x in [6,94]:
        for y in range(8,73,16):
            box(3,x,y-5,20,10)
    for y in range(8,73,16):
        box(2,16,y-2,88,4)
    for x in [30,80]:
        box(2,x,5,10,70)
layout.write(filename)
