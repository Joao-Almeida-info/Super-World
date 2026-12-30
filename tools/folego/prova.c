#include <stdio.h>
#include <string.h>
#include <dlfcn.h>
#include "gdextension_interface.h"
static GDExtensionClassMethodInfo M[2]; static int nm; static GDExtensionClassCreationInfo3 C;
static void sn(void*d,const char*s,GDExtensionBool b){*(const char**)d=s;}
static void st(void*d,const char*s){*(const char**)d=s;}
static void*co(const void*n){return (void*)77;}
static void si(void*o,const void*n,void*i){printf("liga %p\n",o);}
static void fi(void*v,void*t){*(int64_t*)v=*(int64_t*)t;}
static void ti(void*t,void*v){*(int64_t*)t=*(int64_t*)v;}
static void*gf(GDExtensionVariantType t){return fi;} static void*gt(GDExtensionVariantType t){return ti;}
static void rc(void*l,const void*n,const void*p,const GDExtensionClassCreationInfo3*c){C=*c;printf("classe %s : %s\n",*(char**)n,*(char**)p);}
static void rm_(void*l,const void*n,const GDExtensionClassMethodInfo*m){M[nm++]=*m;printf("metodo %s\n",*(char**)m->name);}
static void uc(void*l,const void*n){printf("sai\n");}
static GDExtensionInterfaceFunctionPtr gp(const char*n){
#define X(a,b) if(!strcmp(n,a))return (GDExtensionInterfaceFunctionPtr)b;
X("string_name_new_with_latin1_chars",sn)X("string_new_with_utf8_chars",st)X("classdb_construct_object",co)X("object_set_instance",si)X("get_variant_from_type_constructor",gf)X("get_variant_to_type_constructor",gt)X("classdb_register_extension_class3",rc)X("classdb_register_extension_class_method",rm_)X("classdb_unregister_extension_class",uc)
printf("FALTA %s\n",n);return 0;}
int main(){void*l=dlopen("./libfolego.android.arm64.so",RTLD_NOW);if(!l){printf("ERRO %s\n",dlerror());return 1;}
GDExtensionInitializationFunction f=(GDExtensionInitializationFunction)dlsym(l,"folego_entra");GDExtensionInitialization r;printf("entra %d\n",f(gp,0,&r));
for(int i=0;i<4;i++)r.initialize(r.userdata,i);C.create_instance_func(0);
int64_t a=4583333,o=0;const void*p[1]={&a};GDExtensionCallError e;
M[0].call_func(M[0].method_userdata,0,p,1,&o,&e);printf("comeca %ld\n",(long)o);M[0].call_func(M[0].method_userdata,0,p,1,&o,&e);printf("de novo %ld\n",(long)o);
M[1].call_func(M[1].method_userdata,0,p,1,&o,&e);printf("gastou %ld\n",(long)o);for(int i=3;i>=0;i--)r.deinitialize(r.userdata,i);return 0;}
