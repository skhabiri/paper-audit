import re,sys
hdr=None;last={};ck={}
out=[]
def flush():
    if hdr and ck: out.append((hdr,ck.get(1000),ck.get(5000),ck.get(20000) or last))
for l in open(sys.argv[1]):
    if re.match(r'\[Scenario \d\]',l) or re.match(r'\s*(case|\[case)',l) and 'n=' in l: 
        flush(); hdr=l.strip()[:110]; ck={}
    m=re.search(r'ckpt (\d+)/(\d+)\] ARE=([\d.]+) elapsed=([\d.]+)s utility=([\d.]+)s unique_eval=(\d+)',l)
    if m:
        last=(m[3],m[6],m[4]); ck[int(m[1])]=(m[3],m[6],m[4])
flush()
print("header | ARE,unique_U,elapsed at ckpt 1000 | at 5000 | at final (ARE,unique_eval,elapsed s)")
for o in out: print(*o,sep=' | ')
