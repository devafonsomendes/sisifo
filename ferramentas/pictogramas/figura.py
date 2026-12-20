"""Gerador de pictogramas de exercícios (SVG, monocromático, para template image)."""
import math

L = dict(torso=50, ua=28, fa=26, th=38, sh=36, foot=11, head=10, neck=3)
W = dict(torso=15, ua=10, fa=9, th=12, sh=10.5, foot=8)
FAR = 0.38      # opacidade dos membros do lado de lá
EQ = 1.0        # opacidade do equipamento principal
SUP = 0.32      # opacidade de bancos/máquinas/chão

def P(p, ang, ln):
    a = math.radians(ang)
    return (p[0] + ln*math.cos(a), p[1] + ln*math.sin(a))


R = dict(hip=8.5, sho=10.5, elb=5.2, hand=4.2, knee=6.4, ank=4.6, toe=3.4, head=10)

class Fig:
    def __init__(s, hip, torso, arm, leg, farm=None, fleg=None, head=None, foot=0, ffoot=None):
        s.hip, s.torso = hip, torso
        s.sho = P(hip, torso, L['torso'])
        s.headc = P(s.sho, torso if head is None else head, R['sho'] + 3 + R['head'])
        lim = lambda base, ang, a, b: (lambda j: (j, P(j, ang[1], L[b])))(P(base, ang[0], L[a]))
        farm = farm or arm; fleg = fleg or leg
        s.elb, s.hand = lim(s.sho, arm, 'ua', 'fa'); s.felb, s.fhand = lim(s.sho, farm, 'ua', 'fa')
        s.knee, s.ank = lim(hip, leg, 'th', 'sh'); s.fknee, s.fank = lim(hip, fleg, 'th', 'sh')
        s.toe = P(s.ank, foot, L['foot']); s.ftoe = P(s.fank, foot if ffoot is None else ffoot, L['foot'])

    def prims(s):
        o = []; c = lambda a, ra, b, rb, role: o.append(('cap', a, ra, b, rb, role))
        for role, (k, a, t, e, h) in (('far', (s.fknee, s.fank, s.ftoe, s.felb, s.fhand)),):
            c(s.hip, R['hip'], k, R['knee'], role); c(k, R['knee'], a, R['ank'], role); c(a, R['ank'], t, R['toe'], role)
            c(s.sho, R['sho']*0.7, e, R['elb'], role); c(e, R['elb'], h, R['hand'], role)
        c(s.hip, R['hip'], s.knee, R['knee'], 'fg'); c(s.knee, R['knee'], s.ank, R['ank'], 'fg'); c(s.ank, R['ank'], s.toe, R['toe'], 'fg')
        c(s.hip, R['hip'], s.sho, R['sho'], 'fg')
        o.append(('circle', s.headc, R['head'], 'fg'))
        c(s.sho, R['sho']*0.7, s.elb, R['elb'], 'fg'); c(s.elb, R['elb'], s.hand, R['hand'], 'fg')
        return o

def barra(c, r=15):  return [('ring', c, r, 'eq'), ('circle', c, 3.4, 'eq')]
def haltere(c, r=8): return [('ring', c, r, 'eq'), ('circle', c, 2.6, 'eq')]
def disco(c, r=13):  return [('ring', c, r, 'eq'), ('circle', c, 3, 'eq')]
def kettlebell(c):   return [('circle', (c[0], c[1]-10), 10, 'eq'), ('ring', (c[0], c[1]+1), 5.5, 'eq')]
def pega(c, w=26, ang=0):
    a = P(c, ang, w); b = P(c, ang+180, w); return [('cap', a, 2.4, b, 2.4, 'eq')]
def linha(a, b, w=2.6, role='sup'): return [('cap', a, w, b, w, role)]
def banco(x0, x1, y, pernas=True, ang=0):
    o = linha((x0, y), (x1, y), 3.4)
    if pernas: o += linha((x0+8, y), (x0+8, -999), 2) + linha((x1-8, y), (x1-8, -999), 2)
    return o
def cabo(a, b): return [('cap', a, 0.9, b, 0.9, 'sup'), ('circle', b, 4.5, 'sup')]
def chao(): return [('floor',)]

