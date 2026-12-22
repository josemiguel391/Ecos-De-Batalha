/* A chuva a escavar o relevo do mundo: cada gota desce a encosta, arranca terra onde corre depressa e larga-a onde abranda.
   uso: erosao larg alt gotas entrada.raw saida.raw caudal.raw   (floats; altura < 0 = mar) */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static uint32_t r=2463534242u; static float rf(void){ r^=r<<13; r^=r>>17; r^=r<<5; return (r>>8)/16777216.0f; }
static float *h; static int W,H;
int main(int c,char**v){ W=atoi(v[1]);H=atoi(v[2]); long N=atol(v[3]); size_t n=(size_t)W*H; h=malloc(n*4); float*o=malloc(n*4),*q=calloc(n,4); FILE*f=fopen(v[4],"rb"); if(fread(h,4,n,f)!=n)return 1; fclose(f); memcpy(o,h,n*4);
	enum{R=2}; float pes[25]; int des[25],np=0; float s=0; for(int y=-R;y<=R;y++)for(int x=-R;x<=R;x++){ float d=R+0.6f-sqrtf(x*x+y*y); if(d>0){pes[np]=d;des[np++]=y*W+x;s+=d;} } for(int i=0;i<np;i++)pes[i]/=s;
	for(long g=0;g<N;g++){ float x=4+rf()*(W-9),y=4+rf()*(H-9),dx=0,dy=0,vel=1,ag=1,sed=0; if(h[(int)y*W+(int)x]<=0)continue;
		for(int k=0;k<90;k++){ int i=x,j=y; size_t p=(size_t)j*W+i; float u=x-i,w=y-j,a=h[p],b=h[p+1],e=h[p+W],d=h[p+W+1]; float gx=(b-a)*(1-w)+(d-e)*w,gy=(e-a)*(1-u)+(d-b)*u,z=a*(1-u)*(1-w)+b*u*(1-w)+e*(1-u)*w+d*u*w;
			dx=dx*0.12f-gx*0.88f; dy=dy*0.12f-gy*0.88f; float l=sqrtf(dx*dx+dy*dy); if(l<1e-6f)break; dx/=l;dy/=l; x+=dx;y+=dy; if(x<4||y<4||x>W-5||y>H-5)break;
			i=x;j=y;u=x-i;w=y-j; size_t p2=(size_t)j*W+i; float z2=h[p2]*(1-u)*(1-w)+h[p2+1]*u*(1-w)+h[p2+W]*(1-u)*w+h[p2+W+1]*u*w,dz=z2-z; q[p]+=ag;
			if(z2<=0)break; float cap=fmaxf(-dz,0.004f)*vel*ag*7.0f; float ux=x-dx-(int)(x-dx),uy=y-dy-(int)(y-dy);
			if(sed>cap||dz>0){ float t=dz>0?fminf(dz,sed):(sed-cap)*0.28f; sed-=t; h[p]+=t*(1-ux)*(1-uy);h[p+1]+=t*ux*(1-uy);h[p+W]+=t*(1-ux)*uy;h[p+W+1]+=t*ux*uy; }
			else { float t=fminf((cap-sed)*0.30f,-dz); for(int m=0;m<np;m++)h[p+des[m]]-=t*pes[m]; sed+=t; }
			vel=sqrtf(fmaxf(0,vel*vel-dz*3.5f)); if(vel>6)vel=6; ag*=0.985f; } }
	/* caudal final: quanta água passa em cada ponto, do mais alto para o mais baixo */
	f=fopen(v[5],"wb"); fwrite(h,4,n,f); fclose(f); f=fopen(v[6],"wb"); fwrite(q,4,n,f); fclose(f); return 0; }
