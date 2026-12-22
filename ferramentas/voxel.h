/* Um pequeno motor de "cubinhos": constrói-se em volume e fotografa-se na mesma vista do jogo,
 * de cima e inclinada (arte.x = x, arte.y = y*0.5 - z), com sol a poente, sombras e contornos.
 * As cores são escolhidas de paletas de 5 tons, para sair pixel art e não uma imagem 3D. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { NADA, PEDRA, ROCHA, AZUL, TELHA, REBOCO, MADEIRA, OURO, AGUA, RELVA, COPA, CALCADA, VIDRO, LUZ, COBRE, NEVE, ESCURO, BRANCO, COLMO, CIPRESTE, SERRA, NEGRO, CARMIM, MARMORE, AREIA, FLOR, LAVA, JADE, OSSO, ARDOSIA, RUNA, FOLHA, TDOURO, NMAT };
static const uint32_t PAL[NMAT][5] = {
	{0,0,0,0,0},
	{0x4b4552,0x746b6e,0x9d928b,0xc6baa6,0xe9dfc9},
	{0x35323c,0x504a53,0x6d6568,0x8c827d,0xb0a596},
	{0x14213f,0x1c3363,0x274d8c,0x3c6fb8,0x79aee6},
	{0x4e1f22,0x7a3029,0xa84a35,0xca6c46,0xe69b69},
	{0x775f52,0xa1876a,0xcab187,0xe6d3a6,0xf8ecd2},
	{0x2c1f21,0x4a3226,0x6c4930,0x8f6643,0xb48c5d},
	{0x6b4519,0xa06e22,0xd29b34,0xf4cb5c,0xfff2b0},
	{0x173a55,0x1f4c69,0x2b6785,0x4590a0,0xa8dcd6},
	{0x244c3e,0x356c42,0x3e7a42,0x4c8944,0x6da24a},
	{0x17322f,0x1f4b38,0x2f6b3d,0x4d8c43,0x82b550},
	{0x5a4d49,0x7a6a5d,0x998772,0xb8a688,0xd3c5a5},
	{0x1d1a2b,0x2a2740,0x3a3a5c,0x55608a,0x8fa6c8},
	{0xd98a3a,0xe9a647,0xf6c661,0xfbdc86,0xfff2bd},
	{0x173a42,0x25585c,0x3a8079,0x5fae97,0x9bdcc0},
	{0x6d7fa6,0x98a9c8,0xc3d0e2,0xe4ecf4,0xffffff},
	{0x17121a,0x1d1720,0x231c25,0x2c2430,0x3a3040},
	{0x8a8598,0xb0aab4,0xd2cccd,0xebe6de,0xffffff},
	{0x5c4427,0x856736,0xae8d4b,0xd0b266,0xecd694},
	{0x122a2c,0x183d33,0x235239,0x36703f,0x5a9349},
	{0x2f2f42,0x4a4858,0x6a6470,0x8f8584,0xb9aa9c},
	{0x16141c,0x25222c,0x38343f,0x514b56,0x766c74},
	{0x2e0f17,0x54161d,0x842626,0xb0392f,0xdc6a4c},
	{0x6e7390,0x9ea3b8,0xcccdd6,0xebe8e2,0xffffff},
	{0x6b4a35,0x9a7048,0xc89a5e,0xe6c081,0xf9e3ae},
	{0x7a3658,0xb0557c,0xdc83a2,0xf4b0c2,0xffe0e4},
	{0xa82a14,0xe0531a,0xff8a26,0xffc04a,0xfff0a0},
	{0x123b34,0x1c5f4c,0x2f8a66,0x57b98a,0xa6e6bd},
	{0x5e5348,0x94876f,0xc4b799,0xe6dcc0,0xfbf6e4},
	{0x1b2230,0x2b3547,0x3f4d63,0x5a6b84,0x8698ae},
	{0x1d5f8a,0x2f9ac4,0x5cd0ea,0xa2f0fa,0xe6ffff},
	{0x3c4a1e,0x5c6e28,0x82923a,0xa9b454,0xd2d684},
	{0x5f3617,0x91571d,0xc08129,0xe0a63a,0xf7d374},
};

/* na terra queimada a relva é cinza e as árvores estão chamuscadas */
static int cinza=0,pano=0; /* pano: nos navios, FLOR é vela lisa */
static const uint32_t PAL_CINZA[2][5]={{0x29262d,0x3a3539,0x474143,0x57504d,0x6e6259},{0x17151a,0x211e23,0x2f2a2e,0x423b3c,0x5b5150}};
static const uint32_t PAL_SECA[3][5]={{0x8a6238,0xab7f48,0xc99b5c,0xdcb575,0xefd29a},{0x3c4426,0x55602f,0x6f7a3c,0x8c9450,0xb0b46e},{0x4d3328,0x704b38,0x94674a,0xb98a62,0xddb287}}; /* cinza=2: serras do deserto */
static uint32_t tom(int m,int L){ if(cinza==2){ if(m==RELVA)return PAL_SECA[0][L]; if(m==COPA||m==CIPRESTE)return PAL_SECA[1][L]; if(m==SERRA||m==ROCHA)return PAL_SECA[2][L]; return PAL[m][L]; } if(cinza&&m==RELVA)return PAL_CINZA[0][L]; if(cinza&&(m==COPA||m==CIPRESTE))return PAL_CINZA[1][L]; return PAL[m][L]; }
static int W, D, H;
static uint8_t *V;
#define IX(x,y,z) (((size_t)(z)*D+(y))*W+(x))
static inline int em(int x,int y,int z){ return (x<0||y<0||z<0||x>=W||y>=D||z>=H)?0:V[IX(x,y,z)]; }
static inline void poe(int x,int y,int z,int m){ if(x>=0&&y>=0&&z>=0&&x<W&&y<D&&z<H) V[IX(x,y,z)]=m; }
static void mundo(int w,int d,int h){ W=w;D=d;H=h;V=calloc((size_t)w*d*h,1); }
static uint32_t hs(int a,int b,int c){ uint32_t h=a*374761393u+b*668265263u+c*2246822519u; h=(h^(h>>13))*1274126177u; return h^(h>>16); }
static float hf(int a,int b,int c){ return (hs(a,b,c)&0xffff)/65535.0f; }
static uint32_t rs=12345; static uint32_t rn(void){ rs^=rs<<13; rs^=rs>>17; rs^=rs<<5; return rs; }
static int rr(int a,int b){ return a+(int)(rn()%(uint32_t)(b-a+1)); }
static float rf(void){ return (rn()&0xffff)/65536.0f; }

