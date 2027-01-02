// Small Wayland splash using Fedora's SDL2 compatibility runtime.
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <unistd.h>
#include <string.h>
typedef void *P;
typedef struct {int x,y,w,h;} Rect;
#define F(ret,name,args) ret (*name) args=dlsym(lib,#name); if(!name) return 3
int main(int argc,char**argv){
 if(argc!=2)return 1;
 P lib=dlopen("libSDL2-2.0.so.0",RTLD_NOW);
 if(!lib){fprintf(stderr,"%s\n",dlerror());return 2;}
 F(int,SDL_Init,(unsigned));
 F(P,SDL_CreateWindow,(const char*,int,int,int,int,unsigned));
 F(P,SDL_CreateRenderer,(P,int,unsigned));
 F(P,SDL_RWFromFile,(const char*,const char*));
 F(P,SDL_LoadBMP_RW,(P,int));
 F(P,SDL_CreateTextureFromSurface,(P,P));
 F(int,SDL_RenderCopy,(P,P,Rect*,Rect*));
 F(int,SDL_GetRendererOutputSize,(P,int*,int*));
 F(int,SDL_SetRenderDrawColor,(P,int,int,int,int));
 F(int,SDL_RenderClear,(P));
 F(void,SDL_RenderPresent,(P));
 F(int,SDL_PollEvent,(P));
 F(void,SDL_Delay,(unsigned));
 F(void,SDL_Quit,(void));
 if(SDL_Init(32))return 4;
 P win=SDL_CreateWindow("KinetiX",0,0,800,600,0x1001);
 if(!win)return 5;
 P renderer=SDL_CreateRenderer(win,-1,1);
 P file=SDL_RWFromFile(argv[1],"rb");
 if(!file||!renderer)return 6;
 P img=SDL_LoadBMP_RW(file,1);
 if(!img)return 7;
 P tex=SDL_CreateTextureFromSurface(renderer,img);
 if(!tex)return 8;
 int w=0,h=0,first=1;
 for(;;){
   uint64_t e[16];int dirty=first;
   while(SDL_PollEvent(e)){
     uint32_t type;memcpy(&type,e,4);
     if(type==0x100){SDL_Quit();return 0;}
     if(type==0x200)dirty=1;
   }
   if(dirty){
     SDL_GetRendererOutputSize(renderer,&w,&h);
     int width=w<640?w:640;
     Rect dest={(w-width)/2,(h-width/2)/2,width,width/2};
     SDL_SetRenderDrawColor(renderer,11,16,24,255);
     SDL_RenderClear(renderer);
     SDL_RenderCopy(renderer,tex,NULL,&dest);
     SDL_RenderPresent(renderer);
     if(first){puts("[KX87] Splash submitted");fflush(stdout);first=0;}
   }
   SDL_Delay(100);
 }
}
