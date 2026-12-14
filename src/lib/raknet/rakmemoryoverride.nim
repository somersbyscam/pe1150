import api

proc defaultOutOfMemoryHandler(T: typedesc[RakNet], a0: cstring, a1: int32) {.impl: "raknetrakmemoryoverride_defaultOutOfMemoryHandler".} =
  discard

proc rakMalloc(T: typedesc[RakNet], a0: uint32): pointer {.impl: "raknetrakmemoryoverride_rakMalloc".} =
  allocShared(Natural(a0))

proc rakRealloc(T: typedesc[RakNet], a0: pointer, a1: uint32): pointer {.impl: "raknetrakmemoryoverride_rakRealloc".} =
  reallocShared(a0, Natural(a1))

proc rakFree(T: typedesc[RakNet], a0: pointer) {.impl: "raknetrakmemoryoverride_rakFree".} =
  deallocShared(a0)

proc rakMalloc_Ex(T: typedesc[RakNet], a0: uint32, a1: cstring, a2: uint32): pointer {.impl: "raknetrakmemoryoverride_rakMallocEx".} =
  allocShared(Natural(a0))

proc rakRealloc_Ex(T: typedesc[RakNet], a0: pointer, a1: uint32, a2: cstring, a3: uint32): pointer {.impl: "raknetrakmemoryoverride_rakReallocEx".} =
  reallocShared(a0, Natural(a1))

proc rakFree_Ex(T: typedesc[RakNet], a0: pointer, a1: cstring, a2: uint32) {.impl: "raknetrakmemoryoverride_rakFreeEx".} =
  deallocShared(a0)

proc dlMallocMMap(T: typedesc[RakNet], a0: uint32): pointer {.impl: "raknetrakmemoryoverride_dlMallocMMap".} =
  nil

proc dlMallocDirectMMap(T: typedesc[RakNet], a0: uint32): pointer {.impl: "raknetrakmemoryoverride_dlMallocDirectMMap".} =
  nil

proc dlMallocMUnmap(T: typedesc[RakNet], a0: pointer, a1: uint32): int32 {.impl: "raknetrakmemoryoverride_dlMallocMUnmap".} =
  0

proc setMalloc(T: typedesc[RakNet], a0: RakMallocProc) {.impl: "raknetrakmemoryoverride_setMalloc".} =
  RakNet.rakMalloc = a0

proc setRealloc(T: typedesc[RakNet], a0: RakReallocProc) {.impl: "raknetrakmemoryoverride_setRealloc".} =
  RakNet.rakRealloc = a0

proc setFree(T: typedesc[RakNet], a0: RakFreeProc) {.impl: "raknetrakmemoryoverride_setFree".} =
  RakNet.rakFree = a0

proc setMalloc_Ex(T: typedesc[RakNet], a0: RakMallocExProc) {.impl: "raknetrakmemoryoverride_setMallocEx".} =
  RakNet.rakMalloc_Ex = a0

proc setRealloc_Ex(T: typedesc[RakNet], a0: RakReallocExProc) {.impl: "raknetrakmemoryoverride_setReallocEx".} =
  RakNet.rakRealloc_Ex = a0

proc setFree_Ex(T: typedesc[RakNet], a0: RakFreeExProc) {.impl: "raknetrakmemoryoverride_setFreeEx".} =
  RakNet.rakFree_Ex = a0

proc setNotifyOutOfMemory(T: typedesc[RakNet], a0: RakNotifyOomProc) {.impl: "raknetrakmemoryoverride_setNotifyOutOfMemory".} =
  RakNet.notifyOutOfMemory = a0

proc setDLMallocMMap(T: typedesc[RakNet], a0: RakMMapProc) {.impl: "raknetrakmemoryoverride_setDLMallocMMap".} =
  RakNet.dlMallocMMap = a0

proc setDLMallocDirectMMap(T: typedesc[RakNet], a0: RakMMapProc) {.impl: "raknetrakmemoryoverride_setDLMallocDirectMMap".} =
  RakNet.dlMallocDirectMMap = a0

proc setDLMallocMUnmap(T: typedesc[RakNet], a0: RakMUnmapProc) {.impl: "raknetrakmemoryoverride_setDLMallocMUnmap".} =
  RakNet.dlMallocMUnmap = a0

proc getMalloc(T: typedesc[RakNet]): RakMallocProc {.impl: "raknetrakmemoryoverride_getMalloc".} =
  RakNet.rakMalloc

proc getRealloc(T: typedesc[RakNet]): RakReallocProc {.impl: "raknetrakmemoryoverride_getRealloc".} =
  RakNet.rakRealloc

proc getFree(T: typedesc[RakNet]): RakFreeProc {.impl: "raknetrakmemoryoverride_getFree".} =
  RakNet.rakFree

proc getMalloc_Ex(T: typedesc[RakNet]): RakMallocExProc {.impl: "raknetrakmemoryoverride_getMallocEx".} =
  RakNet.rakMalloc_Ex

proc getRealloc_Ex(T: typedesc[RakNet]): RakReallocExProc {.impl: "raknetrakmemoryoverride_getReallocEx".} =
  RakNet.rakRealloc_Ex

proc getFree_Ex(T: typedesc[RakNet]): RakFreeExProc {.impl: "raknetrakmemoryoverride_getFreeEx".} =
  RakNet.rakFree_Ex

proc getDLMallocMMap(T: typedesc[RakNet]): RakMMapProc {.impl: "raknetrakmemoryoverride_getDLMallocMMap".} =
  RakNet.dlMallocMMap

proc getDLMallocDirectMMap(T: typedesc[RakNet]): RakMMapProc {.impl: "raknetrakmemoryoverride_getDLMallocDirectMMap".} =
  RakNet.dlMallocDirectMMap

proc getDLMallocMUnmap(T: typedesc[RakNet]): RakMUnmapProc {.impl: "raknetrakmemoryoverride_getDLMallocMUnmap".} =
  RakNet.dlMallocMUnmap

proc dlMalloc(T: typedesc[RakNet], a0: uint32): pointer {.impl: "raknetrakmemoryoverride_dlMalloc".} =
  nil

proc dlRealloc(T: typedesc[RakNet], a0: pointer, a1: uint32): pointer {.impl: "raknetrakmemoryoverride_dlRealloc".} =
  nil

proc dlFree(T: typedesc[RakNet], a0: pointer) {.impl: "raknetrakmemoryoverride_dlFree".} =
  discard

proc dlMalloc_Ex(T: typedesc[RakNet], a0: uint32, a1: cstring, a2: uint32): pointer {.impl: "raknetrakmemoryoverride_dlMallocEx".} =
  nil

proc dlRealloc_Ex(T: typedesc[RakNet], a0: pointer, a1: uint32, a2: cstring, a3: uint32): pointer {.impl: "raknetrakmemoryoverride_dlReallocEx".} =
  nil

proc dlFree_Ex(T: typedesc[RakNet], a0: pointer, a1: cstring, a2: uint32) {.impl: "raknetrakmemoryoverride_dlFreeEx".} =
  discard

proc useRaknetFixedHeap(T: typedesc[RakNet], a0: uint32, a1: RakMMapProc, a2: RakMMapProc, a3: RakMUnmapProc) {.impl: "raknetrakmemoryoverride_useRaknetFixedHeap".} =
  discard

proc freeRakNetFixedHeap(T: typedesc[RakNet]) {.impl: "raknetrakmemoryoverride_freeRakNetFixedHeap".} =
  discard
