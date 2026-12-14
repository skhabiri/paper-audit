import pickle,sys,numpy as np
for f in sys.argv[1:]:
    d=pickle.load(open(f,'rb')); print('##',f,'nreps',d['config'].get('nreps'),'N',d['config'].get('num_samples'),'init',d['config'].get('init_mode'),'burn_exp',d['config'].get('burnin_exponent'))
    print("scn | n | case | ARE@N/20(mean±sd) | ARE@N/4 | ARE@N | slope(logARE~logN) | total_U | unique_U(cache) | cache_saving | time s")
    for s in ('scenario1','scenario2'):
        if s not in d: continue
        for r in d[s]['results']:
            sm=r['result']['summary']; cp=np.array(sm['checkpoints']); m=np.array(sm['are_curve']['mean']); sd=np.array(sm['are_curve']['std'])
            N=cp[-1]
            def at(x): i=np.argmin(abs(cp-x)); return f"{m[i]:.4f}±{sd[i]:.4f}"
            sel=cp>=N/20; sl=np.polyfit(np.log(cp[sel]),np.log(m[sel]),1)[0]
            case=r.get('lambda_case','')+'/'+str(r.get('omega_bar',r.get('omega_case','')))
            t=sm['total_utility_evals']['mean']; u=sm['unique_utility_evals']['mean']
            print(s,'|',r['n'],'|',case,'|',at(N/20),'|',at(N/4),'|',at(N),'|',round(sl,2),'|',int(t),'|',int(u),'|',f"{1-u/t:.3f}",'|',round(sm['elapsed_seconds']['mean'],1))
