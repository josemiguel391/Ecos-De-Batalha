/* O dragão de Vharn, esculpido em volume e fotografado na vista do jogo (arte.x = x, arte.y = y*0.5 - z).
 * Ao contrário das cidades, cada cubinho guarda para onde está virado: assim a luz corre suave nas escamas e nas asas.
 * Uso: dragao <pose> <direção 0-15> <saída.pam>
 *   pose 0-7: as oito partes de uma batida de asas · 8, 9: pousado, a respirar · 10, 11: pousado a cuspir fogo · 12: morto · 13: a dormir */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define W 420
#define D 420
#define H 230
enum { NADA, ESCAMA, VENTRE, PELE, OSSO, OLHO, LAVA, CRISTA, ESCURO, NMAT };
static const uint32_t PAL[NMAT][6] = { {0},
	{0x120e19,0x1f1929,0x332b41,0x4b4160,0x6b6083,0xa196b8},
	{0x3b1a1c,0x672f26,0x9a5234,0xc7824c,0xe8b276,0xf8dba6},
	{0x2b0b18,0x591321,0x8c2127,0xbd3b2d,0xe4683c,0xf8a55c},
	{0x5a4c44,0x8f7f69,0xbfb092,0xe2d6b6,0xf8f1dc,0xffffff},
	{0xd98a1a,0xf2b62c,0xffe25a,0xfff3a0,0xffffff,0xffffff},
	{0xc4361a,0xee6a1e,0xffa02e,0xffd25a,0xfff3b0,0xffffff},
	{0x3a0d18,0x741a20,0xab2f26,0xd9552f,0xf58b4a,0xffc684},
	{0x0c0910,0x120e18,0x1a1522,0x241d2e,0x30283c,0x40364e} };
static uint8_t *V; static int8_t *N;
#define IX(x,y,z) (((size_t)(z)*D+(y))*W+(x))
static float ca,sa; static int pose; static float X0=W/2, Y0=D/2;
static float hf(int a,int b,int c){ uint32_t h=a*374761393u+b*668265263u+c*2246822519u; h=(h^(h>>13))*1274126177u; return ((h^(h>>16))&0xffff)/65535.0f; }
/* u: para a frente, v: para o lado, z: para cima */
static void poe(float u,float v,float z,float nu,float nv,float nz,int m){
	int x=lroundf(X0+u*ca-v*sa), y=lroundf(Y0+u*sa+v*ca), k=lroundf(z); if(x<0||y<0||k<0||x>=W||y>=D||k>=H)return;
	float l=sqrtf(nu*nu+nv*nv+nz*nz)+1e-6f; size_t i=IX(x,y,k); V[i]=m; N[i*3]=127*(nu*ca-nv*sa)/l; N[i*3+1]=127*(nu*sa+nv*ca)/l; N[i*3+2]=127*nz/l; }
static void bola(float u,float v,float z,float a,float b,float c,int m){ if(z<c*0.9f&&pose>=8)z=c*0.9f;
	for(float k=-c;k<=c;k+=0.7f)for(float j=-b;j<=b;j+=0.7f)for(float i=-a;i<=a;i+=0.7f){ float q=i*i/(a*a)+j*j/(b*b)+k*k/(c*c); if(q<=1&&q>0.30f)poe(u+i,v+j,z+k,i/(a*a),j/(b*b),k/(c*c),m); } }
static void osso(float u0,float v0,float z0,float u1,float v1,float z1,float r0,float r1,int m){ float l=sqrtf((u1-u0)*(u1-u0)+(v1-v0)*(v1-v0)+(z1-z0)*(z1-z0)); int n=l/0.7f+1; for(int i=0;i<=n;i++){ float t=i/(float)n,r=r0+(r1-r0)*t; if(r<0.6f)r=0.6f; bola(u0+(u1-u0)*t,v0+(v1-v0)*t,z0+(z1-z0)*t,r,r,r,m); } }
/* curva suave por pontos: u, v, z, meia largura, meia altura */
typedef struct { float u,v,z,b,c; } P;
static P curva(const P*p,int n,float t){ float x=t*(n-1); int i=(int)x; if(i>n-2)i=n-2; float f=x-i; const P*a=&p[i>0?i-1:0],*b=&p[i],*c=&p[i+1],*d=&p[i+2<n?i+2:n-1]; P o; const float*A=(float*)a,*B=(float*)b,*C=(float*)c,*E=(float*)d; float*O=(float*)&o;
	for(int k=0;k<5;k++)O[k]=0.5f*((2*B[k])+(-A[k]+C[k])*f+(2*A[k]-5*B[k]+4*C[k]-E[k])*f*f+(-A[k]+3*B[k]-3*C[k]+E[k])*f*f*f); return o; }
