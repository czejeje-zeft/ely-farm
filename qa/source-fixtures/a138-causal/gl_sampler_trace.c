/* A138 Mesa/Linux diagnostic only. Read-only GL current program sampler
 * uniforms before actual draws. No glGetError (would consume application
 * error), no binding or pipeline changes. Optional LD_PRELOAD; reports
 * actual assignments, never assumes intercept succeeded. No GL headers. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned int GLenum,GLuint; typedef int GLint,GLsizei; typedef unsigned char GLubyte; typedef void (*Proc)(void); typedef Proc(*Resolver)(const GLubyte*);
static Resolver real_glx_arb, real_glx;
static Proc (*real_egl)(const char*);
static void *resolve(const char *name){
 if(!real_glx_arb){real_glx_arb=(Resolver)dlsym(RTLD_NEXT,"glXGetProcAddressARB");if(!real_glx_arb){void *h=dlopen("libGL.so.1",RTLD_LAZY|RTLD_NOLOAD);if(h)real_glx_arb=(Resolver)dlsym(h,"glXGetProcAddressARB");}}
 if(real_glx_arb){Proc p=real_glx_arb((const GLubyte*)name);if(p)return (void*)p;}
 return dlsym(RTLD_NEXT,name);
}
static void (*getint)(GLenum,GLint*);static void (*getprog)(GLuint,GLenum,GLint*);static void (*getactive)(GLuint,GLuint,GLsizei,GLsizei*,GLint*,GLenum*,char*);static GLint(*getloc)(GLuint,const char*);static void(*getuniform)(GLuint,GLint,GLint*);
static unsigned char seen[65536];static int initialized,trace_enabled,intercepted;
static int sampler(GLenum t){switch(t){case 0x8B5D:case 0x8B5E:case 0x8B5F:case 0x8B60:case 0x8B61:case 0x8B62:case 0x8B63:case 0x8B64:case 0x8DC0:case 0x8DC1:case 0x8DC2:case 0x8DC3:case 0x8DC4:case 0x8DC5:case 0x8DC9:case 0x8DCA:case 0x8DCB:case 0x8DCC:case 0x8DCD:case 0x8DCE:case 0x8DCF:case 0x8DD0:case 0x8DD1:case 0x8DD2:case 0x8DD3:case 0x8DD4:case 0x8DD5:case 0x8DD6:case 0x8DD7:case 0x8DD8:return 1;default:return 0;}}
static void inspect(void){
 if(!initialized){initialized=1;trace_enabled=getenv("ELY_A138_GL_TRACE")!=NULL;if(!trace_enabled)return;getint=resolve("glGetIntegerv");getprog=resolve("glGetProgramiv");getactive=resolve("glGetActiveUniform");getloc=resolve("glGetUniformLocation");getuniform=resolve("glGetUniformiv");if(!getint||!getprog||!getactive||!getloc||!getuniform){trace_enabled=0;return;}}
 if(!trace_enabled)return;
 GLint pg=0;getint(0x8B8D,&pg);if(pg<=0||pg>=65536||seen[pg])return;seen[pg]=1;
 GLint n=0;getprog((GLuint)pg,0x8B86,&n);if(n<1||n>4096)return;
 int relevant=0;char name[1024];GLsizei len;GLint sz;GLenum type;
 for(int i=0;i<n;i++){getactive(pg,i,sizeof(name),&len,&sz,&type,name);if(strstr(name,"ground_macro")||strstr(name,"a136_layers")||strstr(name,"a137_height")||strstr(name,"a138_diff")||strstr(name,"a138_array")){relevant=1;break;}}
 if(!relevant)return;
 if(!intercepted){intercepted=1;GLint f=0,v=0,c=0,ts=0,al=0;getint(0x8872,&f);getint(0x8B4C,&v);getint(0x8B4D,&c);getint(0x0D33,&ts);getint(0x88FF,&al);fprintf(stderr,"A138_GL_TRACE_ACTUAL_CAPS fragment=%d vertex=%d combined=%d max_texture=%d array_layers=%d\n",f,v,c,ts,al);}
 GLenum unittypes[512]={0};int count=0,alias=0,probe=0;
 fprintf(stderr,"A138_GL_PROGRAM_START %d active_uniforms=%d\n",pg,n);
 for(int i=0;i<n;i++){
  getactive(pg,i,sizeof(name),&len,&sz,&type,name);if(!sampler(type))continue;
  if(strstr(name,"refprobe"))probe=1;
  for(int j=0;j<sz;j++){
   char uniform[1056];if(sz>1){char *b=strstr(name,"[0]");if(b)*b='\0';snprintf(uniform,sizeof(uniform),"%s[%d]",name,j);}else snprintf(uniform,sizeof(uniform),"%s",name);
   GLint location=getloc(pg,uniform),unit=-999;if(location>=0)getuniform(pg,location,&unit);else continue;count++;
   fprintf(stderr,"A138_GL_SAMPLER program=%d name=%s type=0x%04x unit=%d\n",pg,uniform,type,unit);
   if(unit>=0&&unit<512){if(unittypes[unit]&&unittypes[unit]!=type){alias++;fprintf(stderr,"A138_GL_TYPE_ALIAS program=%d unit=%d old=0x%04x new=0x%04x\n",pg,unit,unittypes[unit],type);}unittypes[unit]=type;}
  }
 }
 fprintf(stderr,"A138_GL_PROGRAM_END %d sampler_count=%d different_type_aliases=%d refprobe=%d\n",pg,count,alias,probe);fflush(stderr);
}
#define WRAP(name,args,args2) void name args {static void (*fn) args;if(!fn)fn=resolve(#name);if(!fn){fprintf(stderr,"A138_GL_TRACE_RESOLVE_FAILED %s\n",#name);abort();}inspect();fn args2;}
WRAP(glDrawElements,(GLenum mode,GLsizei count,GLenum type,const void* indices),(mode,count,type,indices))
WRAP(glDrawArrays,(GLenum mode,GLint first,GLsizei count),(mode,first,count))
WRAP(glDrawElementsInstanced,(GLenum mode,GLsizei count,GLenum type,const void* indices,GLsizei instancecount),(mode,count,type,indices,instancecount))
WRAP(glDrawArraysInstanced,(GLenum mode,GLint first,GLsizei count,GLsizei instancecount),(mode,first,count,instancecount))
WRAP(glDrawElementsBaseVertex,(GLenum mode,GLsizei count,GLenum type,const void* indices,GLint basevertex),(mode,count,type,indices,basevertex))
static Proc intercept(const char *name){
#define MATCH(n) if(!strcmp(name,#n))return (Proc)n;
 MATCH(glDrawElements);MATCH(glDrawArrays);MATCH(glDrawElementsInstanced);MATCH(glDrawArraysInstanced);MATCH(glDrawElementsBaseVertex);
 return NULL;
}
Proc glXGetProcAddressARB(const GLubyte *name){Proc p=intercept((const char*)name);if(p)return p;if(!real_glx_arb)real_glx_arb=(Resolver)dlsym(RTLD_NEXT,"glXGetProcAddressARB");return real_glx_arb?real_glx_arb(name):NULL;}
Proc glXGetProcAddress(const GLubyte *name){Proc p=intercept((const char*)name);if(p)return p;if(!real_glx)real_glx=(Resolver)dlsym(RTLD_NEXT,"glXGetProcAddress");return real_glx?real_glx(name):glXGetProcAddressARB(name);}
Proc eglGetProcAddress(const char *name){Proc p=intercept(name);if(p)return p;if(!real_egl)real_egl=dlsym(RTLD_NEXT,"eglGetProcAddress");return real_egl?real_egl(name):NULL;}