static void caixa(int x0,int y0,int z0,int x1,int y1,int z1,int m){ for(int z=z0;z<z1;z++)for(int y=y0;y<y1;y++)for(int x=x0;x<x1;x++)poe(x,y,z,m); }
static void cilindro(float cx,float cy,int z0,int z1,float r0,float r1,int m){
	for(int z=z0;z<z1;z++){ float r=r0+(r1-r0)*(z-z0)/(float)(z1-z0>1?z1-z0-1:1); if(r<0.35f)r=0.35f;
		for(int y=cy-r-1;y<=cy+r+1;y++)for(int x=cx-r-1;x<=cx+r+1;x++) if((x-cx)*(x-cx)+(y-cy)*(y-cy)<=r*r)poe(x,y,z,m);} }
static void elips(float cx,float cy,float cz,float a,float b,float c,int m){
	for(int z=cz-c-1;z<=cz+c+1;z++)for(int y=cy-b-1;y<=cy+b+1;y++)for(int x=cx-a-1;x<=cx+a+1;x++){
		float q=(x-cx)*(x-cx)/(a*a)+(y-cy)*(y-cy)/(b*b)+(z-cz)*(z-cz)/(c*c); if(q<=1)poe(x,y,z,m);} }
/* telhado de duas águas; eixo 0: cumeeira ao longo de x (vê-se a água da frente); 1: ao longo de y (vê-se a empena) */
static void telhado(int x0,int y0,int x1,int y1,int z,float incl,int eixo,int m,int empena){
	int vao=eixo?(x1-x0):(y1-y0); float meio=vao/2.0f; int alt=(int)(meio*incl)+1, gr=(int)ceilf(1/incl)+1; if(gr<2)gr=2;
	for(int k=0;k<=alt;k++){ int rec=(int)(k/incl);
		if(eixo){ for(int y=y0-1;y<y1+1;y++)for(int x=x0-1+rec;x<x1+1-rec;x++){ int borda=(x<x0-1+rec+gr||x>=x1+1-rec-gr||k>=alt-1); poe(x,y,z+k,borda?m:((y<y0||y>=y1)?NADA:empena)); } }
		else { for(int y=y0-1+rec;y<y1+1-rec;y++)for(int x=x0-1;x<x1+1;x++){ int borda=(y<y0-1+rec+gr||y>=y1+1-rec-gr||k>=alt-1); poe(x,y,z+k,borda?m:((x<x0||x>=x1)?NADA:empena)); } } } }
