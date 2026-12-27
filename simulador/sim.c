/* Simulador do PC Engine com um cartucho v1 (flash + microSD). Serve so para testes.
   sim flash.bin cartao.img saida roteiro [opcoes]
   roteiro: "quadro:botoes" separados por virgula (hex: 01=I 02=II 04=SEL 08=RUN 10=cima 20=dir 40=baixo 80=esq)
            "quadro:foto" salva saida-quadro.ppm; o ultimo "quadro:fim" encerra.
   opcoes: seis (controle de 6 botoes), jogo (comeca ja no jogo do bloco 3), abriu (para quando um jogo e aberto), corte=N (falta energia apos N bytes), ruim=HEX (byte da flash que nao grava), sderro=N (cartao falha apos N leituras), trava (nunca libera os registradores), semcartao,
   sdcorte=N (falta energia no meio da N-esima gravacao no cartao), sdnega (cartao recusa gravar), sdmudo (diz que gravou e nao grava), sdlento (so grava certo no modo lento)
   As gravacoes ficam na memoria; com SDGRAVA=1 no ambiente, vao para a imagem no fim. SDLISTA=arquivo recebe os setores gravados. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32; typedef uint64_t u64;
#define FL (4u<<20)
static u8 flash[FL], ram[8192]; static u16 vram[65536], pal[512], vr[32];
static u8 mpr[8],A,X,Y,S,P; static u16 PC;
static int op_trava,op_sem,op_abriu,op_seis,sexto; static int cfg_ap=-1; static long corte=-1, ruim=-1, sderro=-1, nler; static u64 cyc;
static u16 satb[256]; static int satp,byr_n0; static u64 t_ds,t_dv; /* quando avisar o fim das copias do video */ static u8 iob; /* ultimo valor na via de som, temporizador, controle e avisos: aparece nos bits sem uso */
static int ar,vst,vce_a,irqmask=7,joy,joysel,frame; static u16 rdbuf;
/* contadores de escrita */
static long n_erase,n_prog,n_sdw,n_cfg8; static u32 er_min=~0u,er_max,pr_min=~0u,pr_max;
/* cartucho */
static int k1,k2,cfg,map,spicfg; static u8 spireg;
#define ABERTO (!op_trava && k1==0xA5 && k2==0x56)
static FILE*sd; static u8 q[2048]; static int qn,qi; static u8 cb[6]; static int cn; static int acmd,sdinitn,multi; static u32 mlba;
static long sdcorte=-1; static int op_nega,op_mudo,op_lento; static u32 novo_l[4096]; static u8 novo_d[4096][512]; static int nnovo; static int wst,wn; static u32 wl; static u8 wb[514]; static int fim;
static void qp(int b){ if(qn<2048) q[qn++]=b; }
static void setor(u32 l){ u8 b[512]; memset(b,0,512); fseeko(sd,(off_t)l*512,SEEK_SET); if(fread(b,1,512,sd)==0){} for(int i=0;i<nnovo;i++)if(novo_l[i]==l)memcpy(b,novo_d[i],512); qp(0xff);qp(0xff);qp(0xfe); for(int i=0;i<512;i++)qp(b[i]); qp(0x12);qp(0x34);}
static void cmd(void){
  int c=cb[0]&63; u32 a=cb[1]<<24|cb[2]<<16|cb[3]<<8|cb[4]; int ap=acmd; acmd=0; qn=qi=0; qp(0xff);
  if(getenv("SDLOG")) fprintf(stderr,"CMD%d %08x q%d\n",c,a,frame);
  switch(c){
  case 0: sdinitn=0; multi=0; qp(1); break;
  case 8: qp(1);qp(0);qp(0);qp(1);qp(cb[4]); break;
  case 55: acmd=1; qp(sdinitn<3?1:0); break;
  case 41: if(ap){ qp(++sdinitn<3?1:0);} else qp(5); break;
  case 58: qp(0);qp(0xC0);qp(0xff);qp(0x80);qp(0); break;
  case 9: case 10: qp(0);qp(0xff);qp(0xfe); for(int i=0;i<18;i++)qp(i*7); break;
  case 16: case 13: qp(0); if(c==13)qp(0); break;
  case 17: if(sderro>=0&&nler++>=sderro){qp(5);break;} qp(0); setor(a); break;
  case 18: qp(0); multi=1; mlba=a; setor(mlba++); break;
  case 12: multi=0; qp(0xff);qp(0);qp(0);qp(0xff); break;
  case 24: n_sdw++; if(op_nega){qp(5);break;} qp(0); wst=1; wl=a; break;
  case 25: n_sdw+=1000000; qp(0); break;
  default: qp(4);
  }}