static void corpo(const P*p,int n,float t0crista){ int S=900; P ant=curva(p,n,0);
	for(int s=0;s<=S;s++){ float t=s/(float)S; P c=curva(p,n,t); if(c.b<0.8f)c.b=0.8f; if(c.c<0.8f)c.c=0.8f; if(pose>=8&&c.z<c.c)c.z=c.c; float du=c.u-ant.u,dv=c.v-ant.v,dz=c.z-ant.z,l=sqrtf(du*du+dv*dv+dz*dz); if(l<1e-4f&&s)continue; if(!s){du=1;dv=dz=0;l=1;} du/=l;dv/=l;dz/=l;
		/* lado e cima, perpendiculares ao corpo */ float lu=-dv,lv=du,ll=sqrtf(lu*lu+lv*lv)+1e-5f; lu/=ll;lv/=ll; float cu=-dz*lv,cv=dz*lu,cz=du*lv-dv*lu; if(cz<0){cu=-cu;cv=-cv;cz=-cz;}
		int na=(int)((c.b+c.c)*5)+8; for(int a=0;a<na;a++){ float g=a*6.2832f/na,s1=cosf(g),c1=sinf(g); for(float r=1;r>0.62f;r-=0.8f/(c.b+1)){ float e=s1*c.b*r,h=c1*c.c*r; float ne=s1/c.b,nh=c1/c.c;
			int m=ESCAMA; if(c1<-0.42f)m=((int)(t*150)%3==0)?ESCURO:VENTRE; poe(c.u+lu*e+cu*h,c.v+lv*e+cv*h,c.z+cz*h,lu*ne+cu*nh,lv*ne+cv*nh,cz*nh,m); } }
		/* espinhos no lombo, maiores nos ombros */ int passo=S/46; if(s%passo==0&&t>0.03f&&t<0.96f){ float tam=1.6f+c.c*0.42f; for(int e=0;e<=(int)(tam*2);e++){ float f=e/(tam*2); bola(c.u+cu*(c.c+tam*f)-du*f*tam*0.9f,c.v+cv*(c.c+tam*f)-dv*f*tam*0.9f,c.z+cz*(c.c+tam*f)-dz*f*tam*0.9f,1.5f*(1-f)+0.5f,1.0f*(1-f)+0.4f,1.1f,CRISTA); } }
		ant=c; } }
