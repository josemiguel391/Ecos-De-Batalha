/* A Torre de Aldermar: a capital, construída em cubinhos. Ver ferramentas/gerar_imagens.py */
#include "voxel.h"
#define N1 24      /* altura do 1.º patamar (bairro alto) */
#define N2 62      /* altura do rochedo da cidadela */
static uint8_t ocup[520][520];
static int chao(int x,int y){ for(int z=H-1;z>0;z--)if(em(x,y,z-1))return z; return 0; }
static float poli(const float(*p)[2],int n,float x,float y){ /* distância com sinal: >0 dentro */
	float d=1e9; int dentro=0; for(int i=0,j=n-1;i<n;j=i++){ float ax=p[j][0],ay=p[j][1],bx=p[i][0],by=p[i][1],ex=bx-ax,ey=by-ay;
		float t=((x-ax)*ex+(y-ay)*ey)/(ex*ex+ey*ey); t=t<0?0:t>1?1:t; float qx=x-ax-ex*t,qy=y-ay-ey*t,q=sqrtf(qx*qx+qy*qy); if(q<d)d=q;
		if((ay>y)!=(by>y)&&x<(bx-ax)*(y-ay)/(by-ay)+ax)dentro=!dentro; } return dentro?d:-d; }
static void ameias_circ(float cx,float cy,int z,float r,int m){ for(int y=cy-r-1;y<=cy+r+1;y++)for(int x=cx-r-1;x<=cx+r+1;x++){ float q=sqrtf((x-cx)*(x-cx)+(y-cy)*(y-cy)); if(q<=r&&q>r-2.6f){ poe(x,y,z,m);poe(x,y,z+1,m); int s=(int)floorf((atan2f(y-cy,x-cx)+3.15f)*r/2.6f); if(s%2==0){poe(x,y,z+2,m);poe(x,y,z+3,m);poe(x,y,z+4,m);} } } }
static void remate(float cx,float cy,int z){ cilindro(cx,cy,z,z+3,1.4f,1.4f,OURO); cilindro(cx,cy,z+3,z+9,0.6f,0.4f,OURO); }
/* torre redonda com coroa saída, ameias e cone azul */
static void torre(float cx,float cy,int z0,int h,float r,int cone){
	cilindro(cx,cy,z0,z0+6,r+1.6f,r+0.6f,PEDRA); cilindro(cx,cy,z0,z0+h,r,r,PEDRA);
	cilindro(cx,cy,z0+h-5,z0+h,r+0.4f,r+2.4f,PEDRA); ameias_circ(cx,cy,z0+h,r+2.4f,PEDRA);
	int y=(int)(cy+r); janela(cx-1,y-0,z0+h/2,2,5,rf()<0.6f); if(h>40)janela(cx-1,y,z0+h*3/4-1,2,5,rf()<0.6f);
	if(cone){ cilindro(cx,cy,z0+h,z0+h+5,r-1.5f,r-1.5f,PEDRA); cilindro(cx,cy,z0+h+5,z0+h+5+cone,r+1.0f,0.4f,AZUL); remate(cx,cy,z0+h+5+cone-1); } }
static void casa(int x,int y,int w,int d,int hp,int eixo,int tel){ int z=chao(x+w/2,y+d/2); caixa(x,y,z,x+w,y+d,z+hp,REBOCO);
	/* vigas na frente */ int f=y+d-1; for(int i=0;i<w;i++){poe(x+i,f,z+hp-1,MADEIRA);poe(x+i,f,z+hp/2,MADEIRA);} for(int k=0;k<hp;k++){poe(x,f,z+k,MADEIRA);poe(x+w-1,f,z+k,MADEIRA);if(w>13)poe(x+w/2,f,z+k,MADEIRA);}
	int px=x+2+rr(0,w/3); caixa(px,f,z,px+3,f+1,z+5,MADEIRA); poe(px+1,f,z+1,ESCURO);poe(px+1,f,z+2,ESCURO);poe(px+1,f,z+3,ESCURO);
	janela(x+w-5,f,z+hp/2+2,2,3,rf()<0.55f); if(w>13)janela(x+3,f,z+hp/2+2,2,3,rf()<0.55f); if(px<x+w-9)janela(x+w-5,f,z+2,2,2,rf()<0.5f);
	telhado(x,y,x+w,y+d,z+hp,0.95f,eixo,tel,REBOCO); if(eixo)janela(x+w/2-1,f,z+hp+1,2,3,rf()<0.5f);
	if(rf()<0.55f){ int cx=x+rr(2,w-4),cy=y+d/3; int t=chao(cx,cy); caixa(cx,cy,t-3,cx+3,cy+3,t+5,PEDRA); caixa(cx+1,cy+1,t+4,cx+2,cy+2,t+5,ESCURO); } }