static void grava(void){ u8 b[512]; int i; fseeko(sd,(off_t)wl*512,SEEK_SET); memset(b,0,512); if(fread(b,1,512,sd)==0){} for(i=0;i<nnovo;i++)if(novo_l[i]==wl)break;
  if(i<nnovo)memcpy(b,novo_d[i],512); int n=512; if(sdcorte>=0&&n_sdw>=sdcorte){n=256;fim=5;} if(op_mudo)return; memcpy(b,wb,n); if(op_lento&&(spicfg&2))b[100]^=0x10; if(i==nnovo){ if(nnovo==4096){fim=9;return;} nnovo++; } novo_l[i]=wl; memcpy(novo_d[i],b,512); }
static u8 sdx(u8 d){ if(op_sem||(spicfg&1)){cn=0;wst=0;return 0xff;}
  if(wst&&qi>=qn){ if(wst==1){ if(d==0xfe){wst=2;wn=0;} return 0xff; } wb[wn++]=d; if(wn==514){ wst=0; qn=qi=0; qp(0xe5); for(int i=0;i<40;i++)qp(0); grava(); } return 0xff; }
  if(cn||(d&0xC0)==0x40){ cb[cn++]=d; if(cn==6){cn=0;cmd();} return 0xff; }
  if(qi<qn){ u8 r=q[qi++]; if(qi==qn&&multi){qn=qi=0;setor(mlba++);} return r; } return 0xff; }
/* flash em modo x8 */
static int fs,byp,quad; static long perdidas; /* escritas na flash fora de um comando: sinal de erro no programa */
static void prog(u32 f,u8 v){ if(corte>=0&&n_prog>=corte){fim=4;return;}  if((long)f!=ruim)flash[f]&=v; n_prog++; if(f<pr_min)pr_min=f; if(f>pr_max)pr_max=f; }
static void fwr(u32 f,u8 v){ int a=f&0xfff;
  if(quad){prog(f,v);quad--;return;}
  if(byp){ if(byp==2){prog(f,v);byp=1;return;} if(byp==3){byp=0;fs=0;return;} if(v==0xA0)byp=2; else if(v==0x56)quad=4; else if(v==0x90)byp=3; return;}
  switch(fs){
  case 0: fs=(a==0xAAA&&v==0xAA)?1:0; if(!fs&&v!=0xF0)perdidas++; break;
  case 1: fs=(a==0x555&&v==0x55)?2:0; break;
  case 2: fs=0; if(a==0xAAA){ if(v==0x80)fs=3; else if(v==0xA0)fs=6; else if(v==0x20)byp=1; } break;
  case 3: fs=(v==0xAA)?4:0; break; case 4: fs=(v==0x55)?5:0; break;
  case 5: if(v==0x30){ u32 s=f&~65535u; memset(flash+s,0xff,65536); n_erase++; if(cfg_ap<0)cfg_ap=cfg; if(s<er_min)er_min=s; if(s>er_max)er_max=s; } else fs=(v==0xAA&&a==0xAAA)?1:0; break;
  case 6: prog(f,v); fs=0; break; }
}
static int sf2; /* jogo de 2,5 MB: escrita em $1FF0-$1FF3 escolhe o bloco visto em $40-$7F */
static u32 fadr(u32 pa){ int bank=pa>>13; int b=bank<64?(map&7):(((map>>4)+(ABERTO?0:sf2))&7); return ((u32)b<<19|(pa&0x7ffff))&(FL-1); }
static char*ramj; static int ramn; /* RAMJ=z, f, numero ou =arquivo: o que ha na memoria quando o jogo comeca (zeros, FF, ao acaso); RAMS=arquivo guarda o que o menu deixou */
static FILE*somlog; /* SOMLOG=arquivo: ciclo, quadro, registrador e valor de cada escrita no som e no temporizador */
static int iant; static int tr,tc,ton,tirq; static u64 tprox; /* temporizador: conta a cada 1024 ciclos */
static int irq1(void){ return ((vst&0x20)&&(vr[5]&8))||((vst&4)&&(vr[5]&4))||((vst&8)&&(vr[15]&1))||((vst&16)&&(vr[15]&2)); }
static void irqset(void){}
static u8 lidos[8192]; /* LIDOS=arquivo: quais bytes do primeiro banco o jogo leu */
static u8 vread(int a){ a&=3; if(a==0){u8 r=vst;vst=0;return r;} if(a==2)return rdbuf; if(a==3){u8 r=rdbuf>>8; if(ar==2){vr[1]+=((int[]){1,32,64,128})[(vr[5]>>11)&3]; rdbuf=vram[vr[1]&0x7fff];} return r;} return 0; }
static void vwrite(int a,u8 v){ a&=3; if(a==0){ar=v&31;return;} if(a==2){vr[ar]=(vr[ar]&0xff00)|v; if(ar==8)byr_n0=1;} else if(a==3){ vr[ar]=(vr[ar]&0xff)|v<<8;
   if(ar==8)byr_n0=1;
   if(ar==1)rdbuf=vram[vr[1]&0x7fff]; if(ar==2){ if(vr[0]<0x8000)vram[vr[0]]=vr[2]; vr[0]+=((int[]){1,32,64,128})[(vr[5]>>11)&3]; }
   if(ar==19)satp=1;
   if(ar==18){ int n=vr[18]+1; while(n--){ vram[vr[17]&0x7fff]=vram[vr[16]&0x7fff]; vr[16]+=(vr[15]&4)?-1:1; vr[17]+=(vr[15]&8)?-1:1;} if(vr[15]&2)t_dv=cyc+(vr[18]+1)*2u; } } }