TEMAS = {
  'claro':  dict(fg='#1C1C1E', far='#1C1C1E', far_o=0.32, eq='#1F4E79', sup='#1C1C1E', sup_o=0.22),
  'escuro': dict(fg='#F2F2F7', far='#F2F2F7', far_o=0.36, eq='#7FA9D6', sup='#F2F2F7', sup_o=0.26),
  'mono':   dict(fg='#000000', far='#000000', far_o=0.35, eq='#000000', sup='#000000', sup_o=0.25),
}

def _cap(a, ra, b, rb):
    dx, dy = b[0]-a[0], b[1]-a[1]; d = math.hypot(dx, dy) or 1e-6
    ux, uy = dx/d, dy/d
    # tangentes externas (aprox. para raios diferentes)
    sa = (ra - rb)/d; sa = max(-0.99, min(0.99, sa)); ca = math.sqrt(1-sa*sa)
    nx1, ny1 = -uy*ca + ux*sa, ux*ca + uy*sa
    nx2, ny2 = uy*ca + ux*sa, -ux*ca + uy*sa
    return a, ra, b, rb, (a[0]+nx1*ra, a[1]+ny1*ra), (b[0]+nx1*rb, b[1]+ny1*rb), (b[0]+nx2*rb, b[1]+ny2*rb), (a[0]+nx2*ra, a[1]+ny2*ra)