static void cabeca(float u,float v,float z,float pit,float yaw,float boca,int morto){ /* pit: inclinação do focinho */
	float cp=cosf(pit),sp=sinf(pit),cy=cosf(yaw),sy=sinf(yaw);
	#define Q(f,l,h) u+((f)*cp-(h)*sp)*cy-(l)*sy, v+((f)*cp-(h)*sp)*sy+(l)*cy, z+(f)*sp+(h)*cp
	bola(Q(3,0,1),8,6.2f,5.8f,ESCAMA);                                                   /* crânio */
	for(int k=0;k<=26;k++){ float t=k/26.0f; bola(Q(6+t*19,0,0.6f-t*1.2f+(t>0.82f?0.9f:0)),3,5.0f-t*2.1f,3.4f-t*1.3f,ESCAMA); }     /* focinho */
	for(int k=0;k<=24;k++){ float t=k/24.0f; bola(Q(4+t*18,0,-3.6f-boca*t),2.6f,4.0f-t*2.0f,1.7f-t*0.5f,t<0.9f&&0?VENTRE:ESCAMA); }  /* queixo */
	if(boca>3)for(int k=0;k<=16;k++){ float t=k/16.0f; bola(Q(6+t*12,0,-1.8f-boca*t*0.5f),1.8f,2.3f-t,1.0f+t*0.6f,pose>=10&&pose<12?LAVA:CRISTA); }
	for(int s=-1;s<=1;s+=2){
		for(int k=0;k<6;k++)bola(Q(10+k*2.6f,s*(4.2f-k*0.42f),-1.8f),0.7f,0.6f,1.3f,OSSO);                            /* dentes */
		for(int k=0;k<=34;k++){ float t=k/34.0f; bola(Q(-1-t*24,s*(4.2f+t*6.5f),4+t*7-t*t*t*5),2.3f*(1-t)+0.6f,2.2f*(1-t)+0.6f,2.2f*(1-t)+0.6f,OSSO); } /* chifres */
		for(int k=0;k<=14;k++){ float t=k/14.0f; bola(Q(-1-t*11,s*(5.4f+t*5.5f),0.5f-t*1.5f),1.4f*(1-t)+0.4f,1.2f*(1-t)+0.4f,1.4f*(1-t)+0.4f,OSSO); }      /* chifres pequenos */
		for(int k=0;k<=8;k++)bola(Q(3+k*1.1f,s*4.6f,4.2f-k*0.12f),1.3f,1.2f,1.1f,ESCAMA);                             /* sobrolho */
		if(!morto){ bola(Q(8.6f,s*4.9f,2.0f),1.7f,1.0f,1.2f,OLHO); } else bola(Q(8.6f,s*4.9f,2.0f),1.7f,1.0f,0.6f,ESCURO);
		bola(Q(25,s*1.5f,1.4f),1.0f,0.8f,0.8f,ESCURO); } }
/* uma asa: ombro, cotovelo, pulso e quatro dedos. A pele estica entre os dedos e faz bicos na ponta. */
static float A1,A2,FECHA,ERGUE,PU,PZ,PB; static int LADO;
static void lugar(float s,float c,float*o){ /* ponto da asa aberta (s: para fora, c: para a frente) -> corpo */
	float x=s,sv=0,sz=0; float s1=52; float a=A1; float r1=x<s1?x:s1; sv+=cosf(a)*r1; sz+=sinf(a)*r1; if(x>s1){ float res=x-s1; int n=8; for(int i=0;i<n;i++){ float t=(i+0.5f)/n; float g=A1+(A2-A1)*(t*(res/80.0f)*1.6f>1?1:t*(res/80.0f)*1.6f); sv+=cosf(g)*res/n; sz+=sinf(g)*res/n; } }
	o[0]=PU+c-ERGUE*sz*0.25f; o[1]=LADO*(PB+sv); o[2]=PZ+sz; }