static u8 rd8(u32 pa){ int bank=pa>>13;
  if(bank<128){ if(bank==0&&(pa&0x1fff)<0x100&&ABERTO&&!(cfg&1)){ switch(pa&15){ case 0: case 1:{u8 r=spireg; if((spicfg&4)&&!(spicfg&2))return 0xff; /* visto no console: leitura em bloco no modo lento atropela o cartao */ if(spicfg&4)spireg=sdx(0xff); return r;} case 4:return 0x03; case 6:return cfg; case 7:return map; case 8:return spicfg; case 9:return 1; default:return 0xff;} }
    u32 fa=fadr(pa); if((fa>>13)==0xC0&&!ABERTO)lidos[fa&8191]=1; return flash[fa]; }
  if(bank>=0xF8&&bank<=0xFB)return ram[pa&8191];
  if(bank==0xFF){ int o=pa&0x1fff; if(o<0x400)return vread(o); if(o<0x800){ o&=7; if(o==4)return pal[vce_a]; if(o==5){u8 r=pal[vce_a]>>8|0xfe; vce_a=(vce_a+1)&511; return r;} return 0xff; }
    if(o>=0x1000&&o<0x1400){ int v=joysel&1?(joy>>4):(joy&15); if(joysel&2)v=0; else if(op_seis&&sexto)v=(joysel&1)?15:0; return iob=0xB0|(~v&15); }
    if(o>=0x1400&&o<0x1800){ if((o&3)==2)return iob=(iob&0xF8)|irqmask; if((o&3)==3)return iob=(iob&0xF8)|(irq1()?2:0)|(tirq?4:0); return iob; } if(o>=0xC00&&o<0x1000)return iob=(iob&0x80)|(tc&127); if(o>=0x800&&o<0xC00)return iob; return 0; }
  return 0xff; }
static void wr8(u32 pa,u8 v){ int bank=pa>>13;
  if(bank<128){ if(bank==0&&(pa&0x1fff)<0x100){ int r=pa&15; if(r==5){ if(ramj&&v!=0xA5&&k1==0xA5&&k2==0x56&&cfg==3)ramn=5; if(op_abriu&&v!=0xA5&&k1==0xA5&&k2==0x56&&cfg==3)fim=2; k1=v;return;} if(r==10){k2=v;return;}
      if(ABERTO){ if(r<2)spireg=sdx(v); else if(r==6){cfg=v; if(v&8)n_cfg8++;} else if(r==7)map=v; else if(r==8){spicfg=v;} return; } }
    if(!ABERTO&&bank==0&&(pa&0x1ffc)==0x1ff0){sf2=pa&3;return;}
    fwr(fadr(pa),v); return; }
  if(bank>=0xF8&&bank<=0xFB){ram[pa&8191]=v;return;}
  if(bank==0xFF){ int o=pa&0x1fff; if(somlog&&((o>=0x800&&o<0xE00)||(o>=0x1400&&o<0x1800&&(o&3)==3)))fprintf(somlog,"%llu %d %x %x\n",(unsigned long long)cyc,frame,o,v); if(o>=0x800&&o<0x1800)iob=v; if(o<0x400)vwrite(o,v); else if(o<0x800){ o&=7; if(o==2)vce_a=(vce_a&256)|v; else if(o==3)vce_a=(vce_a&255)|(v&1)<<8; else if(o==4)pal[vce_a]=(pal[vce_a]&256)|v; else if(o==5){pal[vce_a]=(pal[vce_a]&255)|(v&1)<<8; vce_a=(vce_a+1)&511;} }
    else if(o>=0x1000&&o<0x1400){ if((v&2)&&!(joysel&2))sexto^=1; joysel=v; } else if(o>=0x1400&&o<0x1800&&(o&3)==2)irqmask=v&7; else if(o>=0x1400&&o<0x1800&&(o&3)==3)tirq=0; else if(o>=0xC00&&o<0x1000){ if(o&1){ if((v&1)&&!ton){tc=tr;tprox=cyc+1024;} ton=v&1; } else tr=v&127; } } }
