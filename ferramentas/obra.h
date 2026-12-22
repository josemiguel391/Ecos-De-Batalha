/* Peças de construção que todas as cidades usam. */
#include "voxel.h"
static int MUR=PEDRA,TET=AZUL,REM=OURO; /* pedra, telhado e remates do estilo em uso */
static uint8_t ocup[520][520];
static int chao(int x,int y){ for(int z=H-1;z>0;z--)if(em(x,y,z-1))return z; return 0; }
static float poli(const float(*p)[2],int n,float x,float y){ /* distância com sinal: >0 dentro */
	float d=1e9; int dentro=0; for(int i=0,j=n-1;i<n;j=i++){ float ax=p[j][0],ay=p[j][1],bx=p[i][0],by=p[i][1],ex=bx-ax,ey=by-ay;
		float t=((x-ax)*ex+(y-ay)*ey)/(ex*ex+ey*ey); t=t<0?0:t>1?1:t; float qx=x-ax-ex*t,qy=y-ay-ey*t,q=sqrtf(qx*qx+qy*qy); if(q<d)d=q;
		if((ay>y)!=(by>y)&&x<(bx-ax)*(y-ay)/(by-ay)+ax)dentro=!dentro; } return dentro?d:-d; }
static void ameias_circ(float cx,float cy,int z,float r,int m){ for(int y=cy-r-1;y<=cy+r+1;y++)for(int x=cx-r-1;x<=cx+r+1;x++){ float q=sqrtf((x-cx)*(x-cx)+(y-cy)*(y-cy)); if(q<=r&&q>r-2.6f){ poe(x,y,z,m);poe(x,y,z+1,m); int s=(int)floorf((atan2f(y-cy,x-cx)+3.15f)*r/2.6f); if(s%2==0){poe(x,y,z+2,m);poe(x,y,z+3,m);poe(x,y,z+4,m);} } } }
static void remate(float cx,float cy,int z){ cilindro(cx,cy,z,z+3,1.4f,1.4f,REM); cilindro(cx,cy,z+3,z+9,0.6f,0.4f,REM); }
/* torre redonda com coroa saída, ameias e cone azul */
static void torre(float cx,float cy,int z0,int h,float r,int cone){
	cilindro(cx,cy,z0,z0+6,r+1.6f,r+0.6f,MUR); cilindro(cx,cy,z0,z0+h,r,r,MUR);
	cilindro(cx,cy,z0+h-5,z0+h,r+0.4f,r+2.4f,MUR); ameias_circ(cx,cy,z0+h,r+2.4f,MUR);
	int y=(int)(cy+r); janela(cx-1,y-0,z0+h/2,2,5,rf()<0.6f); if(h>40)janela(cx-1,y,z0+h*3/4-1,2,5,rf()<0.6f);
	if(cone){ cilindro(cx,cy,z0+h,z0+h+5,r-1.5f,r-1.5f,MUR); cilindro(cx,cy,z0+h+5,z0+h+5+cone,r+1.0f,0.4f,TET); remate(cx,cy,z0+h+5+cone-1); } }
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
typedef float P2[2];
static int CX=0,FY=0; /* meio e linha da frente (onde fica a porta) */
#define PARA_TUDO for(int y=0;y<D;y++)for(int x=0;x<W;x++)
static void chapa(const P2*p,int n,int z0,int z1,int lado,int cima,float ruga){ PARA_TUDO{ float d=poli(p,n,x,y)+(hf(x/6,y/6,z1)-0.5f)*ruga; if(d>=0)caixa(x,y,z0,x+1,y+1,z1,d<3?lado:cima); } }
static void escarpa(const P2*p,int n,int z0,int z1,float larg,int m){ PARA_TUDO{ float d=poli(p,n,x,y); if(d<0&&d>-larg){ float f=(1+d/larg)*0.72f+(hf(x/6,y/8,5)-0.5f)*0.3f; int z=z0+(z1-z0)*f; if(z>z0)caixa(x,y,z0,x+1,y+1,z,m);} } }
static void muro(const P2*p,int n,int z0,int z1,float esp,int m,int dente){ PARA_TUDO{ float d=poli(p,n,x,y); if(d>=0&&d<esp){ caixa(x,y,z0,x+1,y+1,z1,m); if(d<2.6f)caixa(x,y,z1,x+1,y+1,z1+((((int)(atan2f(y-D*0.45f,x-W*0.5f)*60))&3)<2?dente:1),m); } if(d>-4&&d<esp+5)ocup[y][x]=1; } }
static void fora_ocupado(const P2*p,int n){ PARA_TUDO if(poli(p,n,x,y)<0)ocup[y][x]=1; }
static void oct(P2*p,float cx,float cy,float a,float b,int n,float rot){ for(int i=0;i<n;i++){ float t=rot+i*6.28318f/n; p[i][0]=cx+cosf(t)*a; p[i][1]=cy+sinf(t)*b; } }
/* telhado curvo do Oriente: beirais que se levantam nos cantos */
static void curvo(int x0,int y0,int x1,int y1,int z,int alt,int m){ float mx=(x0+x1-1)/2.0f,my=(y0+y1-1)/2.0f,a=(x1-x0)/2.0f,b=(y1-y0)/2.0f;
	for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++){ float u=fabsf(x-mx)/a,v=fabsf(y-my)/b,q=u>v?u:v; int h=z+alt*powf(1-q,1.55f)+5.0f*powf(u*v,5)+0.5f; caixa(x,y,h-1,x+1,y+1,h+2,(u>0.93f||v>0.93f)?OURO:m); caixa(x,y,z,x+1,y+1,h,m); } }
