import pickle,sys,collections,numpy as np
for f in sys.argv[1:]:
    d=pickle.load(open(f,'rb')); print('##',f,'burn_in',d['config']['burn_in'],'nreps',d['config']['nreps'])
    G=collections.defaultdict(dict)
    for r in d['results'].values(): G[(r['method'],r['p'],str(r['beta']))][r['lam_bar']]=r
    print("p | method beta | range over lam_bar of: rbar_G | SOU | SOR | mean chain-sd of SOU (noise)")
    for k in sorted(G,key=lambda k:(k[1],k[0]!='pasv',str(k[2]))):
        L=G[k]; ks=sorted(L)
        rg=[L[l]['rbar_G_mean_rep_mean'] for l in ks]; u=[L[l]['value_sum_unanimity_G_mean_rep_mean'] for l in ks]; s=[L[l]['value_sum_race_G_mean_rep_mean'] for l in ks]
        sd=np.mean([L[l]['value_sum_unanimity_G_mean_rep_sd'] for l in ks])
        print(k[1],'|',k[0],k[2],'|',round(np.ptp(rg),2),'|',round(np.ptp(u),1),'|',round(np.ptp(s),1),'|',round(sd,2))
