import api

proc allocate(self: var DataStructuresMemoryPool[RakPacket], a0: cstring, a1: uint32): ptr RakPacket {.impl: "datastructuresmemorypool_allocate".} =
  allocate[RakPacket](self, a0, a1, 0xa4)

proc release(self: var DataStructuresMemoryPool[RakPacket], a0: ptr RakPacket, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_release".} =
  release[RakPacket](self, a0, a1, a2, 0xa4)

proc allocate(self: var DataStructuresMemoryPool[RakNetRemoteSystemIndex], a0: cstring, a1: uint32): ptr RakNetRemoteSystemIndex {.impl: "datastructuresmemorypool_allocateV2".} =
  allocate[RakNetRemoteSystemIndex](self, a0, a1, 0xc)

proc release(self: var DataStructuresMemoryPool[RakNetRemoteSystemIndex], a0: ptr RakNetRemoteSystemIndex, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV2".} =
  release[RakNetRemoteSystemIndex](self, a0, a1, a2, 0xc)

proc allocate(self: var DataStructuresMemoryPool[RakNetRakPeerBufferedCommandStruct], a0: cstring, a1: uint32): ptr RakNetRakPeerBufferedCommandStruct {.impl: "datastructuresmemorypool_allocateV3".} =
  allocate[RakNetRakPeerBufferedCommandStruct](self, a0, a1, 0xdc)

proc release(self: var DataStructuresMemoryPool[RakNetRakPeerSocketQueryOutput], a0: ptr RakNetRakPeerSocketQueryOutput, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV3".} =
  release[RakNetRakPeerSocketQueryOutput](self, a0, a1, a2, 0x10)

proc release(self: var DataStructuresMemoryPool[RakNetRakPeerBufferedCommandStruct], a0: ptr RakNetRakPeerBufferedCommandStruct, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV4".} =
  release[RakNetRakPeerBufferedCommandStruct](self, a0, a1, a2, 0xdc)

proc allocate(self: var DataStructuresMemoryPool[RakNetRakPeerSocketQueryOutput], a0: cstring, a1: uint32): ptr RakNetRakPeerSocketQueryOutput {.impl: "datastructuresmemorypool_allocateV4".} =
  allocate[RakNetRakPeerSocketQueryOutput](self, a0, a1, 0x10)

proc allocate(self: var DataStructuresMemoryPool[RakNetInternalPacket], a0: cstring, a1: uint32): ptr RakNetInternalPacket {.impl: "datastructuresmemorypool_allocateV5".} =
  allocate[RakNetInternalPacket](self, a0, a1, 0xf0)

proc release(self: var DataStructuresMemoryPool[RakNetInternalPacket], a0: ptr RakNetInternalPacket, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV5".} =
  release[RakNetInternalPacket](self, a0, a1, a2, 0xf0)

proc release(self: var DataStructuresMemoryPool[RakNetReliabilityLayerMessageNumberNode], a0: ptr RakNetReliabilityLayerMessageNumberNode, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV6".} =
  release[RakNetReliabilityLayerMessageNumberNode](self, a0, a1, a2, 0xc)

proc allocate(self: var DataStructuresMemoryPool[RakNetReliabilityLayerMessageNumberNode], a0: cstring, a1: uint32): ptr RakNetReliabilityLayerMessageNumberNode {.impl: "datastructuresmemorypool_allocateV6".} =
  allocate[RakNetReliabilityLayerMessageNumberNode](self, a0, a1, 0xc)

proc allocate(self: var DataStructuresMemoryPool[RakNetInternalPacketRefCountedData], a0: cstring, a1: uint32): ptr RakNetInternalPacketRefCountedData {.impl: "datastructuresmemorypool_allocateV7".} =
  allocate[RakNetInternalPacketRefCountedData](self, a0, a1, 0xc)

proc release(self: var DataStructuresMemoryPool[RakNetInternalPacketRefCountedData], a0: ptr RakNetInternalPacketRefCountedData, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV7".} =
  release[RakNetInternalPacketRefCountedData](self, a0, a1, a2, 0xc)

proc release(self: var DataStructuresMemoryPool[RakSystemAddress], a0: ptr RakSystemAddress, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV8".} =
  release[RakSystemAddress](self, a0, a1, a2, 0x88)

proc release(self: var DataStructuresMemoryPool[ptr RakNetRemoteClient], a0: ptr ptr RakNetRemoteClient, a1: cstring, a2: uint32) {.impl: "datastructuresmemorypool_releaseV9".} =
  release[ptr RakNetRemoteClient](self, a0, a1, a2, 8)

proc allocate(self: var DataStructuresMemoryPool[RakSystemAddress], a0: cstring, a1: uint32): ptr RakSystemAddress {.impl: "datastructuresmemorypool_allocateV8".} =
  allocate[RakSystemAddress](self, a0, a1, 0x88)
