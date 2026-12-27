"""Liga os jogos de uma pasta as capas do acervo. Uso: ligar.py <acervo.json> <pasta dos jogos> <ligacoes.json>
acervo.json = https://api.github.com/repos/libretro-thumbnails/NEC_-_PC_Engine_-_TurboGrafx_16/git/trees/master?recursive=1"""
import sys, json, pathlib, collections
sys.dont_write_bytecode = True
import nomes
A = nomes.Acervo([x['path'][14:] for x in json.load(open(sys.argv[1]))['tree'] if x['path'].startswith('Named_Boxarts/')])
R = {j: A.acha(j) for j in sorted({p.name for p in pathlib.Path(sys.argv[2]).rglob('*.pce')})}
json.dump(R, open(sys.argv[3], 'w'), ensure_ascii=False); print(len(R), collections.Counter(v[1] for v in R.values()))
