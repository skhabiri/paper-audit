import re,sys,collections,statistics as st
case=None; D=collections.defaultdict(list)
for l in open(sys.argv[1]):
    m=re.match(r'\[case \d+\] n=(\d+) (scenario\d)\S*',l)
    if m: case=(int(m[1]),m[2],l.split('] ',1)[1].split(' init')[0].split(' ',1)[1]); continue
    m=re.match(r'\s+(permutation|linear_surrogate_subset|quadratic_surrogate_subset)\s+([\d.]+)\s+(\d+)\s+(\d+)\s+\S+\s+\S+\s+([\d.]+)s\s+(\S+)',l)
    if m and case: D[(case[0],case[2],m[1])].append((float(m[2]),int(m[3]),int(m[4]),float(m[5]),m[6]))
print("n | case | method | nrep | mean ARE | unique_U | total_U | time s | fit_mem")
for k in sorted(D):
    v=D[k]; print(k[0],'|',k[1],'|',k[2],'|',len(v),'|',round(st.mean(x[0] for x in v),4),'|',round(st.mean(x[1] for x in v)),'|',round(st.mean(x[2] for x in v)),'|',round(st.mean(x[3] for x in v),2),'|',v[0][4])
