"""As poses de todos os exercícios. Coordenadas com y para cima, ângulos em graus (0 = direita, 90 = cima). A figura olha para a direita."""
import sys
from figura import *

E = {}
def reg(nome):
    def d(fn): E[nome] = fn; return fn
    return d
def em(nomes, fn):
    for n in nomes: E[n] = fn

# ---- poses base ----
def de_pe(arm=(270, 270), farm=None, torso=90, leg=(271, 269), fleg=None, hip=(100, 80), head=None, foot=0):
    return Fig(hip, torso, arm, leg, farm=farm, fleg=fleg, head=head, foot=foot)
def sentado(arm, farm=None, torso=95, hip=(90, 58), leg=(0, 270), head=None):
    return Fig(hip, torso, arm, leg, farm=farm, head=head)
def deitado(arm, farm=None, inc=0, hip=(58, 64), leg=(200, 272), head=None):
    return Fig(hip, inc, arm, leg, farm=farm, head=inc if head is None else head)
def agach(arm, farm=None, torso=58, hip=(86, 72), head=None):
    return Fig(hip, torso, arm, (-6, 250), farm=farm, head=head if head is not None else torso+8)
def lunge(arm=(270, 270), farm=None, torso=90, hip=(100, 66)):
    return Fig(hip, torso, arm, (315, 268), farm=farm, fleg=(238, 192), foot=0, ffoot=270)
def hinge(arm=(270, 270), farm=None, torso=30, hip=(88, 72), leg=(282, 266)):
    return Fig(hip, torso, arm, leg, farm=farm, head=torso+12)
def prancha_mao(torso=10, arm=(268, 268), leg=(190, 190), hip=(70, 42), fleg=None):
    return Fig(hip, torso, arm, leg, fleg=fleg, foot=262)
def pendurado(leg=(268, 262), fleg=None):
    f = Fig((100, 40), 90, (78, 96), leg, fleg=fleg, foot=300)
    return f, [('circle', P(f.hand, 90, 4), 4.5, 'eq')] + linha((P(f.hand, 90, 4)[0]-40, P(f.hand, 90, 4)[1]), (P(f.hand, 90, 4)[0]+40, P(f.hand, 90, 4)[1]), 1.6)

# ================= PEITO =================
def supino(inc, equip, arm=(90, 90), farm=None, smith=False, aberto=False):
    hip = (58, 64) if inc >= 0 else (58, 80)
    f = deitado(arm, farm=farm, inc=inc, hip=hip, leg=(200, 272) if inc <= 5 else (192, 272))
    if inc == 0: base = banco(38, 128, 55)
    else: base = encosto(hip, inc) + linha(P(P(hip, 270, R['hip']+3), 180, 26), P(P(hip, 270, R['hip']+3), 0, 4), 3.4)
    if inc < 0: f = Fig(hip, inc, arm, (165, 250), farm=farm, head=inc, foot=270)
    eq = equip(f.hand)
    if aberto: eq = equip(f.hand) + equip(f.fhand)
    o = base + chao() + f.prims() + eq
    if smith: o = trilhos(f.hand[0]-20, f.hand[0]+20) + o
    return o
E['supino-plano-barra'] = lambda: supino(0, barra)
E['supino-inclinado-barra'] = lambda: supino(30, barra)
E['supino-declinado-barra'] = lambda: supino(-15, barra)
E['supino-plano-halteres'] = lambda: supino(0, haltere)
E['supino-inclinado-halteres'] = lambda: supino(30, haltere)
E['supino-declinado-halteres'] = lambda: supino(-15, haltere)
E['squeeze-press-halteres'] = lambda: supino(0, lambda h: haltere_lado((h[0]+5, h[1]+2), 0))
E['aberturas-halteres'] = lambda: supino(0, haltere, arm=(115, 70), farm=(250, 290), aberto=True)
E['aberturas-inclinadas-halteres'] = lambda: supino(30, haltere, arm=(130, 85), farm=(250, 300), aberto=True)
E['pullover-haltere'] = lambda: supino(0, lambda h: haltere_lado(h, 90), arm=(18, 12))
E['supino-smith'] = lambda: supino(0, barra, smith=True)
E['supino-inclinado-smith'] = lambda: supino(30, barra, smith=True)

def maquina_peito(arm, extra=None):
    f = sentado(arm, torso=92)
    o = assento(f.hip) + encosto(f.hip, 92, 60, lado=90) + chao() + f.prims() + pega(f.hand, 9, 90)
    return o + (extra(f) if extra else [])
E['chest-press'] = lambda: maquina_peito((-5, 5))
E['chest-press-inclinado'] = lambda: maquina_peito((25, 35))
E['peck-deck'] = lambda: maquina_peito((0, 95), extra=lambda f: linha(P(f.elb, 270, 8), P(f.hand, 90, 6), 4, 'eq'))[:-3] + linha(P(sentado((0, 95), torso=92).elb, 270, 8), P(sentado((0, 95), torso=92).hand, 90, 6), 4.5, 'eq')

def crossover(alto=True):
    f = de_pe(arm=(305, 330) if alto else (25, 50), torso=80, leg=(285, 262), fleg=(255, 275))
    pul = (f.hand[0]-58, f.hand[1]+(70 if alto else -48)); pul = (pul[0], max(pul[1], -30))
    if not alto: pul = (f.hand[0]-50, f.toe[1]+4)
    return chao() + roldana(pul) + cabo(f.hand, pul)[:1] + f.prims() + pega(f.hand, 4, 90)
E['crossover-cabo'] = lambda: crossover(True)
E['crossover-baixo-cima'] = lambda: crossover(False)

def flexao(inc=10, arm=(268, 268), base=None):
    f = prancha_mao(torso=inc, arm=arm)
    o = chao() + f.prims()
    if inc > 15:   # mãos num banco
        o = caixa(f.hand[0]-14, f.hand[0]+14, f.hand[1]-2) + o
    if inc < 0:    # pés num banco
        o = caixa(f.toe[0]-20, f.toe[0]+8, f.toe[1]-4) + o
    return o
E['flexoes'] = lambda: flexao(10)
E['flexoes-inclinadas'] = lambda: flexao(28)
E['flexoes-declinadas'] = lambda: flexao(-14)
E['flexoes-diamante'] = lambda: flexao(10, arm=(300, 240))

def fundos_(torso=75, arm=(250, 300)):
    f = Fig((100, 60), torso, arm, (262, 200), head=torso+5, foot=250)
    return f.prims() + linha((f.hand[0]-26, f.hand[1]-4), (f.hand[0]+26, f.hand[1]-4), 3.4, 'eq') + linha((f.hand[0]+20, f.hand[1]-4), (f.hand[0]+20, -999), 2) + chao()
