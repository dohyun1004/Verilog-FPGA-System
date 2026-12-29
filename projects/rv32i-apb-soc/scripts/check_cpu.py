# Compare w.txt (tb_cpu.sv) with values computed from the RISC-V rules, one instruction at a time
import re, sys
N='s pc ir we wd rd1 rd2 imm aluc alu bt br dwe addr wdata rdata'.split()
C=[];mem=None
for l in open('w.txt'):
    if l.startswith('MEM'): mem=l.split()[1:]
    else: C.append(dict(zip(N,l.split())))
G=[]
for c in C:
    if c['s']=='0': G.append([])
    G[-1].append(c)
asm=[re.match(r'([0-9a-f]{8})\s*// 0x\w+\s+([^;]*)',l) for l in open('instruction_memory.mem',encoding='utf-8')]
asm=[(int(m[1],16),m[2].strip()) for m in asm if m]
M=0xffffffff; s32=lambda v:(v&M)-(1<<32) if v&0x80000000 else v&M; sx=lambda v,b:(v&((1<<b)-1))-((v>>(b-1)&1)<<b)
x=[0]*32; ram={}; pc=0; bad=0; rows=[]; kinds=set()
for g in G:
    w=asm[pc//4][0]; op=w&127; rd=w>>7&31; f=w>>12&7; a=x[w>>15&31]; b=x[w>>20&31]; f7=w>>30&1
    I=sx(w>>20,12); St=sx((w>>25)<<5|rd,12); B=sx((w>>31)<<12|(w>>7&1)<<11|(w>>25&63)<<5|(w>>8&15)<<1,13)
    Jm=sx((w>>31)<<20|(w>>12&255)<<12|(w>>20&1)<<11|(w>>21&1023)<<1,21); U=w&0xfffff000
    v=None;nx=pc+4;st=None;bt=None
    def alu(b,sub): return {0:a-b if sub else a+b,1:a<<(b&31),2:int(s32(a)<s32(b)),3:int(a<(b&M)),4:a^b,5:(s32(a)>>(b&31)) if f7 else a>>(b&31),6:a|b,7:a&b}[f]&M
    if op==0x33: v=alu(b,f7)
    elif op==0x13: v=alu(I&M,0)
    elif op==0x37: v=U
    elif op==0x17: v=(pc+U)&M
    elif op==0x6f: v=pc+4; nx=pc+Jm
    elif op==0x67: v=pc+4; nx=(a+I)&~1
    elif op==0x63:
        bt={0:a==b,1:a!=b,4:s32(a)<s32(b),5:s32(a)>=s32(b),6:a<b,7:a>=b}[f]; nx=pc+(B if bt else 4)
    elif op==0x23:
        st=(a+St)&M
        for i in range(1<<f): ram[st+i]=b>>8*i&255
    elif op==0x03:
        A=(a+I)&M; n=1<<(f&3); r=sum(ram[A+i]<<8*i for i in range(n)); v=(r if f&4 else sx(r,8*n))&M
    if v is not None and rd: x[rd]=v
    gi=G.index(g)
    if gi+1>=len(G): break
    W=[c for c in g if c['we']=='1']; ok=int(g[0]['pc'],16)==pc and int(G[gi+1][0]['pc'],16)==nx
    ok&= (len(W)==1 and int(W[0]['wd'],16)==v) if v is not None else not W
    if bt is not None: ok&= g[2]['bt']==str(int(bt))
    D=[c for c in g if c['dwe']=='1']; ok&= (len(D)==1 and int(D[0]['addr'],16)==st) if st is not None else not D
    n={0x23:4,0x03:5}.get(op,3); ok&=len(g)==n
    kinds.add((op,f if op not in(0x37,0x17,0x6f) else 0,f7 if op==0x33 or (op==0x13 and f==5) else 0)); bad+=not ok
    rows.append((pc,asm[pc//4][1],len(g),'%08X'%v if v is not None else '-',bt,nx,ok))
    if nx==pc: break
    pc=nx
if __name__=='__main__':
    for r in rows: print('%02X %-24s clk%d %s bt=%s next=%02X %s'%r)
    ok=len(kinds)==37 and bad==0 and mem==['123484f0','84f0','f0']
    print('%s : %d kinds, %d instructions, %d clocks, %d mismatches'%('PASS' if ok else 'FAIL',len(kinds),len(rows),sum(r[2] for r in rows),bad))
    sys.exit(not ok)