static int livre(int x,int y,int w,int d,int folga){ for(int b=y-folga;b<y+d+folga;b++)for(int a=x-folga;a<x+w+folga;a++) if(a<0||b<0||a>=W||b>=D||ocup[b][a])return 0; return 1; }
static void ocupa(int x,int y,int w,int d){ for(int b=y;b<y+d;b++)for(int a=x;a<x+w;a++) if(a>=0&&b>=0&&a<W&&b<D)ocup[b][a]=1; }
static void arvore(int x,int y,int cip){ int z=chao(x,y); if(cip){ cilindro(x,y,z,z+3,0.8f,0.8f,MADEIRA); cilindro(x,y,z+2,z+20,3.2f,0.5f,CIPRESTE);} else { cilindro(x,y,z,z+5,1,1,MADEIRA); elips(x,y,z+9,5.2f,5.2f,5,COPA); elips(x-2,y+2,z+11,3.5f,3.5f,3,COPA);} }
static void pendao(int x,int y,int z,int w,int h){ for(int k=0;k<h;k++)for(int i=0;i<w;i++){ if(k<2&&abs(2*i-w+1)>=w-2+2*k-1)continue; int cruz=(abs(2*i-w+1)<=1&&k>2)||(k>h-7&&k<h-4&&i>0&&i<w-1); poe(x+i,y,z+k,(i==0||i==w-1||k==h-1||cruz)?OURO:AZUL);} }
/* os Guardiões: dois cavaleiros de pedra apoiados na espada, muito maiores do que faria sentido */
static void guardiao(float x,float y,int z){
	caixa(x-15,y-12,z,x+15,y+12,z+5,ROCHA); caixa(x-13,y-10,z+5,x+13,y+10,z+16,PEDRA); caixa(x-14,y-11,z+16,x+14,y+11,z+19,PEDRA); pendao(x-4,y+10,z+6,9,10);
	int b=z+19;
	/* manto e pernas */ cilindro(x,y-1,b,b+30,10,7,COBRE); for(int s=-1;s<=1;s+=2){ cilindro(x+s*4.2f,y+6,b,b+24,3.4f,3.2f,COBRE); elips(x+s*4.2f,y+8,b+1.5f,3.4f,4.5f,2.5f,COBRE); elips(x+s*4.2f,y+8,b+13,2.8f,2.4f,2.6f,COBRE);}
	/* saiote, peito, ombros */ cilindro(x,y+1,b+22,b+30,9,7.2f,COBRE); elips(x,y+1,b+38,9,6.5f,10,COBRE); for(int s=-1;s<=1;s+=2){ elips(x+s*10,y+1,b+43,4.8f,5,4.4f,COBRE); 
	/* braços até ao punho */ for(int k=0;k<14;k++)elips(x+s*(11-k*0.68f),y+2+k*0.75f,b+40-k*0.75f,2.7f,2.7f,2.7f,COBRE);} 
	cilindro(x,y+1,b+30,b+32,8,8,OURO);
	/* elmo com crista */ elips(x,y+2,b+53,5,5.4f,6.2f,COBRE); caixa(x-3,y+7,b+52,x+4,y+9,b+53,ESCURO); caixa(x,y+7,b+48,x+1,y+9,b+57,COBRE); for(int k=-6;k<=5;k++)caixa(x-1,y+2+k,b+58-(k*k)/9,x+1,y+3+k,b+63-(k*k)/7,AZUL);
	/* espada de ponta no chão */ caixa(x-1,y+13,b-1,x+2,y+15,b+27,BRANCO); caixa(x-6,y+13,b+27,x+7,y+15,b+29,OURO); caixa(x-1,y+13,b+29,x+2,y+15,b+34,MADEIRA); elips(x+0.5f,y+14,b+35,1.8f,1.8f,1.8f,OURO); }