E['fundos-peito'] = lambda: fundos_(70, (230, 290))
E['fundos'] = lambda: fundos_(88, (240, 300))

# ================= COSTAS =================
E['peso-morto'] = lambda: (lambda f: chao() + f.prims() + barra(P(f.hand, 270, 0)))(Fig((80, 62), 42, (272, 270), (325, 250), head=52))
E['peso-morto-sumo'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(Fig((84, 56), 58, (270, 270), (335, 258), fleg=(300, 268), head=65))
E['rack-pull'] = lambda: (lambda f: chao() + linha((f.hand[0]+14, f.hand[1]-14), (f.hand[0]+14, -999), 2.4) + linha((f.hand[0]+6, f.hand[1]-14), (f.hand[0]+20, f.hand[1]-14), 2.4) + f.prims() + barra(f.hand))(Fig((88, 70), 62, (272, 272), (295, 262), head=70))
E['remada-barra'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(hinge(arm=(228, 285), torso=30))
E['remada-pendlay'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(hinge(arm=(272, 272), torso=8, hip=(84, 66), leg=(300, 258)))
def landmine_remada(um=False):
    f = hinge(arm=(255, 280), farm=None if not um else (275, 275), torso=32)
    piv = (f.hand[0]+70, f.toe[1]-2)
    o = chao() + linha(f.hand, piv, 2.6, 'eq') + f.prims() + barra(P(f.hand, 160, 10), 12)
    if um: o = chao() + linha(f.hand, piv, 2.6, 'eq') + f.prims() + barra(P(f.hand, 160, 10), 12)
    return o
E['remada-t'] = lambda: landmine_remada()
E['remada-meadows'] = lambda: (lambda f: chao() + linha(f.hand, (f.hand[0]-75, f.toe[1]-2), 2.6, 'eq') + f.prims() + barra(P(f.hand, 20, 10), 12))(Fig((95, 72), 35, (240, 285), (300, 262), farm=(300, 300), fleg=(250, 275), head=45))
E['encolhimentos-barra'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand) + seta((f.sho[0]+24, f.sho[1]-6), (f.sho[0]+24, f.sho[1]+10)))(de_pe(arm=(276, 276)))
E['encolhimentos-halteres'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0) + seta((f.sho[0]+24, f.sho[1]-6), (f.sho[0]+24, f.sho[1]+10)))(de_pe(arm=(272, 272)))
def remada_halt():
    f = Fig((70, 62), 6, (225, 285), (285, 268), farm=(270, 270), fleg=(275, 182), head=14)
    b = banco(f.fknee[0]-14, f.fhand[0]+14, f.fknee[1]-R['knee']-3)
    return chao() + b + f.prims() + haltere_lado(f.hand, 0)
E['remada-haltere'] = remada_halt
E['remada-banco-inclinado'] = lambda: (lambda f: chao() + encosto(f.hip, 40, 66, lado=-90, perna=True) + f.prims() + haltere_lado(f.hand, 0))(Fig((70, 50), 40, (240, 290), (300, 268), head=45, foot=0))
def puxada(pega_w=26, fechada=False):
    f = sentado((58, 80), torso=100, hip=(90, 58), head=96)
    top = (f.hand[0], f.hand[1]+42)
    p = pega(f.hand, pega_w) if not fechada else pega(f.hand, 7, 90)
    return assento(f.hip) + linha(P(f.knee, 90, 9), P(f.knee, 90, 9), 6, 'sup') + chao() + cabo(f.hand, top) + f.prims() + p
E['puxada-frente'] = lambda: puxada()
E['puxada-pegada-fechada'] = lambda: puxada(fechada=True)
E['puxada-bracos-esticados'] = lambda: (lambda f: chao() + cabo(f.hand, (f.hand[0]+30, f.hand[1]+80)) + f.prims() + pega(f.hand, 14, 75))(de_pe(arm=(320, 320), torso=72, leg=(282, 262), hip=(92, 78)))
def remada_cabo(maquina=False, um=False):
    f = Fig((70, 40), 92, (230, 5), (2, 352), farm=(350, 350) if um else None, foot=80)
    pul = (f.hand[0]+70, f.hand[1])
    if maquina:
        f = Fig((80, 58), 92, (230, 5), (0, 270))
        return assento(f.hip) + linha(P(f.sho, -20, 22), P(f.sho, -40, 6), 4, 'sup') + linha((f.sho[0]+20, f.sho[1]), (f.sho[0]+20, -999), 2.4, 'sup') + chao() + f.prims() + pega(f.hand, 9, 90)
    o = linha((f.hip[0]-20, f.hip[1]-R['hip']-3), (f.toe[0]+6, f.hip[1]-R['hip']-3), 3.4) + linha((f.hip[0], f.hip[1]-R['hip']-3), (f.hip[0], -999), 2) + chao() + roldana(pul) + cabo(f.hand, pul)[:1] + f.prims()
    return o + (pega(f.hand, 7, 90) if not um else pega(f.hand, 4, 90))
E['remada-sentada-cabo'] = lambda: remada_cabo()
E['remada-unilateral-cabo'] = lambda: remada_cabo(um=True)
E['remada-maquina'] = lambda: remada_cabo(maquina=True)
E['pulldown-maquina'] = lambda: (lambda f: assento(f.hip) + chao() + linha(f.hand, (f.hand[0]+40, f.hand[1]+20), 3, 'sup') + f.prims() + pega(f.hand, 9, 90))(sentado((58, 80), torso=100, head=96))
def elevacao(assist=False, sup=False):
    f, barra_p = pendurado(leg=(268, 230) if not assist else (270, 200), fleg=(262, 220) if not assist else None)
    f = Fig((100, 40), 90, (60, 112), (268, 230) if not assist else (270, 195), fleg=(262, 220) if not assist else None, foot=300)
    bp = P(f.hand, 90, 4)
    o = [('circle', bp, 4.5, 'eq')] + linha((bp[0]-40, bp[1]), (bp[0]+40, bp[1]), 1.6) + f.prims()
    if assist: o = linha((f.knee[0]-8, f.ank[1]-6), (f.ank[0]+4, f.ank[1]-6), 4, 'sup') + linha((f.knee[0]-2, f.ank[1]-6), (f.knee[0]-2, -999), 2) + o + chao()
    return o
E['elevacoes'] = lambda: elevacao()
E['elevacoes-supinadas'] = lambda: (lambda f: (lambda bp: [('circle', bp, 4.5, 'eq')] + linha((bp[0]-40, bp[1]), (bp[0]+40, bp[1]), 1.6) + f.prims())(P(f.hand, 90, 4)))(Fig((100, 40), 92, (70, 100), (268, 230), fleg=(262, 220), foot=300))
E['elevacoes-assistidas'] = lambda: elevacao(assist=True)
E['remada-invertida'] = lambda: (lambda f: chao() + [('circle', P(f.hand, 90, 4), 4.5, 'eq')] + linha(P(f.hand, 90, 4), (P(f.hand, 90, 4)[0], -999), 1.6) + f.prims())(Fig((70, 32), 18, (100, 82), (196, 198), foot=80, head=18))
E['hiperextensoes'] = lambda: (lambda f: chao() + linha(P(f.hip, -60, 6), P(f.hip, 215, 30), 6, 'sup') + linha(P(f.hip, 215, 30), (P(f.hip, 215, 30)[0], -999), 2.2) + f.prims())(Fig((95, 60), 35, (300, 70), (215, 215), foot=300, head=38))
E['superman'] = lambda: (lambda f: chao() + f.prims())(Fig((90, 26), 10, (24, 22), (192, 192), foot=192, head=24))

# ================= PERNAS =================
E['agachamento'] = lambda: (lambda f, b: chao() + f.prims() + barra(b))(*(lambda f: (setattr(f, 'hand', P(f.sho, 155, 9)) or setattr(f, 'fhand', f.hand) or setattr(f, 'felb', f.elb) or f, P(f.sho, 155, 9)))(agach((200, 75))))
def com_barra_costas(f):
    b = P(f.sho, f.torso+100, 9); f.hand = b; f.fhand = b; f.felb = f.elb
    return f, b
def frontal():
    f = agach((15, 170), torso=78, head=82)
    b = P(f.sho, -10, 12); f.hand = b; f.fhand = b
    return chao() + f.prims() + barra(b)
E['agachamento-frontal'] = frontal
E['agachamento-smith'] = lambda: (lambda fb: trilhos(fb[1][0]-18, fb[1][0]+18) + chao() + fb[0].prims() + barra(fb[1]))(com_barra_costas(agach((200, 75), torso=70, hip=(80, 72))))
E['good-morning'] = lambda: (lambda fb: chao() + fb[0].prims() + barra(fb[1]))(com_barra_costas(hinge(arm=(200, 75), torso=18, hip=(88, 76), leg=(280, 266))))
E['peso-morto-romeno'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(hinge(torso=28))
E['peso-morto-pernas-rigidas'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(hinge(torso=14, leg=(280, 272), hip=(88, 76)))
E['peso-morto-romeno-halteres'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0))(hinge(torso=28))
E['peso-morto-barra-hexagonal'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(Fig((82, 62), 55, (271, 271), (325, 250), head=62))
def hip_thrust(maq=False):
    f = Fig((100, 50), 172, (330, 290), (2, 272), head=176)
    o = linha((f.sho[0]-14, f.sho[1]-R['sho']-3), (f.sho[0]+8, f.sho[1]-R['sho']-3), 4) + linha((f.sho[0]-4, f.sho[1]-R['sho']-3), (f.sho[0]-4, -999), 2) + chao() + f.prims()
    return o + (barra(P(f.hip, 90, 12)) if not maq else linha(P(f.hip, 135, 12), P(f.hip, 45, 12), 4, 'eq'))
E['hip-thrust'] = lambda: hip_thrust()
E['hip-thrust-maquina'] = lambda: hip_thrust(maq=True)
E['ponte-gluteos'] = lambda: (lambda f: chao() + f.prims())(Fig((100, 44), 198, (345, 0), (5, 280), head=190))
E['lunges-barra'] = lambda: (lambda fb: chao() + fb[0].prims() + barra(fb[1]))(com_barra_costas(lunge(arm=(200, 75))))
E['lunges-halteres'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0))(lunge())
E['lunges-a-andar'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0) + seta((f.hip[0]-10, f.headc[1]+18), (f.hip[0]+34, f.headc[1]+18)))(lunge())
E['lunge-reverso'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0) + seta((f.hip[0]+20, f.headc[1]+18), (f.hip[0]-24, f.headc[1]+18)))(lunge())
def bulgaro():
    f = Fig((100, 64), 88, (270, 270), (320, 266), fleg=(240, 170), foot=0, ffoot=200)
    return chao() + banco(f.ftoe[0]-34, f.ftoe[0]+10, f.ftoe[1]-4) + f.prims() + haltere_lado(f.hand, 0)
