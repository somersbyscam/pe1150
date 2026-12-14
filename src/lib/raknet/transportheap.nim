import api

proc pop(self: var DataStructuresHeap[uint64, ptr RakNetInternalPacket], a0: uint32): ptr RakNetInternalPacket {.impl: "datastructuresheap_pop".} =
  pop[uint64, ptr RakNetInternalPacket](self, a0)

proc push(self: var DataStructuresHeap[uint64, ptr RakNetInternalPacket], a0: uint64, a1: ptr RakNetInternalPacket, a2: cstring, a3: uint32) {.impl: "datastructuresheap_push".} =
  push[uint64, ptr RakNetInternalPacket](self, a0, a1, a2, a3)

proc pushSeries(self: var DataStructuresHeap[uint64, ptr RakNetInternalPacket], a0: uint64, a1: ptr RakNetInternalPacket, a2: cstring, a3: uint32) {.impl: "datastructuresheap_pushSeries".} =
  pushSeries[uint64, ptr RakNetInternalPacket](self, a0, a1, a2, a3)
