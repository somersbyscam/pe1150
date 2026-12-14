import api

proc construct(self: var WSAStartupSingleton) {.impl: "wsastartupsingleton_construct".} =
  discard

proc destruct(self: var WSAStartupSingleton) {.impl: "wsastartupsingleton_destruct".} =
  discard

proc AddRef(T: typedesc[WSAStartupSingleton]) {.impl: "wsastartupsingleton_AddRef".} =
  discard

proc Deref(T: typedesc[WSAStartupSingleton]) {.impl: "wsastartupsingleton_Deref".} =
  discard
