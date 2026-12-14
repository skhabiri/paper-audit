import pickle,sys,numpy as np,collections
def load(f):
    d=pickle.load(open(f,'rb'))
    if 'results' in d: return d['results']
    s=d['small']; return s['results'] if isinstance(s,dict) else s
files=sys.argv[1:]
R=[r for f in files for r in load(f)]
g=collections.defaultdict(list)
for r in R:
    def t(m):
        v=r[m]['D']['persist']['first_t']
        return (r['horizon'],1) if v is None else (v,0)
    g[(r['n'],r['graph_family'],r['graph_p'])].append((t('random'),t('greedy')))
rng=np.random.default_rng(0)
print("n family p  nrep  med_random med_greedy ratio  boot95  cens_r cens_g  frac_greedy<random")
for k in sorted(g):
    a=np.array([[x[0][0],x[1][0]] for x in g[k]],float); c=np.array([[x[0][1],x[1][1]] for x in g[k]])
    ratio=lambda m:np.median(m[:,1])/np.median(m[:,0])
    bs=[ratio(a[rng.integers(0,len(a),len(a))]) for _ in range(2000)]
    print(k[0],k[1],k[2],len(a),np.median(a[:,0]),np.median(a[:,1]),round(ratio(a),3),np.round(np.percentile(bs,[2.5,97.5]),3),c[:,0].sum(),c[:,1].sum(),round((a[:,1]<a[:,0]).mean(),2))