E['agachamento-bulgaro'] = bulgaro
E['agachamento-goblet'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(P(f.hand, 0, 2), 90))(agach((290, 100), torso=72, head=80))
E['agachamento-sumo-haltere'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(P(f.hand, 270, 6), 90))(Fig((96, 64), 84, (272, 272), (322, 262), fleg=(262, 290), head=88))
def step_up():
    f = Fig((100, 80), 90, (272, 272), (335, 268), fleg=(272, 268), foot=0)
    return chao() + caixa(f.ank[0]-16, f.ank[0]+26, f.ank[1]-5) + f.prims() + haltere_lado(f.hand, 0)
E['step-up-halteres'] = step_up
def leg_press(gemeos=False):
    f = Fig((60, 40), 140, (330, 0), (45, -35) if not gemeos else (40, 40), head=130, foot=60 if not gemeos else 100)
    plate_c = P(f.ank, 45, 8)
    return encosto(f.hip, 140, 64, lado=90, perna=False) + linha((f.hip[0], f.hip[1]-R['hip']-4), (f.hip[0], -999), 2.4) + chao() + f.prims() + [('cap', P(plate_c, 135, 22), 3, P(plate_c, -45, 22), 3, 'eq')] + linha(plate_c, P(plate_c, 225, 40), 1.6)
E['leg-press'] = lambda: leg_press()
E['gemeos-leg-press'] = lambda: leg_press(True)
def hack(pend=False):
    f = agach((240, 95), torso=72, hip=(80, 72), head=76)
    return chao() + encosto(f.hip, 72, 62, lado=90, perna=False) + f.prims() + linha(P(f.sho, 90, 9), P(f.sho, 162, 12), 4.5, 'eq')
E['hack-squat'] = lambda: hack()
E['agachamento-pendular'] = lambda: (lambda f: chao() + encosto(f.hip, 80, 62, lado=90, perna=False) + f.prims() + linha(P(f.sho, 90, 9), P(f.sho, 170, 12), 4.5, 'eq'))(agach((240, 95), torso=80, hip=(84, 72), head=82))
def ext_pernas(curl=False):
    f = sentado((300, 330), torso=98, hip=(80, 58), leg=(0, -15) if not curl else (0, 255), head=98)
    return assento(f.hip) + encosto(f.hip, 98, 56, lado=90, perna=False) + chao() + f.prims() + [('circle', P(f.ank, 90 if not curl else 0, 7), 6, 'eq')]
