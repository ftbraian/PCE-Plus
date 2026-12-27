import json,collections
FORA=('Populous (J)','Victory Run (J)','Victory Run (U)')   # memoria propria no bloco 4; ja sai errado no simulador, nao da para provar
A=json.load(open('todos.json')); print(len(A)); print(collections.Counter(x.get('mal','ok')[:60] for x in A))
B=[x for x in A if 'voltas' in x]; ap=[]
for x in B:
    v=x['voltas']; x['ok']=all(y[2]==[149,1] for y in v) and x['nome'] not in FORA; x['pior']=max(max(y[4][:2]) for y in v); x['pior4']=max(max(y[4]) for y in v); x['bons']=sum(max(y[4][:2])<=.02 for y in v)
    x['vivo']=max(max(y[5]) for y in v)>3
    x['imgs']=len({tuple(y[5]) for y in v})
    if x['bons']==8 and x['ok'] and x['vivo']: ap.append(x)
print(len(B),'aprovados',len(ap),'exatos ate o fim',sum(x['pior4']==0 for x in ap),'<=2% ate o fim',sum(x['pior4']<=.02 for x in ap)); print(collections.Counter(x['bons'] for x in B))
json.dump(ap,open('aprovados.json','w'))
print('NAO:'); [print(' ',x['nome'][:45],x['bons'],x['ok'],[round(max(y[4][:2]),2) for y in x['voltas']],x['falta']) for x in B if x not in ap]
print('DESVIO:',[(x['nome'][:30],x['desvio']) for x in ap if min(x['desvio'][1:])>.02])
print('pouca variedade:',[x['nome'][:30] for x in ap if x['imgs']<3])
print('tamanhos',collections.Counter(x['tamanho']>>10 for x in ap)); print('diverge depois:',[(x['nome'][:28],round(x['pior4'],2)) for x in ap if x['pior4']>.02])