int main(int c,char**v){
	mundo(456,440,300);
	const float cx=228;
	const float M[12][2]={{48,150},{70,86},{136,46},{cx,30},{320,46},{386,86},{408,150},{404,244},{362,318},{cx+40,350},{cx-40,350},{94,318}};
	const float MM[13][2]={{48,150},{70,86},{136,46},{cx,30},{320,46},{386,86},{408,150},{404,244},{362,318},{cx+40,350},{cx-40,350},{94,318},{52,244}};
	(void)M;
	const float P1[8][2]={{104,150},{130,90},{cx,66},{326,90},{352,150},{330,216},{cx,240},{126,216}};
	const float P2[8][2]={{150,132},{172,98},{cx,84},{284,98},{306,132},{288,166},{cx,178},{168,166}};
	for(int y=0;y<D;y++)for(int x=0;x<W;x++){ float r=(hf(x/7,y/7,1)-0.5f)*3; float d0=poli(MM,13,x,y);
		if(d0>-30+r)caixa(x,y,0,x+1,y+1,1,d0>-26+r?AGUA:ROCHA);
		if(d0>-5)caixa(x,y,0,x+1,y+1,4,ROCHA);
		if(d0>0)caixa(x,y,3,x+1,y+1,5,CALCADA);
		if(d0<=-26+r&&d0>-32+r)caixa(x,y,0,x+1,y+1,3,ROCHA);
		if(d0<0)ocup[y][x]=1;
		float d1=poli(P1,8,x,y); if(d1>-6){ int z=d1>=0?N1:(int)(5+(N1-5)*(1+d1/6)*0.0f); if(d1>=0)caixa(x,y,4,x+1,y+1,z,d1<5?PEDRA:CALCADA); ocup[y][x]=1; }
		float d2=poli(P2,8,x,y); if(d2>-14){ float f=1+d2/14; if(f>1)f=1; int z=N1+(int)((N2-N1)*(f>=1?1:(0.0f+f*0.72f+(hf(x/6,y/8,5)-0.5f)*0.30f))); if(z>N2)z=N2; if(z>N1)caixa(x,y,N1,x+1,y+1,z,f>=1?(d2<4?PEDRA:CALCADA):ROCHA); } }
	/* parapeitos dos patamares */
	for(int y=0;y<D;y++)for(int x=0;x<W;x++){ float d1=poli(P1,8,x,y),d2=poli(P2,8,x,y); if(d1>=0&&d1<3)caixa(x,y,N1,x+1,y+1,N1+3+(((x+y)/4)%2?3:0),PEDRA); if(d1>=-1.6f&&d1<0)caixa(x,y,N1-3,x+1,y+1,N1,PEDRA); if(d2>=0&&d2<3)caixa(x,y,N2,x+1,y+1,N2+3+(((x+y)/4)%2?3:0),PEDRA); if(d2>=-1.6f&&d2<0)caixa(x,y,N2-3,x+1,y+1,N2,PEDRA); }
	/* torres dos patamares */
	for(int i=0;i<8;i++){ if(i!=6)torre(P1[i][0],P1[i][1],4,N1+18,7,15); if(i!=6)torre(P2[i][0],P2[i][1],N1,N2-N1+16,6,14); }

	/* muralha de fora, com caminho de ronda */
	for(int y=0;y<D;y++)for(int x=0;x<W;x++){ float d=poli(MM,13,x,y); if(d>=0&&d<9){ int z=26; caixa(x,y,2,x+1,y+1,z,PEDRA); if(d<2.6f){ int s=((int)(atan2f(y-190,x-cx)*62))&3; caixa(x,y,z,x+1,y+1,z+(s<2?6:2),PEDRA);} ocup[y][x]=1; } if(d>=-1.6f&&d<0)caixa(x,y,20,x+1,y+1,25,PEDRA); if(d<14&&d>=9)ocup[y][x]=1; }
	for(int i=0;i<13;i++){ if(i==9||i==10)continue; torre(MM[i][0],MM[i][1],0,46,12,24); ocupa(MM[i][0]-15,MM[i][1]-15,30,30); }
	/* a porta: duas torres grandes, corpo ao meio, arco, grade e pendões */
	caixa(cx-24,332,2,cx+24,356,46,PEDRA); for(int x=cx-24;x<cx+24;x++)if(((x-(int)cx+24)/3)%2==0){caixa(x,353,46,x+1,356,51,PEDRA);} 
	telhado(cx-16,334,cx+16,350,50,0.9f,0,AZUL,PEDRA); caixa(cx-16,334,46,cx+16,350,50,PEDRA);
	for(int k=0;k<26;k++){ int l=k<17?9:(int)(sqrtf(fmaxf(0,81-(k-17)*(k-17)*1.0f))); caixa(cx-l,326,4+k,cx+l,358,5+k,NADA); for(int x=cx-l;x<cx+l;x++){ if(((x-(int)cx)&3)==0||k%5==0)poe(x,350,4+k,MADEIRA); else for(int y=338;y<348;y++)poe(x,y,4+k,ESCURO);} }
	for(int k=0;k<28;k++){ int l=k<17?9:(int)(sqrtf(fmaxf(0,81-(k-17)*(k-17)*1.0f))); if(k<27){ poe(cx-l-1,355,4+k,BRANCO);poe(cx+l,355,4+k,BRANCO);} }
	for(int i=0;i<5;i++)janela(cx-18+i*8,355,37,3,6,1);
	for(int s=-1;s<=1;s+=2){ torre(cx+s*34,350,0,62,14,32); pendao(cx+s*34-4,364,22,9,26); }
	ocupa(cx-52,300,104,70);
	/* ponte de três arcos sobre o fosso */
	for(int y=350;y<412;y++){ caixa(cx-15,y,6,cx+15,y+1,9,CALCADA); int arco=((y-352)%20); int z0=(arco>3&&arco<16)?0:0; caixa(cx-15,y,z0,cx+15,y+1,6,(y>396)?ROCHA:PEDRA); caixa(cx-15,y,9,cx-12,y+1,13+((y/4)%2?2:0),PEDRA); caixa(cx+12,y,9,cx+15,y+1,13+((y/4)%2?2:0),PEDRA);} 
	for(int y=412;y<424;y++)caixa(cx-13,y,0,cx+13,y+1,(424-y)*9/12,CALCADA);
	guardiao(cx-40,404,0); guardiao(cx+40,404,0);

	/* avenida e escadarias */
	ocupa(cx-15,214,30,130); 
	for(int k=0;k<N1-5;k++)caixa(cx-13,238,5,cx+13,238+(N1-5-k)*2,N1-k,(k/2)%2?ROCHA:CALCADA);
	caixa(cx-13,226,N1,cx+13,240,N1+8,NADA); for(int s=-1;s<=1;s+=2){ torre(cx+s*20,240,4,N1+22,7,16); for(int k=0;k<36;k++)caixa(cx+s*14-1,240+k,5,cx+s*14+2,241+k,N1+4-k/2,PEDRA); }
	caixa(cx-13,234,N1+16,cx+13,240,N1+22,PEDRA); for(int x=cx-13;x<cx+13;x++)if((x/3)%2)caixa(x,238,N1+22,x+1,240,N1+25,PEDRA); pendao(cx-4,240,N1+9,9,13);
	for(int k=0;k<N2-N1;k++){ int yy=176+(N2-N1-k)*1.05f; caixa(cx-9,166,N1,cx+9,yy,N2-k,(k/2)%2?ROCHA:CALCADA); caixa(cx-11,166,N1,cx-9,yy,N2-k+3,PEDRA); caixa(cx+9,166,N1,cx+11,yy,N2-k+3,PEDRA); }
	caixa(cx-9,164,N2,cx+9,180,N2+8,NADA);

	/* ---- a cidadela ---- */
	int z=N2;
	/* paço: ala comprida atrás e duas alas com empena para a frente */
	caixa(166,104,z,290,126,z+26,PEDRA); telhado(166,104,290,126,z+26,1.15f,0,AZUL,PEDRA); for(int i=0;i<15;i++)janela(170+i*8,125,z+12,3,8,rf()<0.7f);
	for(int s=-1;s<=1;s+=2){ int x=cx+s*44-10; caixa(x,112,z,x+20,144,z+30,PEDRA); telhado(x,112,x+20,144,z+30,1.35f,1,AZUL,PEDRA); janela(x+8,143,z+31,4,6,1); for(int i=0;i<3;i++){janela(x+3+i*6,143,z+16,2,8,1);janela(x+3+i*6,143,z+5,2,5,rf()<0.5f);} remate(x+10,143,z+44); }
	/* a Torre: base com contrafortes, fuste, galeria, lanterna, agulha */
	int q=23; caixa(cx-q-3,100,z,cx+q+3,150,z+10,PEDRA); caixa(cx-q,102,z,cx+q,148,z+92,PEDRA);
	for(int s=-1;s<=1;s+=2)for(int t=0;t<2;t++){ float tx=cx+s*q,ty=t?148:102; cilindro(tx,ty,z,z+104,6.5f,6,PEDRA); cilindro(tx,ty,z+100,z+106,6.2f,8,PEDRA); ameias_circ(tx,ty,z+106,8,PEDRA); cilindro(tx,ty,z+106,z+110,5,5,PEDRA); cilindro(tx,ty,z+110,z+134,7.4f,0.4f,AZUL); remate(tx,ty,z+133); janela(tx-1,ty+6,z+78,2,6,1); janela(tx-1,ty+6,z+46,2,6,1); }
	for(int k=0;k<4;k++){ int zz=z+30+k*17; caixa(cx-q,148,zz-3,cx+q,150,zz-1,PEDRA); for(int i=-1;i<=1;i++)janela(cx-2+i*11,147,zz+1,4,10,rf()<0.8f); }
	/* portal com rosácea */ for(int k=0;k<20;k++){ int l=k<12?7:(int)sqrtf(fmaxf(0,50-(k-12)*(k-12))); caixa(cx-l-2,148,z+k,cx+l+2,151,z+k+1,PEDRA); caixa(cx-l,150,z+k,cx+l,151,z+k+1,k<14?MADEIRA:LUZ);} 
	caixa(cx-q-3,99,z+92,cx+q+3,151,z+97,PEDRA); for(int y=99;y<151;y++)for(int x=cx-q-3;x<cx+q+3;x++){ int b=(x<cx-q||x>=cx+q||y<102||y>=148); if(b&&((x+y)/3)%2)caixa(x,y,z+97,x+1,y+1,z+102,PEDRA); }
	pendao(cx-8,152,z+50,17,42); caixa(cx-10,150,z+91,cx+11,153,z+93,OURO);
	cilindro(cx,125,z+97,z+140,16.5f,15.5f,PEDRA); for(int i=-2;i<=2;i++){ float a=i*0.55f; int x=cx+sinf(a)*16; int y=125+cosf(a)*16; for(int k=0;k<17;k++)for(int j=-1;j<=1;j++)for(int e=-2;e<=1;e++)if(em(x+j,y+e,z+112+k))poe(x+j,y+e,z+112+k,LUZ); }
	cilindro(cx,125,z+138,z+143,15.5f,19,PEDRA); ameias_circ(cx,125,z+143,19,PEDRA); for(int i=0;i<8;i++){ float a=i*0.7854f+0.39f; cilindro(cx+sinf(a)*16.5f,125+cosf(a)*16.5f,z+143,z+156,1.6f,1.6f,PEDRA); cilindro(cx+sinf(a)*16.5f,125+cosf(a)*16.5f,z+156,z+166,2.6f,0.3f,OURO);} 
	cilindro(cx,125,z+143,z+150,12.5f,12.5f,PEDRA); cilindro(cx,125,z+150,z+206,14.5f,1.2f,AZUL); for(int k=0;k<3;k++)cilindro(cx,125,z+158+k*15,z+160+k*15,14.5f-13.3f*(8+k*15)/56+0.8f,14.5f-13.3f*(9+k*15)/56+0.8f,OURO);
	elips(cx,125,z+208,4,4,4,OURO); cilindro(cx,125,z+211,z+226,1.2f,0.4f,OURO); caixa(cx-4,124,z+217,cx+5,126,z+219,OURO);
	fprintf(stderr,"topo z=%d\n",z+226);

	/* ---- bairro alto: catedral à esquerda, observatório à direita ---- */
	{ int x=132,y=158,zz=N1; /* nave com cumeeira para o fundo */ caixa(x+4,y,zz,x+30,y+42,zz+24,PEDRA); telhado(x+4,y,x+30,y+42,zz+24,1.2f,1,AZUL,PEDRA);
	  for(int k=0;k<200;k++){ float a=k*0.0314f; for(float r=0;r<6;r+=0.5f)poe(x+17+cosf(a)*r,y+41,zz+25+sinf(a)*r,r>5?OURO:((int)(a*8/6.28f*2)%2||r<1.5f?LUZ:VIDRO)); }
	  for(int k=0;k<13;k++){ int l=k<8?4:(int)sqrtf(fmaxf(0,17-(k-8)*(k-8))); caixa(x+17-l,y+41,zz+k,x+17+l,y+42,zz+k+1,MADEIRA);} 
	  for(int s=0;s<2;s++){ int tx=x+s*26-1; caixa(tx,y+30,zz,tx+10,y+44,zz+46,PEDRA); caixa(tx-1,y+29,zz+44,tx+11,y+45,zz+47,PEDRA); janela(tx+3,y+43,zz+31,4,10,1); janela(tx+4,y+43,zz+14,2,8,1); piramide(tx-1,y+29,tx+11,y+45,zz+47,28,AZUL); remate(tx+5,y+37,zz+73);} }
	{ int x=304,y=176,zz=N1; caixa(x-22,y-14,zz,x+22,y+16,zz+16,PEDRA); for(int i=0;i<6;i++){janela(x-19+i*7,y+15,zz+4,3,8,1);} caixa(x-23,y-15,zz+16,x+23,y+17,zz+18,PEDRA); cilindro(x,y,zz+18,zz+28,16,16,PEDRA); cilindro(x,y,zz+27,zz+29,17,17,OURO);
	  for(int k=0;k<17;k++)cilindro(x,y,zz+29+k,zz+30+k,sqrtf(289-k*k)*0.95f,sqrtf(289-k*k)*0.95f,COBRE); remate(x,y,zz+45);
	  /* o óculo gigante a espreitar o céu */ for(int k=0;k<26;k++){ elips(x-2-k*0.55f,y+9+k*0.55f,zz+36+k*0.62f,k>20?4.2f:3.1f,3.1f,k>20?4.2f:3.1f,k%9==0?MADEIRA:OURO);} }
	ocupa(120,150,60,60); 
	for(int i=0;i<14;i++){ int x=cx+(i%2?1:-1)*(22+ (i/2)*4), y=196+ (i/2)*3; if(poli(P1,8,x,y)>7&&abs(x-(int)cx)>20)arvore(x,y,1); }
	/* casas nobres do bairro alto */
	{ int hx[]={118,120,318,326}, hy[]={128,146,128,146}; for(int i=0;i<4;i++)casa(hx[i],hy[i],15,14,13,i%2,AZUL); }

	/* ---- baixa ---- */
	/* fonte e bancas do mercado na praça da entrada */
	{ int fx=cx-46,fy=296; cilindro(fx,fy,5,8,9,9,BRANCO); cilindro(fx,fy,7,8,7.4f,7.4f,AGUA); cilindro(fx,fy,7,15,1.6f,1.2f,PEDRA); cilindro(fx,fy,14,16,4,4,BRANCO); cilindro(fx,fy,16,17,3,3,AGUA); elips(fx,fy,19,1.6f,1.6f,2.4f,OURO); ocupa(fx-13,fy-13,26,26); }
	{ int cor[]={TELHA,AZUL,OURO,BRANCO}; for(int i=0;i<6;i++){ int x=cx+24+(i%3)*14,y=286+(i/3)*18; for(int a=0;a<2;a++)for(int b=0;b<2;b++)caixa(x+a*9,y+b*7,5,x+a*9+1,y+b*7+1,13,MADEIRA); for(int k=0;k<10;k++)caixa(x+k,y-1,13,x+k+1,y+9,14,(k/2)%2?BRANCO:cor[i%4]); caixa(x+1,y+4,5,x+9,y+8,9,MADEIRA); caixa(x+2,y+5,9,x+8,y+7,10,i%2?TELHA:COPA);} ocupa(cx+20,280,48,36); }
	rs=777; int nc=0; int tel[]={TELHA,TELHA,TELHA,TELHA,AZUL,COLMO};
	/* casas alinhadas em fiadas, de trás para a frente, deixando ruas */
	for(int y=52;y<330;y+=rr(21,23)){ for(int x=56;x<400;){ int w=rr(13,19),d=rr(13,16); if(livre(x,y,w,d,1)){ casa(x,y,w,d,rr(11,16),rf()<0.42f,tel[rr(0,5)]); ocupa(x,y,w,d); nc++; x+=w+rr(1,5);} else x+=2; } }
	for(int i=0;i<9000;i++){ int x=rr(56,396),y=rr(50,325),w=rr(10,14),d=rr(10,12); if(livre(x,y,w,d,1)){ casa(x,y,w,d,rr(9,13),i&1,tel[rr(0,5)]); ocupa(x,y,w,d); nc++; } }
	for(int i=0;i<900;i++){ int x=rr(60,396),y=rr(60,330); if(livre(x-4,y-4,8,8,0)&&chao(x,y)==5&&rf()<0.25f){ arvore(x,y,0); ocupa(x-7,y-7,14,14);} }
	fprintf(stderr,"casas %d\n",nc);
	int oy=N2+230-62; Foto f=fotografar(oy,oy+220); gravar(v[1],f.cor,f.w,f.h); gravar(v[2],f.luz,f.w,f.h); fprintf(stderr,"%dx%d oy=%d pe=(%g,%g)\n",f.w,f.h,oy,cx,oy+424*0.5); return 0; }
