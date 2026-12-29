#!/usr/bin/env python3
"""Run the exact Lua-compatible Luau core/Pool fixture using system Lua 5.4.
No translation, no Roblox APIs. Syntax-check all shipped .luau via Lua parser.
Not Lune, Luau compiler, or Studio.
"""
import ctypes as C, ctypes.util, pathlib, sys, os
root=pathlib.Path(__file__).resolve().parents[1]
os.chdir(root)
name=ctypes.util.find_library("lua5.4")
if not name:
    print("BLOCKED: system Lua 5.4 shared library unavailable",file=sys.stderr)
    sys.exit(77)
lua=C.CDLL(name)
P=C.c_void_p
def bind(name,ret,args):
    f=getattr(lua,name); f.restype=ret; f.argtypes=args; return f
new=bind("luaL_newstate",P,[])
openlibs=bind("luaL_openlibs",None,[P])
load=bind("luaL_loadfilex",C.c_int,[P,C.c_char_p,C.c_char_p])
call=bind("lua_pcallk",C.c_int,[P,C.c_int,C.c_int,C.c_int,C.c_longlong,P])
strfn=bind("lua_tolstring",C.c_char_p,[P,C.c_int,P])
settop=bind("lua_settop",None,[P,C.c_int])
close=bind("lua_close",None,[P])
L=new()
if not L: sys.exit(2)
openlibs(L)
try:
    for path in sorted(root.rglob("*.luau")):
        code=load(L,os.fsencode(path),None)
        if code:
            print(strfn(L,-1,None).decode(),file=sys.stderr); sys.exit(code)
        settop(L,0)
        print("SYNTAX Lua 5.4:",path.relative_to(root),flush=True)
    path=root/"tests/core83.luau"
    code=load(L,os.fsencode(path),None) or call(L,0,0,0,0,None)
    if code: print(strfn(L,-1,None).decode(),file=sys.stderr)
    sys.exit(code)
finally:
    close(L)