static void piramide(int x0,int y0,int x1,int y1,int z,int alt,int m){ float mx=(x1-x0)/2.0f,my=(y1-y0)/2.0f;
	for(int k=0;k<alt;k++){ float f=k/(float)alt; caixa(x0+mx*f,y0+my*f,z+k,ceilf(x1-mx*f),ceilf(y1-my*f),z+k+1,m);} }

/* janela na face virada a sul de um volume cuja última linha é y */
static void janela(int x,int y,int z,int w,int h,int acesa){ for(int k=0;k<h;k++)for(int i=0;i<w;i++){ if(w>2&&k==h-1&&(i==0||i==w-1))continue; poe(x+i,y,z+k,acesa?LUZ:VIDRO);} }

static float rs2(float x,float y,int s){ int i=floorf(x),j=floorf(y); float f=x-i,g=y-j; f=f*f*(3-2*f); g=g*g*(3-2*g); return (hf(i,j,s)*(1-f)+hf(i+1,j,s)*f)*(1-g)+(hf(i,j+1,s)*(1-f)+hf(i+1,j+1,s)*f)*g; }
/* ---- fotografia ---- */
typedef struct { uint8_t *cor,*luz; int w,h; } Foto;
static float LX=-0.62f,LY=0.42f,LZ=0.66f;
static int sombra(float x,float y,float z){ for(int i=0;i<520;i++){ x+=LX;y+=LY;z+=LZ; if(z>=H||x<0||x>=W||y>=D)return 0; if(em((int)x,(int)y,(int)z))return 1;} return 0; }
static Foto fotografar(int oy,int alt){
	Foto f; f.w=W; f.h=alt; f.cor=calloc((size_t)W*alt,4); f.luz=calloc((size_t)W*alt,4);
	float *prof=malloc(sizeof(float)*W*alt); uint8_t *mt=calloc((size_t)W*alt,1); int8_t *nv=calloc((size_t)W*alt,1);
	for(int sy=0;sy<alt;sy++)for(int sx=0;sx<W;sx++){
		size_t p=(size_t)sy*W+sx; prof[p]=-1e9; int hx=0,hy=-1,hz=0,m=0;
		for(int y=D-1;y>=0;y--){ int z=(int)floorf(y*0.5f+oy-sy); if(z>=H)continue; if(z<0)break; m=em(sx,y,z); if(m){hx=sx;hy=y;hz=z;break;} }
		if(!m){ /* chão vazio: só recebe a sombra */
			float gy=(sy-oy)*2.0f; if(gy>=0&&gy<D&&sombra(sx,gy,0)){ uint8_t*c=f.cor+p*4; c[0]=10;c[1]=22;c[2]=34;c[3]=92; } continue; }
		float nx=0,ny=0,nz=0; int oc=0; const int R=2;
		for(int c=-R;c<=R;c++)for(int b=-R;b<=R;b++)for(int a=-R;a<=R;a++) if(em(hx+a,hy+b,hz+c)){nx-=a;ny-=b;nz-=c;}
		for(int c=1;c<=8;c+=2)for(int b=-2;b<=8;b+=2)for(int a=-7;a<=7;a+=2) oc+=em(hx+a,hy+b,hz+c)?1:0;
		float n=sqrtf(nx*nx+ny*ny+nz*nz)+1e-4f; nx/=n;ny/=n;nz/=n;
		float dif=nx*LX+ny*LY+nz*LZ; if(dif<0)dif=0;
		int s=sombra(hx+nx*2.0f,hy+ny*2.0f+0.5f,hz+nz*2.0f+0.5f);
		float ao=1.0f-oc/(4.0f*6*8); float I=0.16f+0.24f*ao+(s?0.0f:0.62f*dif);
		int frente=ny>nz;
		/* texturas */
		float t=0;
		if(m==PEDRA||m==ROCHA||m==NEGRO||m==AREIA||m==MARMORE){ if(m==MARMORE){ t-=0.03f; if(frente){ if(hz%6==0)t-=0.07f; else if((hx+(hz/6)*5)%11==0)t-=0.05f; if(hf((hx+(hz/6)*5)/11,hz/6,hy/9)<0.2f)t-=0.09f; } } else  if(frente){ int fi=hz/5; if(hz%5==0)t-=0.09f; else if((hx+fi*5)%10==0)t-=0.08f; if(hf(( hx+fi*5)/10,fi,hy/9)>0.8f)t+=0.07f; else if(hf((hx+fi*5)/10,fi,hy/9)<0.13f)t-=0.07f; }
			if(m==ROCHA){ t+=(hf(hx/5,hy/6,hz/4)-0.5f)*0.24f; } }
		else if(m==SERRA){ t+=(hf(hx/4,hy/5,hz/3)-0.5f)*0.18f-0.07f; if((hz+(int)(hf(hx/6,3,3)*6))%11<2)t-=0.08f; if(hf(hx/9,hy/9,hz/7)>0.82f)t-=0.1f; }
		else if(m==AZUL||m==TELHA||m==COLMO||m==CARMIM||m==ARDOSIA||m==JADE||m==TDOURO){ if(hz%3==0)t-=0.10f; else if((hx+(hz/3)*2)%4==0)t-=0.05f; if(hf(hx/3,hz/3,hy/12)>0.88f)t+=0.09f; }
		else if(m==CALCADA){ if((hy/4+hx/5)%2)t-=0.03f; if(hf(hx/3,hy/4,7)>0.86f)t+=0.07f; if(hf(hx/3,hy/4,9)>0.9f)t-=0.08f; }
		else if(m==FLOR&&pano){ t+=(hf(hx/5,hy/5,hz/4)-0.5f)*0.07f; }
		else if(m==COPA||m==CIPRESTE||m==FLOR||m==FOLHA){ t+=(hf(hx/2,hy/3,hz/2)-0.5f)*0.30f; }
		else if(m==RELVA){ t+=(hf(hx/2,hy/3,1)-0.5f)*0.14f-0.17f; }
		else if(m==AGUA){ float q=hf(hx/9+(hy/3)%3,hy/3,3); t+=q>0.86f?0.30f:(q>0.7f?0.10f:0); I=0.30f+(s?-0.14f:0.06f); }
		else if(m==NEVE||m==BRANCO){ t+=0.05f; }
		else if(m==LUZ||m==RUNA||m==LAVA){ I=0.62f; if(m==LAVA)t+=(hf(hx/4,hy/5,hz/4)-0.6f)*0.7f; }
		int L=(int)floorf((I+t)*5.15f); if(m==AZUL&&L>3)L=hf(hx/4,hz/3,hy/9)>0.72f?4:3; if((m==BRANCO||m==MARMORE&&!frente&&hf(hx/3,hy/4,2)>0.3f)&&L>3)L=3; if((m==JADE||m==TDOURO||m==CARMIM)&&L>3&&hf(hx/4,hz/3,hy/9)<0.6f)L=3; if(L<0)L=0; if(L>4)L=4;
		uint32_t c=tom(m,L); uint8_t*o=f.cor+p*4; o[0]=c>>16;o[1]=c>>8;o[2]=c;o[3]=255; prof[p]=hy; mt[p]=m; nv[p]=L;
		if(m==LUZ||m==RUNA||m==LAVA){ uint8_t*g=f.luz+p*4; g[0]=m==RUNA?90:255;g[1]=m==LUZ?196:(m==RUNA?210:96);g[2]=m==LUZ?104:(m==RUNA?255:36);g[3]=255; }
	}
	/* contornos: à volta de tudo o que está à frente de outra coisa */
	uint8_t *cp=malloc((size_t)W*alt*4); memcpy(cp,f.cor,(size_t)W*alt*4);
	for(int y=0;y<alt;y++)for(int x=0;x<W;x++){ size_t p=(size_t)y*W+x; int viz=0; float mais=-1e9; int fm=0;
		const int dx[4]={1,-1,0,0},dy[4]={0,0,1,-1};
		for(int k=0;k<4;k++){ int a=x+dx[k],b=y+dy[k]; if(a<0||b<0||a>=W||b>=alt)continue; size_t q=(size_t)b*W+a; if(!mt[q])continue; viz=1; if(prof[q]>mais){mais=prof[q];fm=mt[q];} }
		if(!viz)continue; uint8_t*o=cp+p*4;
		if(!mt[p]){ if(fm!=RELVA&&fm!=AGUA&&fm!=CALCADA&&fm!=NEVE&&fm!=AREIA){o[0]=0x23;o[1]=0x1c;o[2]=0x24;o[3]=255;} continue; }
		if(mais-prof[p]>9){ int m=mt[p],L=nv[p]-2; if(L<0)L=0; uint32_t c=tom(m,L); float g=mais-prof[p]>30?0.55f:0.8f; o[0]=(c>>16)*g;o[1]=((c>>8)&255)*g;o[2]=(c&255)*g; }
	}
	memcpy(f.cor,cp,(size_t)W*alt*4); free(cp);free(prof);free(mt);free(nv); return f; }
static void gravar(const char*nome,uint8_t*d,int w,int h){ FILE*f=fopen(nome,"wb"); fprintf(f,"P7\nWIDTH %d\nHEIGHT %d\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",w,h); fwrite(d,4,(size_t)w*h,f); fclose(f); }
