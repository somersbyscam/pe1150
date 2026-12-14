import api

proc insert(self: var DataStructuresList[RakNetRakString], a0: RakNetRakString, a1: cstring, a2: uint32) {.impl: "datastructureslist_insert".} =
  insert[RakNetRakString](self, a0, a1, a2)

proc insert(self: var DataStructuresList[RakSystemAddress], a0: RakSystemAddress, a1: cstring, a2: uint32) {.impl: "datastructureslist_insertV2".} =
  insert[RakSystemAddress](self, a0, a1, a2)

proc insert(self: var DataStructuresList[RakNetGuid], a0: RakNetGuid, a1: cstring, a2: uint32) {.impl: "datastructureslist_insertV3".} =
  insert[RakNetGuid](self, a0, a1, a2)

proc destruct(self: var DataStructuresList[ptr RakNetRakStringSharedString]) {.impl: "datastructureslist_destruct".} =
  if self.allocationSize != 0 and not self.listArray.isNil:
    rakDeleteArray(self.listArray)

proc insert(self: var DataStructuresList[DataStructuresRangeNode[RakNetUint24_t]], a0: DataStructuresRangeNode[RakNetUint24_t], a1: uint32, a2: cstring, a3: uint32) {.impl: "datastructureslist_insertV4".} =
  insert[DataStructuresRangeNode[RakNetUint24_t]](self, a0, a1, a2, a3)

proc insert(self: var DataStructuresList[DataStructuresMapMapNode[int32, ptr RakNetHuffmanEncodingTree]], a0: DataStructuresMapMapNode[int32, ptr RakNetHuffmanEncodingTree], a1: uint32, a2: cstring, a3: uint32) {.impl: "datastructureslist_insertV5".} =
  insert[DataStructuresMapMapNode[int32, ptr RakNetHuffmanEncodingTree]](self, a0, a1, a2, a3)