static inline u32 ph(u16 a){return (u32)mpr[a>>13]<<13|(a&8191);}
static inline u8 R(u16 a){return rd8(ph(a));} static inline void W(u16 a,u8 v){wr8(ph(a),v);}
static inline u8 F(void){return R(PC++);} static inline u16 F2(void){u16 l=F();return l|F()<<8;}
static inline u8 Z(u8 a){return ram[a];} static inline u16 Z2(u8 a){return Z(a)|Z((u8)(a+1))<<8;}
static inline void push(u8 v){W(0x2100|S--,v);} static inline u8 pop(void){return R(0x2100|++S);}
static inline void nz(u8 v){P=(P&~0x82)|(v&0x80)|(v?0:2);}
enum{C=1,Zf=2,I=4,D=8,Bf=16,T=32,V=64,N=128};
static void adc(u8*d,u8 v){ int c=P&1; int r=*d+v+c; if(P&D){ int l=(*d&15)+(v&15)+c; if(l>9)l+=6; int h=(*d&0xf0)+(v&0xf0)+(l>15?16:0); if(h>0x9f)h+=0x60; P=(P&~C)|(h>255); *d=(h&0xf0)|(l&15); nz(*d); return;} P=(P&~(C|V))|(r>255)|((~(*d^v)&(*d^r)&0x80)?V:0); *d=r; nz(*d);}
static void sbc(u8 v){ int c=P&1; if(P&D){ int r=A-v-(1-c); int l=(A&15)-(v&15)-(1-c); int h=(A&0xf0)-(v&0xf0); if(l<0){l-=6;h-=16;} if(h<0)h-=0x60; P=(P&~C)|(r>=0); A=(h&0xf0)|(l&15); nz(A); return;} adc(&A,(u8)~v);}
static void cmpv(u8 r,u8 v){ P=(P&~C)|(r>=v); nz(r-v);}
static u8 shift(int k,u8 v){ int c=P&1; P&=~C; if(k==0){P|=v>>7;v<<=1;} else if(k==1){P|=v>>7;v=v<<1|c;} else if(k==2){P|=v&1;v>>=1;} else {P|=v&1;v=v>>1|c<<7;} nz(v); return v;}
static void intr(u16 vec){ push(PC>>8);push(PC);push(P&~Bf); P=(P|I)&~(D|T); PC=R(vec)|R(vec+1)<<8; cyc+=8; }
static void die(int op){ fprintf(stderr,"opcode %02x em %04x mpr7=%02x\n",op,PC-1,mpr[7]); fim=3;}
static u16 am(int m){ u16 a; switch(m){ case 0:return 0x2000|Z2((u8)(0))*0; case 1:{u8 z=F()+X;return Z2(z);} case 2:return 0x2000|F(); case 3:return F2(); case 4:{u8 z=F();return Z2(z)+Y;} case 5:return Z2(F()); case 6:return 0x2000|(u8)(F()+X); case 7:a=F2();return a+Y; case 8:a=F2();return a+X; case 9:return 0x2000|(u8)(F()+Y);} return 0; }
static void alu(int k,u16 ea,int st){ if(k==4){W(ea,A);return;} u8 v=R(ea);
  if(st&&k<4){ u8*d=&ram[X]; if(k==0)nz(*d|=v); else if(k==1)nz(*d&=v); else if(k==2)nz(*d^=v); else adc(d,v); return;}
  switch(k){case 0:nz(A|=v);break;case 1:nz(A&=v);break;case 2:nz(A^=v);break;case 3:adc(&A,v);break;case 5:nz(A=v);break;case 6:cmpv(A,v);break;case 7:sbc(v);break;} }
static void br(int c){ int8_t d=F(); if(c){PC+=d;cyc+=2;} }
/* ciclos de cada instrucao, sem o acrescimo dos desvios feitos, do modo T e das copias em bloco */
static u8 ncic[256];
static void ciclos(void){ static const u8 b[32]={2,7,3,4,6,4,6,7,2,2,2,2,7,5,7,6,2,7,7,4,6,4,6,7,2,5,2,2,7,5,7,6}; for(int i=0;i<256;i++)ncic[i]=b[i&31];
  static const u8 e[][2]={{0x00,8},{0x20,7},{0x40,7},{0x60,7},{0x80,2},{0xa0,2},{0xc0,2},{0xe0,2},{0x02,3},{0x22,3},{0x42,3},{0x62,2},{0x82,2},{0xa2,2},{0xc2,2},{0xe2,2},{0x03,5},{0x13,5},{0x23,5},{0x43,4},{0x53,5},{0x73,17},{0x83,7},{0x93,8},{0xa3,7},{0xb3,8},{0xc3,17},{0xd3,17},{0xe3,17},{0xf3,17},
   {0x24,4},{0x44,8},{0x64,4},{0x84,4},{0xa4,4},{0xc4,4},{0xe4,4},{0x34,4},{0x54,3},{0x74,4},{0x94,4},{0xb4,4},{0xd4,3},{0xf4,2},{0x86,4},{0xa6,4},{0x96,4},{0xb6,4},{0x08,3},{0x28,4},{0x48,3},{0x68,4},{0x5a,3},{0x7a,4},{0xda,3},{0xfa,4},
   {0x2c,5},{0x4c,4},{0x6c,7},{0x8c,5},{0xac,5},{0xcc,5},{0xec,5},{0x3c,5},{0x7c,7},{0x9c,5},{0xbc,5},{0x8e,5},{0xae,5},{0x9e,5},{0xbe,5}}; for(unsigned i=0;i<sizeof e/2;i++)ncic[e[i][0]]=e[i][1]; }
