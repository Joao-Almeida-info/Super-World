#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
void*APerformanceHint_getManager(void){return (void*)1;}
void*APerformanceHint_createSession(void*m,const int32_t*t,size_t n,int64_t a){printf("sessao fio %d n %zu alvo %ld\n",t[0],n,(long)a);return (void*)2;}
int APerformanceHint_updateTargetWorkDuration(void*s,int64_t a){printf("alvo %ld\n",(long)a);return 0;}
int APerformanceHint_reportActualWorkDuration(void*s,int64_t a){printf("gastou %ld\n",(long)a);return 0;}
