/* As serras do mapa: picos de rocha com neve e pinheiros no sopé. */
#include "voxel.h"
static float vn(float x,float y,int s){ int i=floorf(x),j=floorf(y); float f=x-i,g=y-j; f=f*f*(3-2*f); g=g*g*(3-2*g); return (hf(i,j,s)*(1-f)+hf(i+1,j,s)*f)*(1-g)+(hf(i,j+1,s)*(1-f)+hf(i+1,j+1,s)*f)*g; }
static float cr(float x,float y,int s){ float a=0,p=1,t=0; for(int k=0;k<5;k++){ a+=p*(1-fabsf(2*vn(x,y,s+k)-1)); t+=p; p*=0.52f; x*=2.03f; y*=2.03f; } return a/t; }
int main(int c,char**v){
	const int larg[6]={250,190,300,130,300,190}, fundo[6]={170,130,190,100,190,130}, alto[6]={128,96,142,66,150,92};
	static const int forma[12]={0,1,2,3,4,5,2,0,3,2,0,3}; for(int q=0;q<12;q++){ const int n=forma[q]; cinza=q>=9?2:q>=6; const int gelo=n>=4; mundo(larg[n]+50,fundo[n]+30,alto[n]+30); int W0=larg[n],D0=fundo[n]; rs=91+n*77; int np=n==3?2:3+n%3; float px[6],py[6],ph[6],pr[6];
		for(int i=0;i<np;i++){ px[i]=8+W0*(0.22f+0.56f*(i+0.5f)/np)+rr(-8,8); py[i]=10+D0*(0.42f+0.16f*rf()); ph[i]=alto[n]*(i==np/2?1.0f:0.55f+0.3f*rf()); pr[i]=fminf(W0*0.32f,D0*0.52f)*(0.75f+ph[i]/alto[n]*0.35f); }
		static int hh[400][400];
		for(int y=0;y<D;y++)for(int x=0;x<W;x++){ float h=0; float wx=x+(vn(x/16.0f,y/16.0f,5+n)-0.5f)*20,wy=y+(vn(x/16.0f,y/16.0f,9+n)-0.5f)*20;
			for(int i=0;i<np;i++){ float dx=(wx-px[i])/pr[i],dy=(wy-py[i])/pr[i],d=sqrtf(dx*dx+dy*dy); if(d<1){ float f=powf(1-d,1.25f)*ph[i]; float a=atan2f(dy,dx); f*=0.80f+0.34f*(cr(cosf(a)*1.7f+7*i,sinf(a)*1.7f+d*0.7f,20+n*7)-0.45f)*2*(0.3f+d); if(f>h)h=f; } }
			h+= h>3?(cr(x/30.0f,y/30.0f,40+n)-0.5f)*h*0.42f:0; float ex=(x-8-W0*0.5f)/(W0*0.5f),ey=(y-10-D0*0.5f)/(D0*0.5f),er=1-sqrtf(ex*ex+ey*ey)+(vn(x/11.0f,y/11.0f,80)-0.5f)*0.22f; float lim=er*W0*0.55f; if(h>lim)h=lim; if(h<1.5f)h=0; hh[y][x]=h; }
		float neve=alto[n]*(gelo?0.30f:0.52f);
		for(int y=1;y<D-1;y++)for(int x=1;x<W-1;x++){ int h=hh[y][x]; if(!h)continue; int decl=abs(hh[y][x+1]-hh[y][x-1])+abs(hh[y+1][x]-hh[y-1][x]); float q=h+(vn(x/6.0f,y/6.0f,60)-0.5f)*26-decl*1.7f; int m=q>neve&&n!=3&&cinza!=2?NEVE:(h<alto[n]*0.13f+vn(x/7.0f,y/7.0f,70)*9?(gelo?NEVE:RELVA):SERRA); caixa(x,y,0,x+1,y+1,h,SERRA); int esp=m==NEVE?9:(m==RELVA?14:2); caixa(x,y,h-esp>0?h-esp:0,x+1,y+1,h,m); }
		for(int i=0;i<(cinza==2?40:n==3?60:170);i++){ int x=rr(16,W0-6),y=rr(16,D0); int h=hh[y][x]; if(h<2||h>alto[n]*0.30f||rf()<0.25f)continue; int a=rr(11,17); cilindro(x,y,h,h+3,0.8f,0.8f,MADEIRA); for(int k=0;k<3;k++){ cilindro(x,y,h+2+k*a/4,h+2+k*a/4+a/2,4.3f-k*1.1f,0.5f,CIPRESTE); if(gelo)cilindro(x,y,h+4+k*a/4,h+2+k*a/4+a/2,2.6f-k*0.7f,0.5f,NEVE);} }
		int oy=alto[n]+34-D/4; Foto f=fotografar(oy,oy+D/2); gravar(v[1+q],f.cor,f.w,f.h); fprintf(stderr,"serra %d: %dx%d\n",q,f.w,f.h); free(V); }
	return 0; }