static void asa(int lado,int morto){ LADO=lado; float f=FECHA;
	float sh[2]={0,0},co[2]={24-6*f,-13-10*f},pu[2]={52-22*f,13+4*f}; float T[4][2]={{126,-4},{113,-42},{86,-68},{52,-76}}; const float F[4][2]={{58,-62},{50,-70},{42,-74},{33,-72}}; for(int i=0;i<4;i++)for(int k=0;k<2;k++)T[i][k]+= (F[i][k]-T[i][k])*f; float an[2]={3,-52};
	float a[3],b[3];
	/* pele entre dedos */
	for(int i=0;i<4;i++){ const float*t0=T[i],*t1=i<3?T[i+1]:an; int n=170; for(int g=0;g<=n;g++){ float t=g/(float)n, bico=0.17f*sinf(3.1416f*t); float ex=t0[0]+(t1[0]-t0[0])*t, ey=t0[1]+(t1[1]-t0[1])*t; float ix=pu[0],iy=pu[1]; if(i==3){ /* do braço para o corpo */ if(t<0.45f){ float q=t/0.45f; ix=pu[0]+(co[0]-pu[0])*q; iy=pu[1]+(co[1]-pu[1])*q; } else { float q=(t-0.45f)/0.55f; ix=co[0]+(sh[0]-co[0])*q; iy=co[1]+(sh[1]-co[1])*q; } }
			ex+=(ix-ex)*bico; ey+=(iy-ey)*bico; float L=hypotf(ex-ix,ey-iy); int m=L/0.55f+1; for(int k=0;k<=m;k++){ float r=k/(float)m; float p[3],pa[3],pb[3]; float s0=ix+(ex-ix)*r,c0=iy+(ey-iy)*r; lugar(s0,c0,p); lugar(s0+1.5f,c0,pa); lugar(s0,c0+1.5f,pb); float ventre=sinf(3.1416f*t)*r*4.5f; float du[3]={pa[0]-p[0],pa[1]-p[1],pa[2]-p[2]},dv[3]={pb[0]-p[0],pb[1]-p[1],pb[2]-p[2]};
					float nx=du[1]*dv[2]-du[2]*dv[1],ny=du[2]*dv[0]-du[0]*dv[2],nz=du[0]*dv[1]-du[1]*dv[0]; if(nz<0){nx=-nx;ny=-ny;nz=-nz;} float cur=cosf(3.1416f*t)*0.55f*r; float z=p[2]-ventre; if(pose>=8&&z<1)z=1; poe(p[0]+0,p[1],z,nx+cur*2.0f,ny+cur*lado*1.2f,nz,r>0.975f&&t>0.03f&&t<0.97f?CRISTA:PELE); poe(p[0],p[1],z-1,nx+cur*2.0f,ny+cur*lado*1.2f,nz,PELE); } } }
	#define LIG(p,q,r0,r1,mm) lugar((p)[0],(p)[1],a); lugar((q)[0],(q)[1],b); osso(a[0],a[1],a[2]+0.6f,b[0],b[1],b[2]+0.6f,r0,r1,mm);
	for(int i=0;i<4;i++){ LIG(pu,T[i],1.9f,0.7f,ESCAMA) }
	LIG(sh,co,5.2f,3.6f,ESCAMA) LIG(co,pu,3.5f,2.5f,ESCAMA)
	float ga[2]={pu[0]+3,pu[1]+11}; LIG(pu,ga,1.8f,0.6f,OSSO) (void)morto; }
