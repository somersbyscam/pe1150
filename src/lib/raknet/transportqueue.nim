import api

proc push(self: var DataStructuresQueue[ptr RakPacket], a0: ptr RakPacket, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_push".} =
  push[ptr RakPacket](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakNetRakPeerRequestedConnectionStruct], a0: ptr RakNetRakPeerRequestedConnectionStruct, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV2".} =
  push[ptr RakNetRakPeerRequestedConnectionStruct](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakNetRNS2RecvStruct], a0: ptr RakNetRNS2RecvStruct, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV3".} =
  push[ptr RakNetRNS2RecvStruct](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakNetRakPeerBufferedCommandStruct], a0: ptr RakNetRakPeerBufferedCommandStruct, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV4".} =
  push[ptr RakNetRakPeerBufferedCommandStruct](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakNetRakPeerSocketQueryOutput], a0: ptr RakNetRakPeerSocketQueryOutput, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV5".} =
  push[ptr RakNetRakPeerSocketQueryOutput](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakNetInternalPacket], a0: ptr RakNetInternalPacket, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV6".} =
  push[ptr RakNetInternalPacket](self, a0, a1, a2)

proc compress(self: var DataStructuresQueue[bool], a0: cstring, a1: uint32) {.impl: "datastructuresqueue_compress".} =
  let alloc = self.allocationSize
  if alloc == 0:
    return
  let head = self.head
  let tail = self.tail
  let size = tail - head
  var fit = 1'u32
  var pow = 1'u32
  while true:
    pow = fit
    fit = pow * 2
    if tail < head:
      if not (pow <= size + alloc):
        break
    elif not (pow <= size):
      break
  var fresh: ptr UncheckedArray[bool] = nil
  if pow != 0:
    fresh = cast[ptr UncheckedArray[bool]](rakNewArray(uint64(pow)))
  if tail < head:
    for i in 0 ..< int(size + alloc):
      fresh[i] = self.queueArray[int((head + uint32(i)) mod alloc)]
  elif tail != head:
    var at = head
    var dstAt = 0
    while true:
      fresh[dstAt] = self.queueArray[int(at mod alloc)]
      inc dstAt
      inc at
      if at == tail:
        break
  self.tail = size + (if tail < head: alloc else: 0'u32)
  self.allocationSize = pow
  self.head = 0
  if not self.queueArray.isNil:
    rakDeleteArray(self.queueArray)
  self.queueArray = fresh

proc push(self: var DataStructuresQueue[RakNetReliabilityLayerDatagramHistoryNode], a0: RakNetReliabilityLayerDatagramHistoryNode, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV7".} =
  push[RakNetReliabilityLayerDatagramHistoryNode](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[RakNetBPSTrackerTimeAndValue2], a0: RakNetBPSTrackerTimeAndValue2, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV8".} =
  push[RakNetBPSTrackerTimeAndValue2](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[RakSystemAddress], a0: RakSystemAddress, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV9".} =
  push[RakSystemAddress](self, a0, a1, a2)

proc push(self: var DataStructuresQueue[ptr RakSystemAddress], a0: ptr RakSystemAddress, a1: cstring, a2: uint32) {.impl: "datastructuresqueue_pushV10".} =
  push[ptr RakSystemAddress](self, a0, a1, a2)
