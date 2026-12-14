import api

const stFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\StringTable.cpp"

proc cmpStrings(a: ptr char, b: ptr char): int32 =
  let x = cast[ptr UncheckedArray[uint8]](a)
  let y = cast[ptr UncheckedArray[uint8]](b)
  var i = 0
  while true:
    if x[i] != y[i]:
      return int32(x[i]) - int32(y[i])
    if x[i] == 0:
      return 0
    inc i

proc strAndBoolComp(T: typedesc[RakNet], a0: ptr ptr char, a1: StrAndBool): int32 {.impl: "raknetstringtable_strAndBoolComp".} =
  cmpStrings(a0[], a1.str)

proc construct(self: var RakNetStringTable) {.impl: "raknetstringtable_construct".} =
  self.orderedStringList.orderedList.listSize = 0
  self.orderedStringList.orderedList.listArray = nil
  self.orderedStringList.orderedList.allocationSize = 0

proc freeOwned(list: ptr DataStructuresList[StrAndBool]) =
  var i = 0'u32
  while i < list.listSize:
    if list.listArray[int(i)].b:
      rakFreeEx(list.listArray[int(i)].str, stFile, 0x27)
    inc i

proc destruct(self: var RakNetStringTable) {.impl: "raknetstringtable_destruct".} =
  let list = addr self.orderedStringList.orderedList
  freeOwned(list)
  if list.allocationSize != 0:
    if not list.listArray.isNil:
      rakDeleteArray(list.listArray)
    list.allocationSize = 0
    list.listArray = nil
    list.listSize = 0

proc addReference(T: typedesc[RakNetStringTable]) {.impl: "raknetstringtable_addReference".} =
  let before = RakNetStringTable.referenceCount
  RakNetStringTable.referenceCount = before + 1
  if before == 0:
    let table = cast[ptr RakNetStringTable](allocShared0(sizeof(RakNetStringTable)))
    table.orderedStringList.orderedList.allocationSize = 0
    table.orderedStringList.orderedList.listSize = 0
    table.orderedStringList.orderedList.listArray = nil
    RakNetStringTable.instance = table

proc removeReference(T: typedesc[RakNetStringTable]) {.impl: "raknetstringtable_removeReference".} =
  if 0 < RakNetStringTable.referenceCount:
    let after = RakNetStringTable.referenceCount - 1
    RakNetStringTable.referenceCount = after
    if after == 0:
      let table = RakNetStringTable.instance
      if not table.isNil:
        let list = addr table.orderedStringList.orderedList
        freeOwned(list)
        if list.allocationSize != 0 and not list.listArray.isNil:
          rakDeleteArray(list.listArray)
        deallocShared(table)
      RakNetStringTable.instance = nil

proc instance(T: typedesc[RakNetStringTable]): ptr RakNetStringTable {.impl: "raknetstringtable_instance".} =
  stat_RakNetStringTable_instance

proc addString(self: var RakNetStringTable, a0: cstring, a1: bool) {.impl: "raknetstringtable_addString".} =
  var text = cast[ptr char](a0)
  if a1:
    let src = cast[ptr UncheckedArray[char]](a0)
    var length = 0
    while src[length] != '\0':
      inc length
    let copy = cast[ptr UncheckedArray[char]](rakMallocEx(uint32(length + 1), stFile, 0x4b))
    for i in 0 .. length:
      copy[i] = src[i]
    text = cast[ptr char](copy)
  discard insert[ptr char, StrAndBool](self.orderedStringList, text, StrAndBool(str: text, b: a1), false, stFile, 0,
    proc (k: ptr char, d: StrAndBool): int32 {.nimcall, raises: [].} = cmpStrings(k, d.str))

proc findString(self: var RakNetStringTable, text: ptr char, index: var int): bool =
  let list = addr self.orderedStringList.orderedList
  let size = int(list.listSize)
  if size == 0:
    return false
  var upper = size - 1
  var lower = 0
  var at = size div 2
  while true:
    let r = cmpStrings(text, list.listArray[at].str)
    if r == 0:
      index = at
      return true
    var next = at + 1
    if r < 0:
      next = lower
      upper = at - 1
    at = next + (upper - next) div 2
    if not (0 <= at and next <= upper and at < size):
      return false
    lower = next

proc encodeString(self: var RakNetStringTable, a0: cstring, a1: int32, a2: ptr RakBitStream) {.impl: "raknetstringtable_encodeString".} =
  var index = 0
  if findString(self, cast[ptr char](a0), index):
    write1(a2[])
    var byteIndex = uint8(index)
    writeBits(a2[], addr byteIndex, 8, true)
    return
  write0(a2[])
  encodeString(RakNetStringCompressor.instance[], a0, a1, a2, 0)

proc logStringNotFound(self: var RakNetStringTable, a0: cstring) {.impl: "raknetstringtable_logStringNotFound".} =
  discard

proc decodeString(self: var RakNetStringTable, a0: ptr char, a1: int32, a2: ptr RakBitStream): bool {.impl: "raknetstringtable_decodeString".} =
  if a1 != 0:
    if a2.readOffset + 1 <= a2.numberOfBitsUsed:
      if not readBit(a2[]):
        discard decodeString(RakNetStringCompressor.instance[], a0, a1, a2, 0)
        return true
      var index = 0'u8
      if readBits(a2[], addr index, 8, true) and uint32(index) < self.orderedStringList.orderedList.listSize:
        let dst = cast[ptr UncheckedArray[char]](a0)
        let src = cast[ptr UncheckedArray[char]](self.orderedStringList.orderedList.listArray[int(index)].str)
        var i = 0
        var copying = true
        while i < int(a1):
          if copying:
            dst[i] = src[i]
            if src[i] == '\0':
              copying = false
          else:
            dst[i] = '\0'
          inc i
        dst[int(a1) - 1] = '\0'
        return true
  false