E['leg-extension'] = lambda: ext_pernas()
E['leg-curl-sentado'] = lambda: ext_pernas(curl=True)
E['leg-curl'] = lambda: (lambda f: banco(f.sho[0]-6, f.knee[0]+6, f.hip[1]-R['hip']-3) + chao() + f.prims() + [('circle', P(f.ank, 0, 7), 6, 'eq')])(Fig((90, 50), 180, (275, 350), (0, 80), head=180, foot=90))
def gemeos(**kw):
    f = de_pe(arm=(285, 60), foot=-25, hip=(100, 88), leg=(272, 268))
    o = chao() + linha((f.ank[0]-6, f.toe[1]-4), (f.toe[0]+10, f.toe[1]-4), 4) + f.prims()
    return o + linha(P(f.sho, 90, 10), P(f.sho, 0, 14), 4.5, 'eq')
E['gemeos-maquina'] = gemeos
E['gemeos-peso-corpo'] = lambda: (lambda f: chao() + caixa(f.ank[0]-6, f.toe[0]+12, f.toe[1]-4) + f.prims())(de_pe(arm=(272, 272), foot=-25, hip=(100, 88)))
E['gemeos-sentado'] = lambda: (lambda f: assento(f.hip) + chao() + linha((f.toe[0]-14, f.toe[1]-4), (f.toe[0]+8, f.toe[1]-4), 4) + f.prims() + linha(P(f.knee, 90, 8), P(f.knee, 90, 8), 7, 'eq'))(Fig((80, 50), 92, (300, 0), (0, 270), foot=-20))
def maq_abd(abre=True):
    f = FigFront((100, 54), (250, 290), leg=(320 if abre else 300, 270), seated=True)
    o = linha((70, 54-R['hip']-3), (130, 54-R['hip']-3), 3.4) + linha((100, 54-R['hip']-3), (100, -999), 2.4) + chao() + f.prims()
    pads = [('cap', P(f.kneeR, 0 if abre else 180, 7), 3, P(P(f.kneeR, 0 if abre else 180, 7), 270, 16), 3, 'eq'), ('cap', P(f.kneeL, 180 if abre else 0, 7), 3, P(P(f.kneeL, 180 if abre else 0, 7), 270, 16), 3, 'eq')]
    ar = seta((f.kneeR[0]+16, f.kneeR[1]+12), (f.kneeR[0]+30, f.kneeR[1]+12), 'sup') if abre else seta((f.kneeR[0]+28, f.kneeR[1]+12), (f.kneeR[0]+14, f.kneeR[1]+12), 'sup')
    return o + pads + ar
E['abducao-maquina'] = lambda: maq_abd(True)
E['aducao-maquina'] = lambda: maq_abd(False)
E['pull-through-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]-70, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]-70, f.toe[1]+2))[:1] + f.prims() + corda_pega(P(f.hand, 90, 6)))(hinge(arm=(255, 255), torso=36, leg=(280, 262)))
E['coice-cabo'] = lambda: (lambda f: chao() + linha((f.hand[0]+4, f.hand[1]), (f.hand[0]+4, -999), 2.4) + roldana((f.ank[0]-30, f.toe[1]-8)) + cabo(f.ank, (f.ank[0]-30, f.ank[1]-8))[:1] + f.prims())(Fig((100, 74), 70, (330, 330), (215, 230), fleg=(272, 268), foot=270, ffoot=0))
E['kettlebell-swing'] = lambda: (lambda f: chao() + f.prims() + kettlebell(P(f.hand, 270, 4)))(de_pe(arm=(-5, -5), torso=82, leg=(282, 262), hip=(96, 78)))
E['agachamento-peso-corpo'] = lambda: chao() + agach((5, 5), torso=62).prims()
E['agachamento-pistol'] = lambda: chao() + Fig((86, 48), 55, (5, 5), (-12, 240), fleg=(10, 6), head=62, foot=0, ffoot=70).prims()
E['nordic-curl'] = lambda: (lambda f: chao() + [('circle', P(f.ank, 90, 9), 6, 'eq')] + f.prims())(Fig((86, 48), 60, (300, 300), (250, 180), head=60, foot=180))
E['saltos-caixa'] = lambda: (lambda f: chao() + caixa(f.ank[0]-24, f.ank[0]+30, f.toe[1]-4) + f.prims() + seta((f.toe[0]-60, f.toe[1]-2), (f.toe[0]-34, f.toe[1]+22), 'sup'))(Fig((96, 96), 62, (210, 230), (-6, 250), head=70))
E['cadeira-parede'] = lambda: (lambda f: linha((f.hip[0]-R['hip']-4, -999), (f.hip[0]-R['hip']-4, f.headc[1]+14), 3) + chao() + f.prims())(Fig((90, 42), 90, (270, 270), (0, 270)))
E['saltar-corda'] = lambda: (lambda f: arco((f.hip[0], f.hip[1]+10), 42, 88, -90, 270, 1.2) + chao() + f.prims() + pega(f.hand, 3, 90))(de_pe(arm=(282, 330), foot=-20, hip=(100, 88)))

# ================= OMBROS =================
E['press-militar'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(de_pe(arm=(88, 92), head=96))
E['push-press'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand) + seta((f.hand[0]+26, f.hand[1]-14), (f.hand[0]+26, f.hand[1]+12)))(Fig((100, 70), 90, (40, 120), (300, 250), foot=0))
E['press-landmine'] = lambda: (lambda f: chao() + linha(f.hand, (f.hand[0]-110, f.toe[1]-2), 2.6, 'eq') + f.prims() + barra(P(f.hand, 30, 10), 12))(Fig((100, 76), 82, (40, 50), (290, 268), fleg=(250, 276)))
E['remada-alta'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand))(de_pe(arm=(25, 250)))
def press_sentado(arm, eq, maquina=False, smith=False):
    f = sentado(arm, torso=92, hip=(88, 58))
    o = assento(f.hip) + encosto(f.hip, 92, 58, lado=90, perna=False) + chao() + f.prims()
    if smith: o = trilhos(f.hand[0]-18, f.hand[0]+18) + o
    return o + eq(f)
