#!/bin/bash
# monta a peça para o APK (Android arm64) e para testar aqui (Linux). Uso: monta.sh PASTA_DE_SAIDA
# Não precisa do NDK: só chama duas funções do sistema, e as bibliotecas de mentira abaixo servem para a ligação
set -e
A=$(cd "$(dirname "$0")" && pwd); O=$1; mkdir -p "$O"; W=$(mktemp -d)
AL="--target=aarch64-linux-android33 -nostdlib -fPIC -shared -fuse-ld=lld -Wl,-z,max-page-size=16384 -Wl,--hash-style=both"
echo 'void *dlopen(const char*a,int b){return 0;} void *dlsym(void*a,const char*b){return 0;}' > $W/dl.c
echo 'int gettid(void){return 0;}' > $W/c.c
clang $AL -Wl,-soname,libdl.so -o $W/libdl.so $W/dl.c
clang $AL -Wl,-soname,libc.so -fno-builtin -o $W/libc.so $W/c.c
clang $AL -O2 -ffreestanding -fvisibility=hidden -Wl,-soname,libfolego.android.arm64.so -Wl,--no-undefined -o "$O/libfolego.android.arm64.so" "$A/folego.c" -L$W -ldl -lc
clang -shared -fPIC -O2 -fvisibility=hidden -o "$O/libfolego.linux.x86_64.so" "$A/folego.c" -ldl
cp "$A/folego.gdextension" "$O/"
