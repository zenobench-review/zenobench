#!/usr/bin/env python3
"""Regenerate the running example's SVG/PNG figure and TeX values (needs Pillow and ReportLab's fonts)."""
from pathlib import Path
import argparse
import io
import reportlab
from gen_examples import load_case, ROOT

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--check', action='store_true')
args = parser.parse_args()
data, stats = load_case('running')
front = stats['front']
fast_point = min(front, key=lambda point: point['makespan'])
lines = [line.split() for line in (ROOT/'paper/inputs/running/front.cert').read_text().splitlines()]
plan_index = front.index(fast_point) + 1
cursor = next(i for i, row in enumerate(lines) if row[:2] == ['plan', str(plan_index)]) + 1
planes = []
for _ in range(data['p']):
    header = lines[cursor]
    assert header[0] == 'plane'
    count = int(header[2])
    planes.append([tuple(map(int, row)) for row in lines[cursor+1:cursor+1+count]])
    cursor += count + 1
assert data['p'] == 2 and data['t'] == 3 and data['n'] == 2
assert all(len(legs) == 4 and all(leg[3]-leg[2] == 1 for leg in legs) for legs in planes)
assert max(leg[3] for legs in planes for leg in legs) == fast_point['makespan']
assert sum(data['c'][leg[1]-1] for legs in planes for leg in legs if 1 <= leg[1] <= data['n']) == fast_point['cost']
passenger_a = sorted((leg for legs in planes for leg in legs if leg[4] == 1), key=lambda leg: leg[2])
wait_start, wait_end = passenger_a[0][3], passenger_a[1][2]
assert passenger_a[0][1] == passenger_a[1][0] == 1
assert data['d'] == data['db']
no_transfer_time = (2*((data['t']+data['p']-1)//data['p'])-1) * min(a+b for a,b in zip(data['d'],data['db']))
words = ('zero','one','two','three','four','five','six','seven','eight','nine')
values = {'examplePlanesWord': words[data['p']], 'examplePassengersWord': words[data['t']],
          'exampleNoTransferTimeWord': words[no_transfer_time],
          'exampleTransferWaitStart': wait_start, 'exampleTransferWaitEnd': wait_end}

import html
import math
import re
from PIL import Image, ImageDraw, ImageFont

OUT = ROOT / 'paper/generated'
W, H, SCALE = 1050, 370, 3
image = Image.new('RGB', (W*SCALE, H*SCALE), 'white')
draw = ImageDraw.Draw(image)
svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="180mm" height="63.43mm" viewBox="0 0 {W} {H}">',
       '<title>MultiZenoTravel: a passenger transfer reduces makespan</title>',
       f'<desc>Two planes transport three passengers. Passenger a waits at city C1 from {wait_start} to {wait_end}, then changes planes. The plan costs {fast_point["cost"]} and finishes at time {fast_point["makespan"]}.</desc>',
       '<rect width="1050" height="370" fill="white"/>']
INK, MUTED, GRID = '#17232D', '#52606D', '#DCE2E7'
ORANGE, BLUE, TEAL = '#A34B11', '#254A98', '#12655E'
FONTS = str(Path(reportlab.__file__).parent / 'fonts') + '/'

def xy(p):
    return tuple(round(v*SCALE) for v in p)

def line(points, color=INK, width=1.4, dash=False):
    coords = ' '.join(f'{x},{y}' for x,y in points)
    dash_attr = ' stroke-dasharray="6 4"' if dash else ''
    svg.append(f'<polyline points="{coords}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linejoin="round"{dash_attr}/>')
    if not dash:
        draw.line([xy(p) for p in points], fill=color, width=round(width*SCALE), joint='curve')
    else:
        for (x1,y1),(x2,y2) in zip(points, points[1:]):
            length = math.hypot(x2-x1,y2-y1)
            for d in range(0, math.ceil(length), 10):
                e = min(d+6,length)
                a = (x1+(x2-x1)*d/length,y1+(y2-y1)*d/length)
                b = (x1+(x2-x1)*e/length,y1+(y2-y1)*e/length)
                draw.line([xy(a),xy(b)], fill=color, width=round(width*SCALE))

def rect(x,y,w,h,fill='white',stroke=None,width=1.2,r=0):
    svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke or "none"}" stroke-width="{width}"/>')
    box = xy((x,y))+xy((x+w,y+h))
    if r:
        draw.rounded_rectangle(box,radius=round(r*SCALE),fill=fill,outline=stroke,width=round(width*SCALE))
    else:
        draw.rectangle(box,fill=fill,outline=stroke,width=round(width*SCALE))

def text(x,y,value,size=17,color=INK,bold=False,anchor='middle'):
    fontname = 'VeraBd.ttf' if bold else 'Vera.ttf'
    font = ImageFont.truetype(FONTS+fontname,round(size*SCALE))
    small = ImageFont.truetype(FONTS+fontname,round(size*0.7*SCALE))
    pieces = [({'₁':'1','₂':'2','_I':'I','_G':'G'}.get(part,part), part in ('₁','₂','_I','_G'))
              for part in re.split('([₁₂]|_[IG])',value) if part]
    markup = ''.join(f'<tspan baseline-shift="-25%" font-size="70%">{part}</tspan>'
                     if sub else html.escape(part) for part,sub in pieces)
    svg.append(f'<text x="{x}" y="{y}" font-family="Bitstream Vera Sans, DejaVu Sans, sans-serif" font-size="{size}" font-weight="{700 if bold else 400}" text-anchor="{anchor}" fill="{color}">{markup}</text>')
    total = sum((small if sub else font).getlength(part) for part,sub in pieces)
    offset = {'middle':-total/2,'start':0,'end':-total}[anchor]
    for part,sub in pieces:
        active_font = small if sub else font
        draw.text((round(x*SCALE+offset),round((y+(size*0.25 if sub else 0))*SCALE)),
                  part,font=active_font,fill=color,anchor='ls')
        offset += active_font.getlength(part)

