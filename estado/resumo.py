import json,collections,glob
A=[x for f in glob.glob('r*.json') for x in json.load(open(f))]; print('jogos',len(A)); c=collections.Counter(x[2] if isinstance(x[2],str) else 'medido' for x in A); print(c)
for lim in (0.001,0.02):
    for nome,sel in (('todos',lambda k:True),('ate 512 KB',lambda k:k<=512<<10)):
        T=collections.Counter()
        for n,t,R in A:
            if isinstance(R,str) or not sel(t): continue
            q=[R[k] for k in ('0','1') if isinstance(R.get(k),dict)]
            if not q: T['sem tela']+=1; continue
            T['n']+=1
            for m in ('tudo','leitura','deduz'): T[m]+=all(x[m]<=lim for x in q)
        print(lim,nome,dict(T))
print('registradores nao deduzidos',collections.Counter(v for x in A if isinstance(x[2],dict) for v in x[2]['falta']))
print([ (x[0][:30],[R.get('deduz') if isinstance(R,dict) else R for R in (x[2].get('0'),x[2].get('1'))]) for x in A if isinstance(x[2],dict) and any(isinstance(x[2].get(k),dict) and x[2][k]['deduz']>.02>=x[2][k]['tudo'] for k in '01')][:30])
for a in ('R-Type (J)','Bomberman \'94','Bonk\'s Adv','PC Genjin -','Street Fighter II\' - Champion Edition (J).pce','Gradius (J)','TaleSpin','Neutopia','Dungeon Ex'): print([x for x in A if x[0].startswith(a)][:2])
