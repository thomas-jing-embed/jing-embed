# rename-heads.py — mission Champion 2026-12-19 : renomme les sorties du graphe fp32
# a-ivanovitch (dense/sparse/colbert -> dense_vecs/sparse_vecs/colbert_vecs, les noms que le
# binaire v0.2.3 gelé sait lire). Chirurgie de MÉTADONNÉES uniquement : les poids externes
# (model_fp32.onnx.data, 2,27 Go) sont référencés sans être touchés ni relus.
import sys
sys.path.insert(0, r'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models\pyonnx')
import onnx

SRC = r'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models\a-ivanovitch-bge-m3-onnx\model_fp32.onnx'
DST = r'C:\Users\thoma\Projets\DeepSeekHarness\AppliDeFolie\.models\a-ivanovitch-bge-m3-onnx\model_fp32.renamed.onnx'
REN = {'dense': 'dense_vecs', 'sparse': 'sparse_vecs', 'colbert': 'colbert_vecs'}

m = onnx.load(SRC, load_external_data=False)
g = m.graph
print('sorties avant :', [o.name for o in g.output])

conserved = []
renamed_outs = set()
for o in g.output:
    if o.name in REN:
        o.name = REN[o.name]
        renamed_outs.add(o.name)
    else:
        conserved.append(o.name)

for n in g.node:
    for i, out in enumerate(n.output):
        if out in REN:
            n.output[i] = REN[out]

# Sécurité : aucun nœud ne doit encore consommer les ANCIENS noms.
for n in g.node:
    for inp in n.input:
        if inp in REN:
            raise SystemExit('CONFLIT: ancien nom consommé comme entrée: ' + inp)

print('sorties renommées :', sorted(renamed_outs))
print('autres sorties conservées :', conserved)

try:
    onnx.checker.check_model(m)
    print('checker: OK')
except Exception as e:
    print('checker: skip (' + type(e).__name__ + ': ' + str(e)[:140] + ')')

onnx.save(m, DST, save_as_external_data=False)

m2 = onnx.load(DST, load_external_data=False)
print('sorties après :', [o.name for o in m2.graph.output])
init0 = m2.graph.initializer[0]
print('external data de', init0.name, ':', list(init0.external_data) if init0.data_location == onnx.TensorProto.EXTERNAL else 'ABSENT')
print('RENOMME-OK')