static void arv(int x,int y,int t){ int z=chao(x,y);
	if(t==0)arvore(x,y,0); else if(t==1)arvore(x,y,1);
	else if(t==2){ cilindro(x,y,z,z+7,1.3f,1,MADEIRA); elips(x,y,z+11,6.5f,6,5,FLOR); elips(x-3,y+2,z+13,4,4,3.5f,FLOR); elips(x+4,y+1,z+10,3.5f,3.5f,3,FLOR); }
	else if(t==3){ for(int k=0;k<15;k++)elips(x+k*k*0.012f,y,z+k,1.3f,1.3f,1,MADEIRA); for(int i=0;i<8;i++){ float a=i*0.785f; for(int k=0;k<9;k++)elips(x+2.7f+cosf(a)*k,y+sinf(a)*k,z+16+k*0.45f-k*k*0.12f,1.2f,1.3f,0.8f,FOLHA);} }
	else if(t==4){ cilindro(x,y,z,z+4,1,1,MADEIRA); for(int k=0;k<4;k++){ cilindro(x,y,z+3+k*5,z+10+k*5,6-k*1.3f,0.8f,CIPRESTE); cilindro(x,y,z+7+k*5,z+10+k*5,3.4f-k*0.7f,0.6f,NEVE);} }
	else { for(int k=0;k<14;k++)elips(x+(k>7?(k-7)*0.5f:0),y,z+k,1.2f,1.2f,1,NEGRO); for(int s=-1;s<=1;s+=2)for(int k=0;k<8;k++)elips(x+s*k*0.8f,y+k*0.2f,z+8+k,0.8f,0.8f,0.8f,NEGRO);} }
static void arco(int cx,int y0,int y1,int z,int l,int h,int grade){ for(int k=0;k<h;k++){ int q=k<h-l?l:(int)sqrtf(fmaxf(0,l*l-(k-h+l)*(k-h+l))); caixa(cx-q,y0,z+k,cx+q,y1,z+k+1,NADA); for(int x=cx-q;x<cx+q;x++){ caixa(x,y0,z+k,x+1,y0+3,z+k+1,ESCURO); if(((x-cx)&3)==0||k%5==0)poe(x,y0+4,z+k,grade);} } }
static void escadaria(int cx,int l,int y0,int z0,int z1,int m1,int m2){ for(int k=0;k<z1-z0;k++)caixa(cx-l,y0,z0,cx+l,y0+(z1-z0-k)*2,z1-k,(k/2)%2?m1:m2); }
/* só o centro da cidade: tira tudo o que ficar fora deste contorno (as casas e as muralhas são peças soltas, ver pecas.c) */
static int SO=0; static float CMY=0,CRX=0,CRY=0;
static void corta(const P2*p,int n,float margem){ if(!SO)return; float x0=1e9,x1=-1e9,y0=1e9,y1=-1e9; for(int i=0;i<n;i++){ x0=fminf(x0,p[i][0]);x1=fmaxf(x1,p[i][0]);y0=fminf(y0,p[i][1]);y1=fmaxf(y1,p[i][1]);}
	PARA_TUDO{ if(poli(p,n,x,y)<-margem+(rs2(x/9.0f,y/9.0f,77)-0.5f)*5){ for(int z=0;z<H;z++)poe(x,y,z,NADA); } else { int m=0; for(int z=0;z<9&&!m;z++)m=em(x,y,z); if(m)for(int z=0;z<8&&!em(x,y,z);z++)poe(x,y,z,m==AGUA?ROCHA:m); } }
	CMY=(y0+y1)/2; CRX=(x1-x0)/2+margem*0.7f; CRY=(y1-y0)/2+margem*0.7f; FY=(int)(y1+margem); }
static void saida(Foto*f,char**v,int oy,float my,float rx,float ry){ if(SO){my=CMY;rx=CRX;ry=CRY;} gravar(v[2],f->cor,f->w,f->h); gravar(v[3],f->luz,f->w,f->h); printf("%d %d 0 %g %g %g\n",CX,oy+FY/2,my-FY,rx,ry); }