E['press-ombros-halteres'] = lambda: press_sentado((80, 95), lambda f: haltere_lado(f.hand, 0))
E['press-arnold'] = lambda: press_sentado((15, 95), lambda f: haltere_lado(f.hand, 0))
E['press-ombros-maquina'] = lambda: press_sentado((80, 95), lambda f: pega(f.hand, 8, 90) + linha(f.hand, (f.hand[0]-40, f.hand[1]+10), 2.4, 'sup'))
E['press-militar-smith'] = lambda: press_sentado((86, 94), lambda f: barra(f.hand), smith=True)
def lateral(cabo_=False, maquina=False):
    f = FigFront((100, 80), (0, 5) if not cabo_ else (5, 10), larm=(265, 270) if cabo_ else None)
    o = chao() + f.prims()
    if maquina:
        f = FigFront((100, 58), (0, 270), leg=(300, 270), seated=True)
        return linha((76, 58-R['hip']-3), (124, 58-R['hip']-3), 3.4) + linha((100, 58-R['hip']-3), (100, -999), 2.4) + chao() + f.prims() + [('cap', P(f.elbR, 90, 7), 3.6, P(P(f.elbR, 90, 7), 180, 12), 3.6, 'eq'), ('cap', P(f.elbL, 90, 7), 3.6, P(P(f.elbL, 90, 7), 0, 12), 3.6, 'eq')]
    if cabo_:
        pul = (f.handL[0]+4, 0)
        ft = min(f.ankR[1], f.ankL[1]) - 2
        return chao() + roldana((f.handL[0]-6, ft)) + cabo(f.handR, (f.handL[0]-6, ft))[:1] + f.prims() + pega(f.handR, 4, 90)
    return o + haltere_lado(f.handR, 90) + haltere_lado(f.handL, 90)
E['elevacoes-laterais'] = lambda: lateral()
E['elevacoes-laterais-cabo'] = lambda: lateral(cabo_=True)
E['elevacoes-laterais-maquina'] = lambda: lateral(maquina=True)
E['elevacoes-frontais'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0) + haltere_lado(f.fhand, 0))(de_pe(arm=(2, 2), farm=(272, 272)))
E['elevacoes-frontais-disco'] = lambda: (lambda f: chao() + f.prims() + disco(f.hand))(de_pe(arm=(8, 8), farm=(8, 8)))
E['elevacoes-posteriores'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 90) + seta((f.hand[0]+14, f.hand[1]+2), (f.hand[0]+14, f.hand[1]+24)))(hinge(arm=(272, 272), torso=12, hip=(86, 72), leg=(285, 264)))
E['elevacoes-posteriores-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]+120, f.hand[1])) + cabo(f.hand, (f.hand[0]+120, f.hand[1]))[:1] + f.prims() + pega(f.hand, 4, 90))(de_pe(arm=(182, 182), farm=(270, 270)))
E['peck-deck-invertido'] = lambda: (lambda f: assento(f.hip) + linha(P(f.sho, -10, 16), P(P(f.sho, -10, 16), 270, 40), 4, 'sup') + chao() + f.prims() + pega(f.hand, 8, 90))(sentado((2, 2), torso=88, hip=(84, 58)))
E['face-pull'] = lambda: (lambda f: chao() + roldana((f.hand[0]+110, f.hand[1])) + cabo(corda_pega(f.hand)[0][1], (f.hand[0]+110, f.hand[1]))[:1] + f.prims() + corda_pega(P(f.hand, 90, 6)))(de_pe(arm=(175, 55), torso=92))
E['flexoes-pike'] = lambda: chao() + Fig((90, 78), 302, (268, 268), (242, 244), head=290, foot=330).prims()
E['pino-parede'] = lambda: (lambda f: linha((f.hip[0]+R['hip']+6, -999), (f.hip[0]+R['hip']+6, f.toe[1]+4), 3) + chao() + f.prims())(Fig((100, 118), 270, (268, 272), (90, 90), head=270, foot=0))

# ================= BÍCEPS =================
def curl(arm=(268, 45), eq=None, **kw):
    f = de_pe(arm=arm, **kw)
    return chao() + f.prims() + (eq(f) if eq else barra(f.hand))
E['curl-barra'] = lambda: curl()
E['curl-barra-ez'] = lambda: curl(arm=(268, 60))
E['curl-invertido'] = lambda: curl(arm=(268, 5))
E['curl-halteres'] = lambda: curl(arm=(266, 40), farm=(268, 272), eq=lambda f: haltere(f.hand) + haltere(f.fhand))
E['curl-martelo'] = lambda: curl(arm=(266, 50), farm=(268, 272), eq=lambda f: haltere_lado(f.hand, 140) + haltere_lado(f.fhand, 0))
E['curl-zottman'] = lambda: curl(arm=(266, 50), farm=(268, 272), eq=lambda f: haltere(f.hand) + haltere_lado(f.fhand, 0) + arco(f.hand, 14, 14, 120, 330, 1.2, 'sup'))
E['curl-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]+48, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]+48, f.toe[1]+2))[:1] + f.prims() + pega(f.hand, 7, 90))(de_pe(arm=(268, 40)))
E['curl-martelo-corda'] = lambda: (lambda f: chao() + roldana((f.hand[0]+48, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]+48, f.toe[1]+2))[:1] + f.prims() + corda_pega(P(f.hand, 90, 6)))(de_pe(arm=(268, 55)))
E['curl-bayesian'] = lambda: (lambda f: chao() + roldana((f.hand[0]-75, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]-75, f.toe[1]+2))[:1] + f.prims() + pega(f.hand, 4, 90))(Fig((100, 80), 88, (245, 20), (290, 268), fleg=(255, 275)))
def scott(maq=False):
    f = Fig((76, 56), 82, (320, 70), (0, 270))
    o = assento(f.hip) + linha(P(f.elb, 230, 9), P(P(f.elb, 230, 9), 140, 26), 5) + linha(P(f.elb, 230, 9), P(f.elb, 270, 40), 2.4) + chao() + f.prims()
    return o + (barra(f.hand) if not maq else pega(f.hand, 8, 90) + linha(f.hand, P(f.elb, 270, 8), 2, 'sup'))
E['curl-scott'] = lambda: scott()
E['curl-scott-maquina'] = lambda: scott(True)
E['curl-inclinado'] = lambda: (lambda f: encosto(f.hip, 118, 62, lado=-90) + linha((f.hip[0]-4, f.hip[1]-R['hip']-3), (f.hip[0]+20, f.hip[1]-R['hip']-3), 3.4) + chao() + f.prims() + haltere(f.hand))(Fig((86, 58), 118, (262, 30), (10, 270), head=110))
E['curl-concentrado'] = lambda: (lambda f: assento(f.hip, x_off=-6) + chao() + f.prims() + haltere(f.hand))(Fig((80, 56), 48, (292, 70), (5, 272), head=55))
E['curl-spider'] = lambda: (lambda f: chao() + encosto(f.hip, 42, 64, lado=-90) + f.prims() + barra(f.hand, 12))(Fig((70, 50), 42, (270, 20), (300, 268), head=45))