def circle(x,y,r,fill='white',stroke=INK,width=1.4):
    svg.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>')
    draw.ellipse(xy((x-r,y-r))+xy((x+r,y+r)),fill=fill,outline=stroke,width=round(width*SCALE))

def arrow_tip(x,y,color=ORANGE):
    pts=[(x,y),(x-5,y-9),(x+5,y-9)]
    svg.append('<polygon points="'+' '.join(f'{a},{b}' for a,b in pts)+f'" fill="{color}"/>')
    draw.polygon([xy(p) for p in pts],fill=color)

text(20,29,'(a)  The instance',20,bold=True,anchor='start')
text(390,29,'(b)  A plan with a passenger transfer',20,bold=True,anchor='start')
line([(354,13),(354,351)],GRID,1)

start,goal,fast,slow=(52,181),(294,181),(173,99),(173,262)
for a,b in [(start,fast),(fast,goal),(start,slow),(slow,goal),(fast,slow)]:
    line([a,b], '#7A8792',1.5)
for x,y,label in [(104,130,str(data['d'][0])),(242,130,str(data['db'][0])),(104,231,str(data['d'][1])),(242,231,str(data['db'][1])),(173,185,str(data['D'][0][1]))]:
    rect(x-12,y-18,24,24)
    text(x,y,label,18,bold=True)
# The schedule uses hub words, not symbols: at its size a subscript I next to city 1's subscript 1
# reads as the same label.
for (x,y),name,symbol in [(start,'Start','C_I'),(goal,'Goal','C_G')]:
    rect(x-31,y-25,62,50,'#F3F5F7',INK,r=4)
    text(x,y-4,name,17,bold=True)
    text(x,y+17,symbol,17)
for (x,y),name in [(fast,'C₁'),(slow,'C₂')]:
    circle(x,y,22,'white',INK)
    text(x,y+7,name,21,bold=True)
text(173,60,f"Landing cost {data['c'][0]}",16)
text(173,310,f"Landing cost {data['c'][1]}",16)
text(173,347,'Edge labels: flight duration',15,MUTED)

x0,step=465,136
top1,top2,flight_h=99,250,43
for k in range(fast_point['makespan']+1):
    x=x0+k*step
    line([(x,76),(x,305)],GRID,1)
    text(x,66,str(k),17,color=MUTED)
text(x0-22,66,'Time',15,color=MUTED,anchor='end')
text(x0-20,126,'Plane 1',17,bold=True,anchor='end')
text(x0-20,277,'Plane 2',17,bold=True,anchor='end')

place = {0:'Start', 1:'C₁', 2:'C₂', data['n']+1:'Goal'}
routes = [[place[legs[0][0]]] + [place[leg[1]] for leg in legs] for legs in planes]
loads = [[chr(96+leg[4]) if leg[4] else None for leg in legs] for legs in planes]
styles={'a':('#FFF0DF',ORANGE),'b':('#EDF1FC',BLUE),'c':('#E7F4F1',TEAL)}
for row,y in enumerate([top1,top2]):
    for k,passenger in enumerate(loads[row]):
        x=x0+k*step
        if passenger:
            fill,color=styles[passenger]
            rect(x,y,step,flight_h,fill,color,1.5)
            text(x+step/2,y+28,passenger,21,color,bold=True)
        else:
            rect(x,y,step,flight_h,'#F7F8F9')
            line([(x,y),(x+step,y),(x+step,y+flight_h),(x,y+flight_h),(x,y)],'#85909B',1.2,True)
            text(x+step/2,y+27,'empty',17,MUTED)
    for k,place in enumerate(routes[row]):
        text(x0+k*step,y+flight_h+23,place,16)

drop,pick=x0+wait_start*step,x0+wait_end*step
line([(drop,top1+flight_h+30),(drop,204),(pick,204),(pick,top2-3)],ORANGE,2,True)
circle(drop,top1+flight_h+30,3.2,ORANGE,ORANGE)
arrow_tip(pick,top2-3)
rect((drop+pick)/2-81,177,162,24,'white')
text((drop+pick)/2,195,'a waits at C₁',17,ORANGE,bold=True)
text(737,347,f"Cost {fast_point['cost']}  ·  Makespan {fast_point['makespan']}  ·  Without transfers: at least {no_transfer_time}",16,bold=True)

svg.append('</svg>')
stream = io.BytesIO()
image.save(stream, format='PNG', dpi=(444.5,444.5))
tex = '% Generated by paper/scripts/gen_transfer_figure.py from the checked running example.\n'
tex += ''.join('\\newcommand{\\'+key+'}{'+str(value)+'}\n' for key,value in values.items())
outputs = {'multizeno-transfer.svg': '\n'.join(svg).encode(),
           'multizeno-transfer.png': stream.getvalue(), 'transfer-example.tex': tex.encode()}
from PIL import features
if not features.check('raqm'):
    raise SystemExit('transfer example: the PNG needs Pillow with Raqm, which needs the FriBiDi library '
                     '(brew install fribidi, or apt install libfribidi0)')
for name, content in outputs.items():
    path = OUT/name
    if args.check:
        if not path.exists() or path.read_bytes() != content:
            raise SystemExit(f'{path.relative_to(ROOT)} is stale: run make examples')
    else:
        path.write_bytes(content)
print('transfer example: checked records match; figure and values '+('up to date' if args.check else 'generated'))
