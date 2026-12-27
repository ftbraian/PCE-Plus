import sys; s=open(sys.argv[1]).read()
def r(a,b):
    global s; assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("int main(int c,char**v){","""/* ESTUDO do save state. SALVA=quadro:arquivo e CARREGA=quadro:arquivo:mascara, no aviso de quadro. Mascara: o que devolver alem do que o console deixa ler:
   bits 0-19 registradores de video, 20 registrador escolhido, 21 tabela movel, 22 endereco de cor, 23 temporizador, 24 controle */
static int es_q=-1,el_q=-1; static char es_f[400],el_f[400]; static u32 el_m; static int es_feito;
typedef struct{ u8 ram[8192]; u16 vram[32768],pal[512]; u8 mpr[8],A,X,Y,S,P,irq; u16 PC; int vr[32]; u16 satb[256]; int ar,vce,tr,tc,ton,tirq,joysel,sexto,satp,rd,sf2; } Est;
static void salva_e(void){ static Est e; memcpy(e.ram,ram,8192); memcpy(e.vram,vram,65536); memcpy(e.pal,pal,1024); memcpy(e.mpr,mpr,8); e.A=A;e.X=X;e.Y=Y;e.S=S;e.P=P;e.PC=PC;e.irq=irqmask; for(int i=0;i<32;i++)e.vr[i]=vr[i]; memcpy(e.satb,satb,512); e.ar=ar;e.vce=vce_a;e.tr=tr;e.tc=tc;e.ton=ton;e.tirq=tirq;e.joysel=joysel;e.sexto=sexto;e.satp=satp;e.rd=rdbuf;e.sf2=sf2; FILE*f=fopen(es_f,"wb"); fwrite(&e,sizeof e,1,f); fclose(f); es_feito|=1; }
static void carrega_e(void){ static Est e; FILE*f=fopen(el_f,"rb"); if(!f||fread(&e,sizeof e,1,f)!=1)exit(9); fclose(f); memcpy(ram,e.ram,8192); memcpy(vram,e.vram,65536); memcpy(pal,e.pal,1024); memcpy(mpr,e.mpr,8); A=e.A;X=e.X;Y=e.Y;S=e.S;P=e.P;PC=e.PC;irqmask=e.irq; sf2=e.sf2;
  for(int i=0;i<20;i++)if(el_m>>i&1)vr[i]=e.vr[i]; if(el_m>>1&1)rdbuf=e.rd; if(el_m>>20&1)ar=e.ar; if(el_m>>21&1){memcpy(satb,e.satb,512);satp=e.satp;} if(el_m>>22&1)vce_a=e.vce; if(el_m>>23&1){tr=e.tr;tc=e.tc;if(e.ton&&!ton)tprox=cyc+1024;ton=e.ton;tirq=e.tirq;} if(el_m>>24&1){joysel=e.joysel;sexto=e.sexto;} es_feito|=2; }
int main(int c,char**v){ if(getenv("SALVA"))sscanf(getenv("SALVA"),"%d:%399s",&es_q,es_f); if(getenv("CARREGA"))sscanf(getenv("CARREGA"),"%d:%399[^:]:%x",&el_q,el_f,&el_m); """)
r("else if(irq1()&&!(irqmask&2))intr(0xfff8); }","else if(irq1()&&!(irqmask&2)){ if(vst&0x20){ if(es_q>=0&&frame>=es_q){salva_e();es_q=-1;} if(el_q>=0&&frame>=el_q){carrega_e();el_q=-1;} } intr(0xfff8);} }")
r('printf("quadros=%d','printf("estado=%d ",es_feito); printf("quadros=%d')
open('sime.c','w').write(s)