static void pata(float u,float v,float z,float ju,float jv,float jz,float pu,float pv,float pz,float g){ osso(u,v,z,ju,jv,jz,g*1.55f,g,ESCAMA); osso(ju,jv,jz,pu,pv,pz+2.5f,g,g*0.62f,ESCAMA); bola(pu+1.5f,pv,pz+2,g*0.9f,g*0.75f,1.9f,ESCAMA); for(int k=-1;k<=1;k++)osso(pu+3,pv+k*2.5f,pz+1.8f,pu+8.5f,pv+k*3.6f,pz+0.8f,1.4f,0.5f,OSSO); }
static void dragao(void){ float F=pose*6.2832f/8;
	if(pose<8){ float s=cosf(F), z=92-7*sinf(F+0.4f), o=sinf(F-0.8f)*5; /* a voar */
		P p[]={ {-124,10*sinf(F),z-8+o*1.6f,1.2f,1.2f},{-98,7*sinf(F+0.9f),z-6+o,2.8f,2.6f},{-68,3*sinf(F+1.6f),z-3+o*0.4f,5.0f,5.0f},{-40,0,z-1,8.6f,8.8f},{-14,0,z,10.6f,11.6f},{10,0,z+1,13.6f,15.0f},{28,0,z+4,11.0f,12.0f},{42,0,z+10,7.4f,8.2f},{55,0,z+17,5.6f,6.2f},{68,0,z+20,5.0f,5.4f},{80,0,z+18,5.0f,5.0f} };
		corpo(p,11,0); cabeca(82,0,z+19,-0.18f,0,pose==2?3:1.2f,0);
		for(int k=-1;k<=1;k++)osso(-122,10*sinf(F),z-8+o*1.6f,-140+abs(k)*5,10*sinf(F)+k*8,z-9+o*1.8f,1.6f,0.7f,CRISTA);
		for(int l=-1;l<=1;l+=2){ pata(-24,l*8,z-6,-40,l*13,z-13,-56,l*12,z-17,4.6f); pata(20,l*9,z-7,14,l*14,z-18,2,l*13,z-20,3.6f); }
		A1=0.16f+0.62f*s; A2=A1+0.50f*cosf(F-1.35f)-0.10f; FECHA=0.10f+0.16f*(sinf(F)<0?-sinf(F):0); ERGUE=0; PU=22; PZ=z+7; PB=7; for(int l=-1;l<=1;l+=2)asa(l,0); }
	else if(pose<12){ float r=pose==9?1.2f:0; int f=pose>=10; float b=pose==11?9:7;
		P p[]={ {-104,48,2,1.2f,1.2f},{-96,26,3,2.8f,2.6f},{-74,8,6,5.2f,5.0f},{-46,0,17,8.6f,8.6f},{-20,0,27,10.8f,11.4f},{6,0,33+r*0.6f,14.0f+r*0.4f,15.6f+r},{24,0,41+r,11.2f,12.4f},{35,0,54+r,7.8f,8.4f},{f?48:38,0,f?66:70+r,5.8f,6.2f},{f?62:47,0,f?68:82+r,5.0f,5.4f},{f?72:60,0,f?64:86+r,5.0f,5.0f} };
		corpo(p,11,0); cabeca(f?74:62,0,f?64:86+r,f?-0.38f:-0.24f,0,f?b:(pose==9?2:1.2f),0);
		osso(-104,48,2,-104,66,2,1.6f,0.7f,CRISTA); osso(-104,48,2,-114,60,2,1.6f,0.7f,CRISTA); osso(-104,48,2,-92,62,2,1.6f,0.7f,CRISTA);
		for(int l=-1;l<=1;l+=2){ pata(-24,l*9,24,-12,l*17,15,-24,l*17,0,6.0f); pata(18,l*10,30,8,l*18,18,24,l*18,0,4.8f); }
		A1=0.98f+(f?0.1f:0)+r*0.02f; A2=A1-0.55f+(f?0.25f:0); FECHA=f?0.42f:0.62f; ERGUE=1; PU=12; PZ=44; PB=8; for(int l=-1;l<=1;l+=2)asa(l,0); }
	else if(pose==12){ P p[]={ {-112,-26,2,1.2f,1.2f},{-92,-6,3,2.8f,2.6f},{-68,6,5,5.2f,4.8f},{-42,4,8,9.0f,8.0f},{-14,0,10,12.0f,10.2f},{10,0,12,15.0f,12.2f},{30,2,10,11.4f,9.4f},{46,10,7,7.6f,6.8f},{58,22,6,5.8f,5.6f},{66,36,5,5.0f,5.0f},{72,46,5,5.0f,4.6f} };
		corpo(p,11,0); cabeca(73,49,5,-0.02f,0.9f,5,1); for(int l=-1;l<=1;l+=2){ pata(-24,l*10,8,-28,l*22,7,-42,l*28,0,5.4f); pata(18,l*11,9,26,l*22,7,36,l*25,0,4.4f); } A1=0.05f;A2=-0.06f;FECHA=0.22f;ERGUE=0;PU=14;PZ=14;PB=9; asa(1,1); FECHA=0.42f; asa(-1,1); }
	else { P p[]={ {40,52,2,1.2f,1.2f},{16,58,3,2.8f,2.6f},{-16,54,5,5.0f,4.6f},{-42,34,8,8.6f,7.8f},{-40,4,10,11.4f,10.0f},{-16,-16,12,14.4f,12.4f},{12,-16,11,11.0f,9.6f},{32,-4,8,7.4f,7.0f},{40,12,6,5.6f,5.6f},{38,26,5,5.0f,4.8f},{34,34,5,5.0f,4.6f} };
		corpo(p,11,0); cabeca(33,37,5,-0.02f,2.3f,0.8f,1); pata(-6,-26,8,8,-34,8,20,-32,0,4.6f); A1=0.62f;A2=-0.35f;FECHA=0.92f;ERGUE=1;PU=-8;PZ=18;PB=14; asa(-1,0); PB=-4; asa(1,0); } }