static void step(void){
  int op=F(); int st=P&T; P&=~T; cyc+=ncic[op]+(st?3:0); int k=op>>5, lo=op&31;
  static const int8_t md[32]={-1,1,-1,-1,-1,2,-1,-1,-1,10,-1,-1,-1,3,-1,-1,-1,4,5,-1,-1,6,-1,-1,-1,7,-1,-1,-1,8,-1,-1};
  if(md[lo]>=0&&op!=0x89){ if(lo==9){u16 e=PC++;alu(k,e,st);} else alu(k,am(md[lo]),st); return; }
  if((op&7)==7){ int b=(op>>4)&7; u8 z=F(); if(lo%16==7){ if(op&0x80)ram[z]|=1<<b; else ram[z]&=~(1<<b);} else { int s=(ram[z]>>b)&1; br((op&0x80)?s:!s);} return; }
  if(k<4){ int m=lo==6?2:lo==0xe?3:lo==0x16?6:lo==0x1e?8:0; if(m){u16 e=am(m);W(e,shift(k,R(e)));return;} if(lo==0xa){A=shift(k,A);return;} }
  u16 e; u8 v,t; u16 s,d; u32 n;
  switch(op){
  case 0x00: PC++; push(PC>>8);push(PC);push(P|Bf);P=(P|I)&~D;PC=R(0xfff6)|R(0xfff7)<<8;break;
  case 0x02:t=X;X=Y;Y=t;break; case 0x22:t=A;A=X;X=t;break; case 0x42:t=A;A=Y;Y=t;break;
  case 0x03:vwrite(0,F());break; case 0x13:vwrite(2,F());break; case 0x23:vwrite(3,F());break;
  case 0x04: case 0x0c: e=op==4?am(2):am(3); v=R(e); P=(P&~(N|V|Zf))|(v&0xC0)|((v&A)?0:Zf); W(e,v|A);break;
  case 0x14: case 0x1c: e=op==0x14?am(2):am(3); v=R(e); P=(P&~(N|V|Zf))|(v&0xC0)|((v&A)?0:Zf); W(e,v&~A);break;
  case 0x24:v=R(am(2));goto bit;case 0x2c:v=R(am(3));goto bit;case 0x34:v=R(am(6));goto bit;case 0x3c:v=R(am(8));goto bit;case 0x89:v=F();
  bit:P=(P&~(N|V|Zf))|(v&0xC0)|((v&A)?0:Zf);break;
  case 0x83:t=F();v=R(am(2));goto tst;case 0x93:t=F();v=R(am(3));goto tst;case 0xA3:t=F();v=R(am(6));goto tst;case 0xB3:t=F();v=R(am(8));
  tst:P=(P&~(N|V|Zf))|(v&0xC0)|((v&t)?0:Zf);break;
  case 0x08:push(P|Bf);break;case 0x28:P=pop()&~Bf;break;case 0x48:push(A);break;case 0x68:nz(A=pop());break;case 0x5a:push(Y);break;case 0x7a:nz(Y=pop());break;case 0xda:push(X);break;case 0xfa:nz(X=pop());break;
  case 0x10:br(!(P&N));break;case 0x30:br(P&N);break;case 0x50:br(!(P&V));break;case 0x70:br(P&V);break;case 0x90:br(!(P&C));break;case 0xb0:br(P&C);break;case 0xd0:br(!(P&Zf));break;case 0xf0:br(P&Zf);break;case 0x80:br(1);break;
  case 0x44:{int8_t r=F();u16 a=PC-1;push(a>>8);push(a);PC+=r;break;}
  case 0x20:e=F2();PC--;push(PC>>8);push(PC);PC=e;break; case 0x60:e=pop();e|=pop()<<8;PC=e+1;break; case 0x40:P=pop()&~Bf;PC=pop();PC|=pop()<<8;break;
  case 0x4c:PC=F2();break;case 0x6c:e=F2();PC=R(e)|R(e+1)<<8;break;case 0x7c:e=F2()+X;PC=R(e)|R(e+1)<<8;break;
  case 0x18:P&=~C;break;case 0x38:P|=C;break;case 0x58:P&=~I;break;case 0x78:P|=I;break;case 0xb8:P&=~V;break;case 0xd8:P&=~D;break;case 0xf8:P|=D;break;case 0xf4:P|=T;break;case 0x54:case 0xd4:case 0xea:break;
  case 0x62:A=0;break;case 0x82:X=0;break;case 0xc2:Y=0;break;
  case 0x1a:nz(++A);break;case 0x3a:nz(--A);break;case 0xe8:nz(++X);break;case 0xca:nz(--X);break;case 0xc8:nz(++Y);break;case 0x88:nz(--Y);break;
  case 0x8a:nz(A=X);break;case 0x98:nz(A=Y);break;case 0xa8:nz(Y=A);break;case 0xaa:nz(X=A);break;case 0x9a:S=X;break;case 0xba:nz(X=S);break;
  case 0xc6:e=am(2);goto dec;case 0xce:e=am(3);goto dec;case 0xd6:e=am(6);goto dec;case 0xde:e=am(8);dec:v=R(e)-1;W(e,v);nz(v);break;
  case 0xe6:e=am(2);goto inc;case 0xee:e=am(3);goto inc;case 0xf6:e=am(6);goto inc;case 0xfe:e=am(8);inc:v=R(e)+1;W(e,v);nz(v);break;
  case 0x64:W(am(2),0);break;case 0x74:W(am(6),0);break;case 0x9c:W(am(3),0);break;case 0x9e:W(am(8),0);break;
  case 0x84:W(am(2),Y);break;case 0x94:W(am(6),Y);break;case 0x8c:W(am(3),Y);break;case 0x86:W(am(2),X);break;case 0x96:W(am(9),X);break;case 0x8e:W(am(3),X);break;
  case 0xa0:nz(Y=F());break;case 0xa4:nz(Y=R(am(2)));break;case 0xb4:nz(Y=R(am(6)));break;case 0xac:nz(Y=R(am(3)));break;case 0xbc:nz(Y=R(am(8)));break;
  case 0xa2:nz(X=F());break;case 0xa6:nz(X=R(am(2)));break;case 0xb6:nz(X=R(am(9)));break;case 0xae:nz(X=R(am(3)));break;case 0xbe:nz(X=R(am(7)));break;
  case 0xc0:cmpv(Y,F());break;case 0xc4:cmpv(Y,R(am(2)));break;case 0xcc:cmpv(Y,R(am(3)));break;case 0xe0:cmpv(X,F());break;case 0xe4:cmpv(X,R(am(2)));break;case 0xec:cmpv(X,R(am(3)));break;
  case 0x43:v=F();for(int i=0;i<8;i++)if(v>>i&1)A=mpr[i];break; case 0x53:v=F();for(int i=0;i<8;i++)if(v>>i&1)mpr[i]=A;break;
  case 0x73:case 0xc3:case 0xd3:case 0xe3:case 0xf3: s=F2();d=F2();n=F2();if(!n)n=65536;cyc+=6*n;
    for(u32 i=0;i<n;i++){ u8 b; if(op==0x73)b=R(s+i),W(d+i,b); else if(op==0xc3)b=R(s-i),W(d-i,b); else if(op==0xd3)b=R(s+i),W(d,b); else if(op==0xe3)b=R(s+i),W(d+(i&1),b); else b=R(s+(i&1)),W(d+i,b);} break;
  default:die(op);} }