# ================= TRÍCEPS =================
E['supino-fechado'] = lambda: supino(0, barra, arm=(200, 80))
E['extensao-francesa'] = lambda: supino(0, barra, arm=(110, 190))
E['extensao-francesa-halteres'] = lambda: supino(0, lambda h: haltere_lado(h, 90), arm=(110, 195))
E['extensao-haltere-cabeca'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(P(f.hand, 270, 2), 90))(de_pe(arm=(100, 238), torso=90))
E['kickback-haltere'] = lambda: (lambda f: chao() + banco(f.fknee[0]-14, f.fhand[0]+14, f.fknee[1]-R['knee']-3) + f.prims() + haltere_lado(f.hand, 90))(Fig((70, 62), 6, (192, 184), (285, 268), farm=(270, 270), fleg=(275, 182), head=14))
def pushdown(eq=lambda f: pega(f.hand, 9, 0), um=False):
    f = de_pe(arm=(272, 295), farm=(275, 275) if um else None, torso=84)
    top = (f.hand[0]+16, f.headc[1]+16)
    return chao() + roldana(top) + cabo(f.hand, top)[:1] + f.prims() + eq(f)
E['triceps-polia'] = lambda: pushdown()
E['triceps-corda'] = lambda: pushdown(lambda f: corda_pega(P(f.hand, 90, 6)))
E['triceps-unilateral-polia'] = lambda: pushdown(lambda f: pega(f.hand, 4, 90), um=True)
E['extensao-cabo-cabeca'] = lambda: (lambda f: chao() + roldana((f.hand[0]-110, f.hand[1]-6)) + cabo(f.hand, (f.hand[0]-110, f.hand[1]-6))[:1] + f.prims() + corda_pega(P(f.hand, 90, 6)))(Fig((100, 78), 70, (90, 20), (290, 268), fleg=(255, 275), head=78))
E['fundos-maquina'] = lambda: (lambda f: assento(f.hip) + encosto(f.hip, 92, 54, lado=90, perna=False) + chao() + f.prims() + pega(f.hand, 8, 0))(sentado((262, 285), torso=92))
E['fundos-banco'] = lambda: (lambda f: banco(f.hand[0]-30, f.hand[0]+10, f.hand[1]-2) + chao() + f.prims())(Fig((92, 44), 96, (250, 268), (2, 300), foot=80))