def svg(prims, tema='mono', size=200, pad=16, camada=None):
    """camada=None: tudo; 'figura': corpo+apoios; 'equip': só equipamento (para pintar com a cor de destaque)."""
    t = TEMAS[tema]
    floor = any(p[0] == 'floor' for p in prims)
    xs, ys = [], []
    for p in prims:
        if p[0] == 'cap':
            for q, r in ((p[1], p[2]), (p[3], p[4])):
                if q[1] < -900: continue
                xs += [q[0]-r, q[0]+r]; ys += [q[1]-r, q[1]+r]
        elif p[0] in ('circle', 'ring'):
            xs += [p[1][0]-p[2], p[1][0]+p[2]]; ys += [p[1][1]-p[2], p[1][1]+p[2]]
    fy = min(ys) - 3
    ys.append(fy)
    cx, cy = (min(xs)+max(xs))/2, (min(ys)+max(ys))/2
    span = max(max(xs)-min(xs), max(ys)-min(ys))
    k = min(1.25, (size-2*pad)/span)
    T = lambda q: (size/2 + (q[0]-cx)*k, size/2 - (max(q[1], fy)-cy)*k)
    def role_of(p): return p[5] if p[0] == 'cap' else (p[3] if p[0] in ('circle', 'ring') else 'sup')
    def keep(p):
        r = role_of(p)
        return camada is None or (camada == 'equip') == (r == 'eq')
    def col(role):
        if role == 'fg': return f'fill="{t["fg"]}"', None
        if role == 'far': return f'fill="{t["far"]}"', t['far_o']
        if role == 'eq': return f'fill="{t["eq"]}"', None
        return f'fill="{t["sup"]}"', t['sup_o']
    el = []
    if floor and keep(('floor',)):
        y = T((0, fy))[1] + 1.5*k
        f, o = col('sup')
        el.append(f'<rect x="{pad}" y="{y:.1f}" width="{size-2*pad}" height="{3*k:.1f}" rx="{1.5*k:.1f}" {f} opacity="{o}"/>')
    for p in prims:
        if p[0] == 'floor' or not keep(p): continue
        if p[0] == 'cap':
            a, ra, b, rb, p1, p2, p3, p4 = _cap(p[1], p[2], p[3], p[4])
            A, B = T(a), T(b); Q = [T(x) for x in (p1, p2, p3, p4)]
            f, o = col(p[5])
            el.append(f'<g {f}' + (f' opacity="{o}"' if o else '') + '>')
            el.append(f'<circle cx="{A[0]:.1f}" cy="{A[1]:.1f}" r="{ra*k:.1f}"/><circle cx="{B[0]:.1f}" cy="{B[1]:.1f}" r="{rb*k:.1f}"/>')
            el.append('<polygon points="' + ' '.join(f'{x:.1f},{y:.1f}' for x, y in Q) + '"/></g>')
        elif p[0] == 'circle':
            c = T(p[1]); f, o = col(p[3])
            el.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{p[2]*k:.1f}" {f}' + (f' opacity="{o}"' if o else '') + '/>')
        elif p[0] == 'ring':
            c = T(p[1]); f, o = col(p[3]); stroke = f.split('"')[1]
            el.append(f'<circle cx="{c[0]:.1f}" cy="{c[1]:.1f}" r="{(p[2]-1.8)*k:.1f}" fill="none" stroke="{stroke}" stroke-width="{3.6*k:.1f}"' + (f' opacity="{o}"' if o else '') + '/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}">' + ''.join(el) + '</svg>'

# ---------- vista de frente ----------
class FigFront:
    """Figura de frente. arm=(ângulo braço, antebraço) do braço direito (lado direito da imagem); o esquerdo é espelhado."""
    def __init__(s, base, arm, leg=(272, 270), seated=False, larm=None, lleg=None):
        cx, hy = base
        s.o = []
        mir = lambda a: (180 - a[0], 180 - a[1])
        larm = larm or mir(arm); lleg = lleg or mir(leg)
        s.hipR, s.hipL = (cx+8, hy), (cx-8, hy)
        s.shoR, s.shoL = (cx+15, hy+46), (cx-15, hy+46)
        s.headc = (cx, hy+46+R['sho']+3+R['head'])
        c = lambda a, ra, b, rb: s.o.append(('cap', a, ra, b, rb, 'fg'))
        tl = L['th']*(0.35 if seated else 1)
        def leg_(h, ang):
            k = P(h, ang[0], tl); a = P(k, ang[1], L['sh']); c(h, R['hip']*0.9, k, R['knee']); c(k, R['knee'], a, R['ank']); return k, a
        def arm_(sh, ang):
            e = P(sh, ang[0], L['ua']); h = P(e, ang[1], L['fa']); c(sh, R['sho']*0.62, e, R['elb']); c(e, R['elb'], h, R['hand']); return e, h
        s.kneeR, s.ankR = leg_(s.hipR, leg); s.kneeL, s.ankL = leg_(s.hipL, lleg)
        c((cx, hy+2), 11, (cx, hy+40), 13)
        c(s.shoL, 6.5, s.shoR, 6.5)
        s.o.append(('circle', s.headc, R['head'], 'fg'))
        s.elbR, s.handR = arm_(s.shoR, arm); s.elbL, s.handL = arm_(s.shoL, larm)
    def prims(s): return s.o

# ---------- extras ----------
def haltere_lado(c, ang=90):   # haltere em pega neutra, visto de lado
    a, b = P(c, ang, 7), P(c, ang+180, 7)
    return [('cap', a, 1.8, b, 1.8, 'eq'), ('cap', P(a, ang, 0), 5.2, P(a, ang, 3), 5.2, 'eq'), ('cap', P(b, ang+180, 0), 5.2, P(b, ang+180, 3), 5.2, 'eq')]
def corda_pega(c): return [('cap', c, 1.6, (c[0], c[1]-12), 2.6, 'eq')]
def trilhos(x0, x1, y0=-999, y1=None):
    y1 = y1 if y1 is not None else 150
    return linha((x0, y0), (x0, y1), 1.8) + linha((x1, y0), (x1, y1), 1.8)
def caixa(x0, x1, h):
    return [('cap', (x0, h), 2, (x1, h), 2, 'sup'), ('cap', (x0, h), 2, (x0, -999), 2, 'sup'), ('cap', (x1, h), 2, (x1, -999), 2, 'sup')]
def seta(a, b, role='eq'):
    ang = math.degrees(math.atan2(b[1]-a[1], b[0]-a[0]))
    return [('cap', a, 1.4, b, 1.4, role), ('cap', b, 1.4, P(b, ang+150, 7), 1.4, role), ('cap', b, 1.4, P(b, ang-150, 7), 1.4, role)]
def arco(c, rx, ry, a0, a1, w=1.3, role='eq', n=28):
    pts = [(c[0]+rx*math.cos(math.radians(a0+(a1-a0)*i/n)), c[1]+ry*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    return [('cap', pts[i], w, pts[i+1], w, role) for i in range(n)]
def encosto(hip, ang, comp=64, lado=-90, perna=True):
    a = P(P(hip, ang, -10), ang+lado, 12); b = P(a, ang, comp)
    o = linha(a, b, 3.4)
    if perna: o += linha(P(a, ang, comp*0.35), (P(a, ang, comp*0.35)[0], -999), 2)
    return o
def assento(hip, w=34, x_off=0):
    y = hip[1]-R['hip']-3
    return linha((hip[0]-w/2+x_off, y), (hip[0]+w/2+x_off, y), 3.4) + linha((hip[0]+x_off, y), (hip[0]+x_off, -999), 2.4)
def roldana(p): return [('circle', p, 4.5, 'sup')]
