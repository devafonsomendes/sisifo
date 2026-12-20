"""Gera Sisifo/Pictogramas.xcassets a partir das poses em poses.py.

Cada exercício dá duas imagens PDF em modo template: "<id>" (o corpo) e
"<id>-equip" (o equipamento, que a app pinta com a cor de destaque).
Precisa de rsvg-convert (brew install librsvg).

Uso, a partir da raiz do repositório:
    python3 ferramentas/pictogramas/exportar.py
"""
import json, os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import poses
from figura import svg

RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..'))
ids = [e['id'] for e in json.load(open(os.path.join(RAIZ, 'Sisifo/Dados/exercicios.json')))]
falta = [i for i in ids if i not in poses.E]
if falta:
    sys.exit(f'Sem pose em poses.py: {falta}')

cat = os.path.join(RAIZ, 'Sisifo/Pictogramas.xcassets')
shutil.rmtree(cat, ignore_errors=True)
os.makedirs(cat)
json.dump({"info": {"author": "xcode", "version": 1}}, open(f'{cat}/Contents.json', 'w'), indent=2)

def papel(x):
    return x[5] if x[0] == 'cap' else x[3] if x[0] in ('circle', 'ring') else ''

trabalhos = []
for i in ids:
    prims = poses.E[i]()
    camadas = [(i, 'figura')] + ([(i + '-equip', 'equip')] if any(papel(x) == 'eq' for x in prims) else [])
    trabalhos += [(nome, svg(prims, 'mono', camada=c)) for nome, c in camadas]

def escrever(t):
    nome, codigo = t
    d = f'{cat}/{nome}.imageset'
    os.makedirs(d)
    # SOURCE_DATE_EPOCH fixo: o mesmo desenho dá sempre o mesmo PDF, e o git não vê mudanças falsas.
    subprocess.run(['rsvg-convert', '-f', 'pdf', '-o', f'{d}/{nome}.pdf'], input=codigo.encode(),
                   check=True, env={**os.environ, 'SOURCE_DATE_EPOCH': '0'})
    json.dump({"images": [{"filename": nome + '.pdf', "idiom": "universal"}],
               "info": {"author": "xcode", "version": 1},
               "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"}},
              open(d + '/Contents.json', 'w'), indent=2)

with ThreadPoolExecutor(6) as p:
    list(p.map(escrever, trabalhos))
print(f'{len(ids)} exercícios, {len(trabalhos)} imagens')
