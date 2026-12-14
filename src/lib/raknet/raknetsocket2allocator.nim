import api

proc deallocRNS2(T: typedesc[RakNetRakNetSocket2Allocator], a0: RakNetRakNetSocket2) {.impl: "raknetraknetsocket2allocator_deallocRNS2".} =
  if not a0.isNil:
    a0.destruct()

proc allocRNS2(T: typedesc[RakNetRakNetSocket2Allocator]): RakNetRakNetSocket2 {.impl: "raknetraknetsocket2allocator_allocRNS2".} =
  let s = RakNetRNS2_Linux()
  construct(RakNetRNS2_Berkley(s))
  s.socketType = RakNetRNS2Type(8)
  RakNetRakNetSocket2(s)