# ================= CORE =================
E['abdominais'] = lambda: chao() + Fig((100, 30), 150, (40, 215), (48, 292), head=150).prims()
E['abdominais-bicicleta'] = lambda: chao() + Fig((100, 30), 148, (40, 215), (62, 0), fleg=(15, 12), head=150, foot=0).prims()
E['abdominais-declinado'] = lambda: (lambda f: linha(P(f.hip, 200, 40), P(f.hip, 20, 36), 4) + linha(P(f.hip, 200, 30), (P(f.hip, 200, 30)[0], -999), 2) + chao() + f.prims() + [('circle', P(f.ank, 30, 7), 5.5, 'sup')])(Fig((100, 46), 118, (40, 215), (24, 300), head=118, foot=20))
E['elevacao-pernas'] = lambda: chao() + Fig((100, 30), 180, (0, 0), (70, 70), head=180, foot=160).prims()
E['elevacao-pernas-suspenso'] = lambda: (lambda f: (lambda bp: [('circle', bp, 4.5, 'eq')] + linha((bp[0]-40, bp[1]), (bp[0]+40, bp[1]), 1.6) + f.prims())(P(f.hand, 90, 4)))(Fig((100, 40), 95, (88, 92), (2, 2), foot=70))
E['elevacao-joelhos-suspenso'] = lambda: (lambda f: (lambda bp: [('circle', bp, 4.5, 'eq')] + linha((bp[0]-40, bp[1]), (bp[0]+40, bp[1]), 1.6) + f.prims())(P(f.hand, 90, 4)))(Fig((100, 40), 92, (88, 92), (25, 272), foot=330))
E['v-ups'] = lambda: chao() + Fig((100, 28), 135, (48, 48), (45, 45), head=135, foot=70).prims()
E['russian-twist'] = lambda: (lambda f: chao() + f.prims() + disco(f.hand, 9) + arco((f.sho[0]+6, f.sho[1]-16), 26, 10, 200, 340, 1.2, 'sup'))(Fig((100, 30), 120, (330, 20), (25, 335), head=118, foot=0))
E['dead-bug'] = lambda: chao() + Fig((100, 28), 180, (90, 90), (8, 4), fleg=(90, 0), farm=(150, 150), head=180, foot=90, ffoot=0).prims()
E['burpees'] = lambda: (lambda f: chao() + f.prims() + seta((f.toe[0]+28, f.toe[1]-2), (f.toe[0]+28, f.toe[1]+24), 'sup'))(Fig((100, 92), 90, (60, 75), (272, 268), foot=-30))
E['prancha'] = lambda: chao() + Fig((80, 30), 3, (268, 0), (182, 184), foot=268).prims()
E['prancha-lateral'] = lambda: chao() + Fig((80, 36), 16, (268, 0), (194, 196), farm=(90, 90), foot=270).prims()
E['hollow-hold'] = lambda: chao() + Fig((100, 26), 168, (170, 172), (12, 10), head=168, foot=10).prims()
E['l-sit'] = lambda: (lambda f: chao() + f.prims() + linha((f.hand[0]-8, f.hand[1]-4), (f.hand[0]+8, f.hand[1]-4), 3, 'eq'))(Fig((100, 60), 92, (272, 272), (0, 0), foot=70))
E['mountain-climbers'] = lambda: chao() + Fig((70, 42), 12, (268, 268), (330, 222), fleg=(190, 190), foot=262, ffoot=262).prims()
E['roda-abdominal'] = lambda: (lambda f: chao() + f.prims() + [('ring', P(f.hand, 270, 3), 8, 'eq'), ('circle', P(f.hand, 270, 3), 2.6, 'eq')])(Fig((70, 46), 15, (335, 335), (250, 180), head=18, foot=180))
E['crunch-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]+10, f.headc[1]+70)) + cabo(f.hand, (f.hand[0]+10, f.headc[1]+70))[:1] + f.prims() + corda_pega(P(f.hand, 90, 6)))(Fig((80, 46), 20, (60, 160), (270, 180), head=330, foot=180))
E['pallof-press'] = lambda: (lambda f: chao() + roldana((f.hand[0]-100, f.hand[1])) + cabo(f.hand, (f.hand[0]-100, f.hand[1]))[:1] + f.prims() + pega(f.hand, 4, 90) + seta((f.hand[0]+10, f.hand[1]+14), (f.hand[0]+30, f.hand[1]+14), 'sup'))(de_pe(arm=(0, 0), leg=(282, 262), fleg=(260, 278)))
E['woodchopper-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]-110, f.headc[1]+40)) + cabo(f.hand, (f.hand[0]-110, f.headc[1]+40))[:1] + f.prims() + pega(f.hand, 4, 90))(Fig((100, 76), 85, (320, 320), (290, 265), fleg=(255, 278)))
E['crunch-maquina'] = lambda: (lambda f: assento(f.hip) + chao() + f.prims() + linha(P(f.sho, -30, 14), P(P(f.sho, -30, 14), 250, 20), 4.5, 'eq'))(Fig((80, 58), 68, (310, 95), (0, 270), head=58))
E['farmers-walk'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0) + seta((f.headc[0]+18, f.headc[1]-4), (f.headc[0]+44, f.headc[1]-4), 'sup'))(de_pe(arm=(272, 272), leg=(285, 265), fleg=(255, 275), hip=(100, 78)))

# ================= ACRESCENTADOS (v0.3) =================
# Peito
E['fly-polia-media'] = lambda: (lambda f: chao() + roldana((f.hand[0]-80, f.hand[1])) + cabo(f.hand, (f.hand[0]-80, f.hand[1]))[:1] + f.prims() + pega(f.hand, 4, 90))(de_pe(arm=(355, 15), torso=86, leg=(285, 262), fleg=(255, 275)))
E['flexoes-joelhos'] = lambda: chao() + Fig((72, 40), 25, (268, 268), (240, 180), foot=180).prims()
# Costas
E['remada-t-apoiada'] = lambda: (lambda f: chao() + encosto(f.hip, 40, 66, lado=-90, perna=True) + linha(f.hand, (f.hand[0]+70, f.toe[1]-2), 2.6, 'eq') + f.prims() + barra(P(f.hand, 200, 10), 12))(Fig((70, 50), 40, (240, 290), (300, 268), head=45, foot=0))
E['remada-seal'] = lambda: (lambda f: banco(f.hip[0]-30, f.sho[0]+16, f.hip[1]-R['hip']-3) + chao() + f.prims() + barra(f.hand))(Fig((60, 70), 0, (270, 270), (180, 180), head=0, foot=270))
E['puxada-unilateral-cabo'] = lambda: (lambda f: assento(f.hip) + chao() + cabo(f.hand, (f.hand[0], f.hand[1]+42)) + f.prims() + pega(f.hand, 4, 90))(sentado((58, 80), farm=(270, 300), torso=100, hip=(90, 58), head=96))
E['encolhimentos-smith'] = lambda: (lambda f: trilhos(f.hand[0]-18, f.hand[0]+18) + chao() + f.prims() + barra(f.hand) + seta((f.sho[0]+24, f.sho[1]-6), (f.sho[0]+24, f.sho[1]+10)))(de_pe(arm=(276, 276)))
E['peso-morto-halteres'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.hand, 0))(Fig((80, 62), 42, (272, 270), (325, 250), head=52))
# Pernas
E['leg-curl-em-pe'] = lambda: (lambda f: chao() + linha((f.hip[0]+18, f.hip[1]+10), (f.hip[0]+18, -999), 2.4) + linha((f.hip[0]+12, f.hip[1]+10), (f.hip[0]+24, f.hip[1]+10), 4) + f.prims() + [('circle', P(f.fank, 0, 7), 6, 'eq')])(Fig((100, 80), 90, (330, 30), (272, 268), fleg=(268, 150), foot=0, ffoot=230))
E['belt-squat'] = lambda: (lambda f: chao() + caixa(f.ank[0]-40, f.ank[0]+40, f.toe[1]-4) + linha(f.hip, (f.hip[0], f.toe[1]+2), 1.4, 'eq') + f.prims() + disco((f.hip[0], f.toe[1]-10), 9))(Fig((86, 76), 62, (330, 330), (-6, 250), head=70))
E['hip-thrust-smith'] = lambda: (lambda o: trilhos(88, 116) + o)(E['hip-thrust']())
E['abducao-cabo'] = lambda: (lambda f: chao() + roldana((f.ankL[0]-30, min(f.ankR[1], f.ankL[1]))) + cabo(f.ankR, (f.ankL[0]-30, min(f.ankR[1], f.ankL[1])))[:1] + f.prims())(FigFront((100, 80), (270, 270), leg=(300, 300), lleg=(268, 270)))
E['coice-gluteo-maquina'] = lambda: (lambda f: chao() + linha((f.hand[0]+4, f.hand[1]), (f.hand[0]+4, -999), 2.4) + linha(P(f.hip, 280, 4), P(f.hip, 280, 4), 7, 'sup') + f.prims() + [('circle', P(f.ank, 90, 7), 6, 'eq')])(Fig((100, 74), 20, (290, 290), (205, 200), fleg=(272, 268), foot=270, ffoot=0, head=20))
E['agachamento-sissy'] = lambda: chao() + Fig((86, 64), 112, (5, 5), (330, 232), head=100, foot=0).prims()
E['gemeos-smith'] = lambda: (lambda fb: trilhos(fb[1][0]-18, fb[1][0]+18) + chao() + caixa(fb[0].ank[0]-6, fb[0].toe[0]+12, fb[0].toe[1]-4) + fb[0].prims() + barra(fb[1]))(com_barra_costas(de_pe(arm=(200, 75), foot=-25, hip=(100, 88))))
# Ombros
E['elevacoes-frontais-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]-80, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]-80, f.toe[1]+2))[:1] + f.prims() + pega(f.hand, 4, 90))(de_pe(arm=(2, 2), farm=(272, 272)))
E['remada-alta-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]+10, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]+10, f.toe[1]+2))[:1] + f.prims() + pega(f.hand, 9, 0))(de_pe(arm=(25, 250)))
E['press-ombros-barra-sentado'] = lambda: press_sentado((88, 92), lambda f: barra(f.hand))
E['y-raise'] = lambda: (lambda f: chao() + f.prims() + haltere_lado(f.handR, 50) + haltere_lado(f.handL, 130))(FigFront((100, 80), (55, 55)))
# Bíceps e antebraço
E['curl-scott-haltere'] = lambda: (lambda f: assento(f.hip) + linha(P(f.elb, 230, 9), P(P(f.elb, 230, 9), 140, 26), 5) + linha(P(f.elb, 230, 9), P(f.elb, 270, 40), 2.4) + chao() + f.prims() + haltere_lado(f.hand, 0))(Fig((76, 56), 82, (320, 70), (0, 270)))
E['curl-polia-alta'] = lambda: (lambda f: chao() + roldana((f.handR[0]+26, f.handR[1]+4)) + roldana((f.handL[0]-26, f.handL[1]+4)) + cabo(f.handR, (f.handR[0]+26, f.handR[1]+4))[:1] + cabo(f.handL, (f.handL[0]-26, f.handL[1]+4))[:1] + f.prims() + pega(f.handR, 4, 90) + pega(f.handL, 4, 90))(FigFront((100, 80), (5, 120)))
E['curl-pulso'] = lambda: (lambda f: assento(f.hip) + chao() + f.prims() + barra(P(f.hand, 90, 2), 10) + arco(f.hand, 12, 12, 30, 120, 1.2, 'sup'))(Fig((70, 56), 82, (300, 2), (0, 270), foot=0))
E['extensao-pulso'] = lambda: (lambda f: assento(f.hip) + chao() + f.prims() + barra(P(f.hand, 270, 2), 10) + arco(f.hand, 12, 12, 240, 330, 1.2, 'sup'))(Fig((70, 56), 82, (300, 2), (0, 270), foot=0))
# Tríceps
E['kickback-cabo'] = lambda: (lambda f: chao() + roldana((f.hand[0]+60, f.toe[1]+2)) + cabo(f.hand, (f.hand[0]+60, f.toe[1]+2))[:1] + f.prims() + pega(f.hand, 4, 90))(hinge(arm=(192, 184), farm=(275, 275), torso=20, hip=(90, 74)))
E['extensao-triceps-maquina'] = lambda: (lambda f: assento(f.hip) + linha(P(f.elb, 230, 9), P(P(f.elb, 230, 9), 140, 26), 5) + linha(P(f.elb, 230, 9), P(f.elb, 270, 40), 2.4) + chao() + f.prims() + pega(f.hand, 8, 90))(Fig((76, 56), 82, (320, 300), (0, 270)))
# Core
E['abdominais-inversos'] = lambda: chao() + Fig((100, 30), 180, (0, 0), (110, 20), head=180, foot=90).prims()
E['sit-ups'] = lambda: chao() + Fig((100, 30), 112, (40, 215), (48, 292), head=110).prims()
E['toes-to-bar'] = lambda: (lambda f: (lambda bp: [('circle', bp, 4.5, 'eq')] + linha((bp[0]-40, bp[1]), (bp[0]+40, bp[1]), 1.6) + f.prims())(P(f.hand, 90, 4)))(Fig((100, 40), 100, (82, 92), (45, 45), foot=90))
E['cadeira-romana'] = lambda: (lambda f: linha((f.hip[0]-R['hip']-4, f.hip[1]-40), (f.hip[0]-R['hip']-4, f.headc[1]+6), 3) + linha((f.elb[0]-14, f.elb[1]-6), (f.elb[0]+18, f.elb[1]-6), 4) + linha((f.elb[0]+14, f.elb[1]-6), (f.elb[0]+14, -999), 2) + chao() + f.prims())(Fig((100, 60), 90, (270, 0), (25, 272), foot=330))
# Cardio (registados em tempo)
E['passadeira'] = lambda: (lambda f: linha((f.fank[0]-30, f.toe[1]-6), (f.toe[0]+40, f.toe[1]+2), 4) + linha((f.toe[0]+36, f.toe[1]+2), (f.toe[0]+36, f.headc[1]-10), 2.4) + linha((f.toe[0]+36, f.headc[1]-10), (f.toe[0]+20, f.headc[1]-12), 3, 'eq') + chao() + f.prims())(Fig((90, 84), 84, (240, 330), (300, 250), farm=(300, 40), fleg=(240, 290), foot=0, ffoot=240))
E['bicicleta'] = lambda: (lambda f: arco(P(f.ank, 0, 0), 9, 9, 0, 360, 1.2, 'sup') + linha((f.hip[0]-10, f.hip[1]-R['hip']-3), (f.hip[0]+10, f.hip[1]-R['hip']-3), 3.4) + linha((f.hip[0], f.hip[1]-R['hip']-3), (f.ank[0], f.ank[1]-14), 2.4) + linha((f.ank[0], f.ank[1]-14), (f.ank[0], -999), 2.4) + linha((f.hand[0], f.hand[1]-3), (f.ank[0]+6, f.ank[1]+4), 2.4) + chao() + f.prims() + pega(f.hand, 5, 90))(Fig((70, 70), 60, (320, 350), (330, 260), fleg=(10, 290), head=65))
E['remo-maquina'] = lambda: (lambda f: linha((f.hip[0]-40, f.hip[1]-R['hip']-3), (f.toe[0]+40, f.hip[1]-R['hip']-3), 2.4) + linha((f.toe[0]+30, f.hip[1]-R['hip']-3), (f.toe[0]+30, -999), 2.4) + arco((f.toe[0]+38, f.hip[1]+6), 10, 10, 0, 360, 1.2, 'sup') + chao() + f.prims() + pega(f.hand, 7, 90))(Fig((70, 40), 100, (330, 10), (40, 300), foot=80))
E['eliptica'] = lambda: (lambda f: linha((f.ank[0]-30, f.ank[1]-6), (f.ank[0]+30, f.ank[1]-2), 4) + linha((f.hand[0], f.hand[1]), (f.hand[0]+16, -999), 2.4, 'eq') + chao() + f.prims())(Fig((96, 84), 88, (320, 60), (290, 262), fleg=(260, 280), farm=(250, 20)))
E['escadas'] = lambda: (lambda f: caixa(f.ank[0]-16, f.ank[0]+24, f.ank[1]-5) + caixa(f.ank[0]+24, f.ank[0]+60, f.ank[1]+20) + chao() + f.prims() + seta((f.toe[0]+6, f.headc[1]-10), (f.toe[0]+30, f.headc[1]+8), 'sup'))(Fig((100, 80), 90, (240, 330), (335, 268), fleg=(272, 268), farm=(300, 40), foot=0))
# Outros
E['thruster'] = lambda: (lambda f: chao() + f.prims() + barra(f.hand) + seta((f.hand[0]+26, f.hand[1]-14), (f.hand[0]+26, f.hand[1]+12)))(agach((88, 92), torso=78, head=82))
E['power-clean'] = lambda: (lambda f: chao() + f.prims() + barra(P(f.sho, -10, 12)))(de_pe(arm=(15, 170), farm=(15, 170)))
E['empurrar-treno'] = lambda: (lambda f: chao() + linha((f.hand[0]+4, f.hand[1]), (f.hand[0]+4, f.toe[1]+6), 2.4, 'eq') + linha((f.hand[0]-4, f.toe[1]+6), (f.hand[0]+40, f.toe[1]+6), 4, 'eq') + caixa(f.hand[0]+10, f.hand[0]+38, f.toe[1]+20) + f.prims())(Fig((70, 70), 30, (0, 0), (320, 268), fleg=(220, 280), head=35, foot=0, ffoot=240))
E['cordas-batalha'] = lambda: (lambda f: chao() + f.prims() + arco((f.hand[0]+20, f.hand[1]), 18, 8, 180, 360, 1.4, 'eq') + arco((f.hand[0]+56, f.hand[1]), 18, 8, 0, 180, 1.4, 'eq'))(de_pe(arm=(320, 10), torso=80, leg=(290, 255), fleg=(260, 280), hip=(96, 74)))
