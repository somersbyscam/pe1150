import api

proc create(T: typedesc[RakNetRakThread], a0: proc (arg: pointer): pointer {.nimcall, raises: [].}, a1: pointer, a2: int32): int32 {.impl: "raknetrakthread_create".} =
  var attr: array[24, uint8]
  var thread: uint32
  discard threadAttrInit(addr attr)
  discard threadAttrSetSchedParam(addr attr, a2)
  discard threadAttrSetStackSize(addr attr, 0x200000'u32)
  discard threadAttrSetDetachState(addr attr, 1)
  threadCreate(thread, addr attr, a0, a1)