int main(int n,char**v){ pose=atoi(v[1]); int d=atoi(v[2]); ca=cosf(d*0.3927f); sa=sinf(d*0.3927f); V=calloc((size_t)W*D*H,1); N=calloc((size_t)W*D*H*3,1); dragao();
	int IW=W,IH=D/2+H; uint8_t*I=calloc(IW*IH*4,1); float*Z=malloc(sizeof(float)*IW*IH); uint8_t*M=calloc(IW*IH,1); float sx=-0.52f,sy=0.30f,sz=0.80f; { float l=sqrtf(sx*sx+sy*sy+sz*sz); sx/=l;sy/=l;sz/=l; }
	for(int py=0;py<IH;py++)for(int px=0;px<IW;px++){ int i=py*IW+px; Z[i]=-1e9f; float oy=py-H; /* arte y = y*0.5 - z */ int hit=0;
		for(float y=D-1;y>=0;y-=0.5f){ float z=y*0.5f-oy; if(z>=H)continue; if(z<0)break; int k=(int)z,yy=(int)y; size_t q=IX(px,yy,k); if(!V[q])continue; int m=V[q]; float nx=N[q*3]/127.0f,ny=N[q*3+1]/127.0f,nz=N[q*3+2]/127.0f;
			float li=nx*sx+ny*sy+nz*sz; int som=0; if(m!=LAVA&&m!=OLHO){ float ax=px+nx*2.5f,ay=yy+ny*2.5f,az=k+nz*2.5f; for(int s=3;s<150;s++){ int a=ax+sx*s*1.0f,b=ay+sy*s*1.0f,c=az+sz*s*1.0f; if(a<0||b<0||a>=W||b>=D||c>=H)break; if(c>=0&&V[IX(a,b,c)]){som=1;break;} } }
			float t; if(m==PELE){ t=2.15f+li*2.0f-(som?1.0f:0); } else t=1.0f+li*3.2f-(som?(li>0?li*2.3f:0)+0.35f:0); if(m==ESCAMA)t+=(((int)(px*0.5f+k*0.5f)+(int)(yy*0.5f-k*0.5f))&1)*0.42f+(hf(px/2,yy/2,k/2)-0.5f)*0.5f; if(m==OLHO||m==LAVA)t=2+(hf(px,yy,k))*1.6f; if(m==OSSO)t+=0.7f;
			t+=(((px+py)&1)?0.13f:-0.13f); int L=t<0?0:t>5?5:(int)t; uint32_t c=PAL[m][L]; I[i*4]=c>>16;I[i*4+1]=c>>8;I[i*4+2]=c;I[i*4+3]=255; Z[i]=y+z*2; M[i]=m; hit=1; break; }
		if(!hit){ float y=oy*2; if(oy>=0&&y<D){ int som=0; for(int s=1;s<240;s++){ int a=px+sx*s,b=y+sy*s,c=sz*s; if(a<0||b<0||a>=W||b>=D||c>=H)break; if(V[IX(a,b,c)]){som=1;break;} } if(som){ I[i*4]=16;I[i*4+1]=20;I[i*4+2]=30;I[i*4+3]=pose<8?70:96; } } } }
	/* contorno: à volta de tudo, e onde uma parte passa à frente de outra */
	uint8_t*O=malloc(IW*IH*4); memcpy(O,I,IW*IH*4); for(int py=1;py<IH-1;py++)for(int px=1;px<IW-1;px++){ int i=py*IW+px; int v4[4]={i-1,i+1,i-IW,i+IW}; if(!M[i]){ for(int k=0;k<4;k++)if(M[v4[k]]){ O[i*4]=14;O[i*4+1]=9;O[i*4+2]=16;O[i*4+3]=255; break; } } else for(int k=0;k<4;k++)if(M[v4[k]]&&Z[v4[k]]>Z[i]+14){ O[i*4]=O[i*4]*0.38f;O[i*4+1]=O[i*4+1]*0.36f;O[i*4+2]=O[i*4+2]*0.42f; break; } }
	FILE*f=fopen(v[3],"wb"); fprintf(f,"P7\nWIDTH %d\nHEIGHT %d\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",IW,IH); fwrite(O,4,IW*IH,f); fclose(f); printf("%d %d\n",(int)X0,(int)(H+Y0*0.5f)); return 0; }
