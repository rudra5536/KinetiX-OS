// KinetiX Velocity / offscreen OpenGL compatibility profile test.
// Minimal Linux EGL and GL declarations to build without development headers.
#define _GNU_SOURCE
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <math.h>
#include <time.h>
typedef void *Handle;
extern Handle eglGetDisplay(Handle), eglCreateContext(Handle,Handle,Handle,const int*),eglCreatePbufferSurface(Handle,Handle,const int*);
extern unsigned eglInitialize(Handle,int*,int*), eglBindAPI(unsigned), eglChooseConfig(Handle,const int*,Handle*,int,int*),eglMakeCurrent(Handle,Handle,Handle,Handle),eglGetError(void);
extern const unsigned char *glGetString(unsigned);
extern unsigned glGetError(void);
extern void glClearColor(float,float,float,float),glClear(unsigned),glEnable(unsigned),glMatrixMode(unsigned),glLoadIdentity(void),glFrustum(double,double,double,double,double,double),glTranslatef(float,float,float),glRotatef(float,float,float,float),glPushMatrix(void),glPopMatrix(void),glBegin(unsigned),glColor3f(float,float,float),glVertex3f(float,float,float),glEnd(void),glReadPixels(int,int,int,int,unsigned,unsigned,void*);
enum { W=400,H=400 };
static unsigned char pix[W*H*3];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
static void tile(float x,float y,float r,float z,float c){
    glBegin(7);
    for(int i=0;i<4;i++){
        float a=x+(i==1||i==2?r:-r), b=y+(i>=2?r:-r);
        float k=c*(.78f+.16f*b-.06f*a);
        glColor3f(.035f+k*.13f,.08f+k*.70f,.13f+k*.86f);
        glVertex3f(a,b,z);
    }
    glEnd();
}
static void draw(float angle){
    glClear(0x4100);glLoadIdentity();
    glTranslatef(0,0,-5.4f);
    glRotatef(24+8*sinf(angle*.0174533f),1,0,0);
    glRotatef(angle,0,1,0);
    for(int f=0;f<6;f++){
        glPushMatrix();
        if(f<4)glRotatef(90*f,0,1,0);
        else glRotatef(f==4?90:-90,1,0,0);
        tile(0,0,1,1,0);
        for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)
            tile(i*.65f,j*.65f,.307f,1.004f,.43f+.10f*f+.07f*(i+j+2));
        glPopMatrix();
    }
    glReadPixels(0,0,W,H,0x80e0,0x1401,pix); // BGR, bottom-up BMP
}
static int publish(unsigned n,double fps,const char *gpu){
    unsigned char h[54]={'B','M'};
    uint32_t size=54+sizeof pix;
    memcpy(h+2,&size,4);h[10]=54;h[14]=40;h[26]=1;h[28]=24;
    memcpy(h+18,&(int){W},4);memcpy(h+22,&(int){H},4);
    FILE *fp=fopen("frame.tmp","wb");
    if(!fp || fwrite(h,1,54,fp)!=54 || fwrite(pix,1,sizeof pix,fp)!=sizeof pix || fclose(fp))return 0;
    if(rename("frame.tmp",n%2?"1.bmp":"0.bmp"))return 0;
    fp=fopen("info.tmp","w");
    if(!fp)return 0;
    fprintf(fp,"%u\n%.1f\n%s\n",n,fps,gpu);
    return !fclose(fp)&&!rename("info.tmp","info.txt");
}
int main(int argc,char **argv){
    int cfg[]={0x3033,1,0x3040,8,0x3024,8,0x3023,8,0x3022,8,0x3025,16,0x3038};
    int pb[]={0x3057,W,0x3056,H,0x3038}, count=0;
    Handle d=eglGetDisplay(NULL),c=NULL;
    if(!d||!eglInitialize(d,NULL,NULL)||!eglBindAPI(0x30a2)||!eglChooseConfig(d,cfg,&c,1,&count)||count!=1)goto err;
    Handle s=eglCreatePbufferSurface(d,c,pb),ctx=eglCreateContext(d,c,NULL,NULL);
    if(!s||!ctx||!eglMakeCurrent(d,s,s,ctx))goto err;
    const char *gpu=(const char*)glGetString(0x1f01);
    if(!gpu)return 2;
    fprintf(stderr,"[KX-CUBE] %s / %s\n",gpu,glGetString(0x1f02));
    glClearColor(12.f/255,20.f/255,30.f/255,1);glEnable(0xb71);
    glMatrixMode(0x1701);glLoadIdentity();glFrustum(-.37,.37,-.37,.37,1,20);glMatrixMode(0x1700);
    double start=now(),last=start,fps=0;
    unsigned frames=0,limit=argc>1?atoi(argv[1]):0;
    for(unsigned n=1;!limit||n<=limit;n++){
        double t=now();
        draw(27+fmod((t-start)*42,360));
        unsigned e=glGetError();
        if(e){fprintf(stderr,"[KX-CUBE] GL error %x\n",e);return 3;}
        frames++;
        if(now()-last>=1){fps=frames/(now()-last);frames=0;last=now();}
        if(!publish(n,fps,gpu)){perror("frame write");return 4;}
        if(n==1)fprintf(stderr,"[KX-CUBE] First frame ready\n");
        double wait=1./24-(now()-t);
        if(wait>0)usleep((unsigned)(wait*1e6));
    }
    return 0;
err:
    fprintf(stderr,"[KX-CUBE] EGL error %x\n",eglGetError());return 1;
}