/* camada movel: a tabela e copiada no fim do quadro seguinte a escrita no registrador 19 */
static struct{ u16 cr,bx,by; } Ln[242]; static int ylin; /* ajustes com que cada linha foi desenhada */
static int movel(int x,int y,int*frente){ for(int i=0;i<64;i++){ u16*s=satb+i*4; int a=s[3],w=a&0x100?32:16,h=16<<(((a>>12)&3)==3?2:(a>>12)&3),sx=x-((s[1]&0x3ff)-32),sy=y-((s[0]&0x3ff)-64);
   if(sx<0||sy<0||sx>=w||sy>=h)continue; if(a&0x800)sx=w-1-sx; if(a&0x8000)sy=h-1-sy; int c=(s[2]>>1)&0x3ff; if(w==32)c&=~1; if(h==32)c&=~2; if(h==64)c&=~6; c+=(sx>>4)+(sy>>4)*2;
   u16*t=&vram[(c*64)&0x7fff]; int b=15-(sx&15),r=sy&15,k=((t[r]>>b)&1)|((t[16+r]>>b)&1)<<1|((t[32+r]>>b)&1)<<2|((t[48+r]>>b)&1)<<3; if(k){*frente=a&0x80; return 256+(a&15)*16+k;} } return 0; }
static void foto(const char*n){ static const int mw[4]={32,64,128,128}; int w=((vr[11]&0x7f)+1)*8,h=(vr[13]&0x1ff)+1; if(h>240||h<200)h=224; if(w>512)w=512; int bw=mw[(vr[9]>>4)&3],bh=(vr[9]&0x40)?64:32; FILE*f=fopen(n,"wb"); fprintf(f,"P6\n%d %d\n255\n",w,h);
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){ int cr=Ln[y].cr,xx=(x+Ln[y].bx)%(bw*8),yy=Ln[y].by%(bh*8); u16 b=vram[(yy/8)*bw+xx/8]; u16*t=&vram[((b&0xfff)*16)&0x7fff]; int r=yy&7,s=7-(xx&7); int c=((t[r]>>s)&1)|((t[r]>>(8+s))&1)<<1|((t[8+r]>>s)&1)<<2|((t[8+r]>>(8+s))&1)<<3; int fr=0,m=(cr&0x40)?movel(x,y,&fr):0; if(!(cr&0x80))c=0; u16 p=pal[m&&(fr||!c)?m:c?(b>>12)*16+c:0]; if(!(cr&0xC0))p=0; fputc((p>>3&7)*36,f);fputc((p>>6&7)*36,f);fputc((p&7)*36,f);} fclose(f);}
/* ESTUDO do save state. SALVA=quadro:arquivo e CARREGA=quadro:arquivo:mascara, no aviso de quadro. Mascara: o que devolver alem do que o console deixa ler:
   bits 0-19 registradores de video, 20 registrador escolhido, 21 tabela movel, 22 endereco de cor, 23 temporizador, 24 controle */
