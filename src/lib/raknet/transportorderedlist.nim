import api

proc insert(self: var DataStructuresOrderedList[RakNetUint24_t, DataStructuresRangeNode[RakNetUint24_t]], a0: RakNetUint24_t, a1: DataStructuresRangeNode[RakNetUint24_t], a2: bool, a3: cstring, a4: uint32, a5: proc (k: RakNetUint24_t, d: DataStructuresRangeNode[RakNetUint24_t]): int32 {.nimcall, raises: [].}): uint32 {.impl: "datastructuresorderedlist_insert".} =
  insert[RakNetUint24_t, DataStructuresRangeNode[RakNetUint24_t]](self, a0, a1, a2, a3, a4, a5)
