#include <stdio.h>
#include <stddef.h>
typedef struct lua_State L; typedef ptrdiff_t K; typedef int (*KF)(L*,int,K);
L*luaL_newstate(void);void luaL_openlibs(L*);int luaL_loadfilex(L*,const char*,const char*);int lua_pcallk(L*,int,int,int,K,KF);const char*lua_tolstring(L*,int,size_t*);
int main(int c,char**v){L*l=luaL_newstate();luaL_openlibs(l);if(luaL_loadfilex(l,v[1],0)||lua_pcallk(l,0,-1,0,0,0)){printf("ERR %s\n",lua_tolstring(l,-1,0));return 1;}return 0;}