static int es_q=-1,el_q=-1; static char es_f[400],el_f[400]; static u32 el_m; static int es_feito,esp_q=-1; /* um aviso por quadro; quem nao usa o de fim de quadro e medido no primeiro que chegar */ static FILE*espia;
typedef struct{ u8 ram[8192]; u16 vram[32768],pal[512]; u8 mpr[8],A,X,Y,S,P,irq; u16 PC; int vr[32]; u16 satb[256]; int ar,vce,tr,tc,ton,tirq,joysel,sexto,satp,rd,sf2; } Est;
static void salva_e(void){ static Est e; memcpy(e.ram,ram,8192); memcpy(e.vram,vram,65536); memcpy(e.pal,pal,1024); memcpy(e.mpr,mpr,8); e.A=A;e.X=X;e.Y=Y;e.S=S;e.P=P;e.PC=PC;e.irq=irqmask; for(int i=0;i<32;i++)e.vr[i]=vr[i]; memcpy(e.satb,satb,512); e.ar=ar;e.vce=vce_a;e.tr=tr;e.tc=tc;e.ton=ton;e.tirq=tirq;e.joysel=joysel;e.sexto=sexto;e.satp=satp;e.rd=rdbuf;e.sf2=sf2; FILE*f=fopen(es_f,"wb"); fwrite(&e,sizeof e,1,f); fclose(f); es_feito|=1; }
static void carrega_e(void){ static Est e; FILE*f=fopen(el_f,"rb"); if(!f||fread(&e,sizeof e,1,f)!=1)exit(9); fclose(f); memcpy(ram,e.ram,8192); memcpy(vram,e.vram,65536); memcpy(pal,e.pal,1024); memcpy(mpr,e.mpr,8); A=e.A;X=e.X;Y=e.Y;S=e.S;P=e.P;PC=e.PC;irqmask=e.irq; sf2=e.sf2;
  for(int i=0;i<20;i++)if(el_m>>i&1)vr[i]=e.vr[i]; if(el_m>>1&1)rdbuf=e.rd; if(el_m>>20&1)ar=e.ar; if(el_m>>21&1){memcpy(satb,e.satb,512);satp=e.satp;} if(el_m>>22&1)vce_a=e.vce; if(el_m>>23&1){tr=e.tr;tc=e.tc;if(e.ton&&!ton)tprox=cyc+1024;ton=e.ton;tirq=e.tirq;} if(el_m>>24&1){joysel=e.joysel;sexto=e.sexto;} es_feito|=2; }
int main(int c,char**v){ ramj=getenv("RAMJ")?getenv("RAMJ"):getenv("RAMS")?"n":0; if(getenv("SOMLOG"))somlog=fopen(getenv("SOMLOG"),"w"); if(getenv("ESPIA"))espia=fopen(getenv("ESPIA"),"wb"); if(getenv("SALVA"))sscanf(getenv("SALVA"),"%d:%399s",&es_q,es_f); if(getenv("CARREGA"))sscanf(getenv("CARREGA"),"%d:%399[^:]:%x",&el_q,el_f,&el_m);  if(c<5)return 1; FILE*f=fopen(v[1],"rb"); memset(flash,0xff,FL); if(fread(flash,1,FL,f)==0)return 1; fclose(f); sd=fopen(v[2],"rb"); for(int i=5;i<c;i++){if(!strcmp(v[i],"trava"))op_trava=1; if(!strcmp(v[i],"semcartao"))op_sem=1; if(!strcmp(v[i],"seis"))op_seis=1; if(!strcmp(v[i],"abriu"))op_abriu=1; if(!strncmp(v[i],"corte=",6))corte=atol(v[i]+6); if(!strncmp(v[i],"ruim=",5))ruim=strtol(v[i]+5,0,16); if(!strncmp(v[i],"sderro=",7))sderro=atol(v[i]+7); if(!strncmp(v[i],"sdcorte=",8))sdcorte=atol(v[i]+8); if(!strcmp(v[i],"sdnega"))op_nega=1; if(!strcmp(v[i],"sdmudo"))op_mudo=1; if(!strcmp(v[i],"sdlento"))op_lento=1;} static u8 antes[FL]; memcpy(antes,flash,FL);
  char*rot=strdup(v[4]); for(int i=5;i<c;i++)if(!strcmp(v[i],"jogo")){cfg=3;map=0x43;irqmask=1;} /* comeca como se o menu tivesse aberto o jogo */
  ciclos(); PC=R(0xfffe)|R(0xffff)<<8; P=I; char nome[512]; char*tk=strtok(rot,","); u64 prox=119318;
  while(!fim){ while(tk){ int q0=atoi(tk); if(q0>frame)break; char*a=strchr(tk,':')+1; if(!strcmp(a,"foto")){snprintf(nome,512,"%s-%d.ppm",v[3],q0);foto(nome);} else if(!strcmp(a,"fim"))fim=1; else joy=strtol(a,0,16); tk=strtok(0,","); } if(!tk&&!fim)fim=1;
    int lin=0; u64 ini=prox-119318; while(cyc<prox&&!fim){
      if(t_ds&&cyc>=t_ds){t_ds=0;vst|=8;} if(t_dv&&cyc>=t_dv){t_dv=0;vst|=16;} while(ton&&cyc>=tprox){ tprox+=1024; if(tc--==0){tc=tr;tirq=1;} }
      while(lin<240&&cyc>=ini+(u64)(lin+20)*455){ if(lin<240){ if(!lin||byr_n0)ylin=vr[8]+(lin&&byr_n0?1:0); else ylin++; byr_n0=0; Ln[lin].cr=vr[5]; Ln[lin].bx=vr[7]; Ln[lin].by=ylin; } if((vr[6]&0x3ff)==lin+64&&(vr[5]&4))vst|=4; lin++; }
      if(!(P&I)&&!iant){ if(tirq&&!(irqmask&4))intr(0xfffa); else if(irq1()&&!(irqmask&2)){ if((vst&0x20)||(!(vr[5]&8)&&frame!=esp_q)){ if(espia&&frame>=300&&frame%9==0&&frame!=esp_q){ esp_q=frame; int vi[20]; for(int i=0;i<20;i++)vi[i]=vr[i]; fwrite(vi,sizeof(int),20,espia); fwrite(ram,1,8192,espia); } if(es_q>=0&&frame>=es_q){salva_e();es_q=-1;} if(el_q>=0&&frame>=el_q){carrega_e();el_q=-1;} } intr(0xfff8);} } iant=P&I; step(); if(ramn&&!--ramn){ if(getenv("RAMS")){FILE*g=fopen(getenv("RAMS"),"wb");fwrite(ram,1,8192,g);fclose(g);} if(*ramj=='='){FILE*g=fopen(ramj+1,"rb");if(g){if(fread(ram,1,8192,g)==0){}fclose(g);}} else if(*ramj!='n'){ srand(atoi(ramj)); for(int i=0;i<8192;i++)ram[i]=*ramj=='z'?0:*ramj=='f'?255:rand()>>7; } } /* CLI so vale depois da instrucao seguinte */ }
    prox+=119318; frame++; if(satp||(vr[15]&16)){satp=0; for(int i=0;i<256;i++)satb[i]=vram[(vr[19]+i)&0x7fff]; if(vr[15]&1)t_ds=cyc+1400;} if(vr[5]&8)vst|=0x20; }
  long dif=0; for(u32 i=0;i<FL;i++)if(antes[i]!=flash[i])dif++;
  if(espia)fclose(espia); if(es_feito)printf("estado=%d ",es_feito); printf("quadros=%d pc=%04x cfg=%02x map=%02x aberto=%d | flash: apagar=%ld gravar=%ld bytes_mudados=%ld",frame,PC,cfg,map,ABERTO,n_erase,n_prog,dif);
  if(n_erase)printf(" apagou[%06x-%06x]",er_min,er_max+65535); if(n_prog)printf(" gravou[%06x-%06x]",pr_min,pr_max);
  printf(" cfg_ao_apagar=%d fim=%d",cfg_ap,fim); printf(" | cartao: gravacoes=%ld | cfg8=%ld | perdidas=%ld\n",n_sdw,n_cfg8,perdidas); if(getenv("SDLISTA")){ f=fopen(getenv("SDLISTA"),"w"); for(int i=0;i<nnovo;i++)fprintf(f,"%u\n",novo_l[i]); fclose(f); } if(getenv("SDGRAVA")){ f=fopen(v[2],"r+b"); for(int i=0;i<nnovo;i++){fseeko(f,(off_t)novo_l[i]*512,SEEK_SET); fwrite(novo_d[i],1,512,f);} fclose(f); } if(getenv("LIDOS")){ f=fopen(getenv("LIDOS"),"wb"); fwrite(lidos,1,8192,f); fclose(f); } if(getenv("DESPEJO")){ f=fopen(getenv("DESPEJO"),"wb"); fwrite(ram,1,8192,f); fwrite(vram,2,32768,f); fclose(f); } f=fopen(getenv("FLASH_SAIDA")?getenv("FLASH_SAIDA"):"flash-depois.bin","wb"); fwrite(flash,1,FL,f); fclose(f); return 0; }
