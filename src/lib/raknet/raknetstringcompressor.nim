import api

const scFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\StringCompressor.cpp"

proc findTree(self: var RakNetStringCompressor, language: int32, found: var bool): int =
  let list = addr self.huffmanEncodingTrees.mapNodeList
  let size = int(list.listSize)
  found = false
  if size == 0:
    return 0
  var upper = size - 1
  var lower = 0
  var index = size div 2
  while true:
    let there = list.listArray[index].mapNodeKey
    if language == there:
      found = true
      return index
    var next = index + 1
    if language < there:
      next = lower
      upper = index - 1
    if upper < next:
      return next
    index = next + (upper - next) div 2
    if index < 0 or index >= size:
      return 0
    lower = next

proc newTree(): ptr RakNetHuffmanEncodingTree =
  result = cast[ptr RakNetHuffmanEncodingTree](allocShared0(sizeof(RakNetHuffmanEncodingTree)))
  construct(result[])

proc addReference(T: typedesc[RakNetStringCompressor]) {.impl: "raknetstringcompressor_addReference".} =
  let before = RakNetStringCompressor.referenceCount
  RakNetStringCompressor.referenceCount = before + 1
  if before == 0:
    let map = cast[ptr RakNetStringCompressor](allocShared0(sizeof(RakNetStringCompressor)))
    map.huffmanEncodingTrees.mapNodeList.listSize = 0
    map.huffmanEncodingTrees.mapNodeList.listArray = nil
    map.huffmanEncodingTrees.mapNodeList.allocationSize = 0
    map.huffmanEncodingTrees.lastSearchIndexValid = false
    let tree = newTree()
    generateFromFrequencyTable(tree[], addr RakNet.englishCharacterFrequencies[0])
    set(map.huffmanEncodingTrees, 0, tree)
    RakNetStringCompressor.instance = map

proc removeReference(T: typedesc[RakNetStringCompressor]) {.impl: "raknetstringcompressor_removeReference".} =
  if 0 < RakNetStringCompressor.referenceCount:
    let after = RakNetStringCompressor.referenceCount - 1
    RakNetStringCompressor.referenceCount = after
    if after == 0:
      let map = RakNetStringCompressor.instance
      if not map.isNil:
        let list = addr map.huffmanEncodingTrees.mapNodeList
        var i = 0'u32
        while i < list.listSize:
          let tree = list.listArray[int(i)].mapNodeData
          if not tree.isNil:
            destruct(tree[])
            deallocShared(tree)
          inc i
        map.huffmanEncodingTrees.lastSearchIndexValid = false
        if list.allocationSize != 0 and not list.listArray.isNil:
          rakDeleteArray(list.listArray)
        deallocShared(map)
      RakNetStringCompressor.instance = nil

proc instance(T: typedesc[RakNetStringCompressor]): ptr RakNetStringCompressor {.impl: "raknetstringcompressor_instance".} =
  stat_RakNetStringCompressor_instance

proc construct(self: var RakNetStringCompressor) {.impl: "raknetstringcompressor_construct".} =
  self.huffmanEncodingTrees.mapNodeList.listSize = 0
  self.huffmanEncodingTrees.mapNodeList.listArray = nil
  self.huffmanEncodingTrees.mapNodeList.allocationSize = 0
  self.huffmanEncodingTrees.lastSearchIndexValid = false
  let tree = newTree()
  generateFromFrequencyTable(tree[], addr RakNet.englishCharacterFrequencies[0])
  set(self.huffmanEncodingTrees, 0, tree)

proc generateTreeFromStrings(self: var RakNetStringCompressor, a0: ptr uint8, a1: uint32, a2: uint8) {.impl: "raknetstringcompressor_generateTreeFromStrings".} =
  var found = false
  let at = findTree(self, int32(a2), found)
  if found:
    let old = self.huffmanEncodingTrees.mapNodeList.listArray[at].mapNodeData
    if not old.isNil:
      destruct(old[])
      deallocShared(old)
  if a1 != 0:
    var frequencies: array[256, uint32]
    let input = cast[ptr UncheckedArray[uint8]](a0)
    for i in 0 ..< int(a1):
      frequencies[int(input[i])] += 1
    let tree = newTree()
    generateFromFrequencyTable(tree[], addr frequencies[0])
    set(self.huffmanEncodingTrees, int32(a2), tree)

proc destruct(self: var RakNetStringCompressor) {.impl: "raknetstringcompressor_destruct".} =
  let list = addr self.huffmanEncodingTrees.mapNodeList
  var i = 0'u32
  while i < list.listSize:
    let tree = list.listArray[int(i)].mapNodeData
    if not tree.isNil:
      destruct(tree[])
      deallocShared(tree)
    inc i
  self.huffmanEncodingTrees.lastSearchIndexValid = false
  if list.allocationSize != 0:
    if not list.listArray.isNil:
      rakDeleteArray(list.listArray)
    list.allocationSize = 0
    list.listArray = nil
    list.listSize = 0

proc encodeString(self: var RakNetStringCompressor, a0: cstring, a1: int32, a2: ptr RakBitStream, a3: uint8): void {.impl: "raknetstringcompressor_encodeString".} =
  var found = false
  let at = findTree(self, int32(a3), found)
  if not found:

    return
  if a0.isNil:
    var zero: array[4, uint8]
    var reversed: array[4, uint8]
    RakBitStream.reverseBytes(addr zero[0], addr reversed[0], 4)
    writeCompressed(a2[], addr reversed[0], 0x20, true)
  else:
    let tree = self.huffmanEncodingTrees.mapNodeList.listArray[at].mapNodeData
    var bits: RakBitStream
    construct(bits)
    let text = cast[ptr UncheckedArray[char]](a0)
    var length = 0
    while text[length] != '\0':
      inc length
    var count = uint32(length)
    if not (a1 < 1 or int32(length) < a1):
      count = uint32(a1 - 1)
    encodeArray(tree[], cast[ptr uint8](a0), count, addr bits)
    var used = bits.numberOfBitsUsed
    var reversed: array[4, uint8]
    RakBitStream.reverseBytes(cast[ptr uint8](addr used), addr reversed[0], 4)
    writeCompressed(a2[], addr reversed[0], 0x20, true)
    writeBits(a2[], cast[ptr uint8](bits.data), used, true)
    destruct(bits)

proc decodeString(self: var RakNetStringCompressor, a0: ptr char, a1: int32, a2: ptr RakBitStream, a3: uint8): bool {.impl: "raknetstringcompressor_decodeString".} =
  var found = false
  let at = findTree(self, int32(a3), found)
  if not found:
    return false
  if a1 < 1:
    return false
  let tree = self.huffmanEncodingTrees.mapNodeList.listArray[at].mapNodeData
  let output = cast[ptr UncheckedArray[char]](a0)
  output[0] = '\0'
  var raw: array[4, uint8]
  if not readCompressed(a2[], addr raw[0], 0x20, true):
    return false
  var length = 0'u32
  RakBitStream.reverseBytes(addr raw[0], cast[ptr uint8](addr length), 4)
  if a2.numberOfBitsUsed - a2.readOffset < length:
    return false
  let n = decodeArray(tree[], a2, length, uint32(a1), cast[ptr uint8](a0))
  if int32(n) < a1:
    output[int(n)] = '\0'
  else:
    output[int(a1 - 1)] = '\0'
  true

proc encodeString(self: var RakNetStringCompressor, a0: ptr RakNetRakString, a1: int32, a2: ptr RakBitStream, a3: uint8) {.impl: "raknetstringcompressor_encodeStringV2".} =
  encodeString(self, cast[cstring](a0.sharedString.cStr), a1, a2, a3)

proc decodeString(self: var RakNetStringCompressor, a0: ptr RakNetRakString, a1: int32, a2: ptr RakBitStream, a3: uint8): bool {.impl: "raknetstringcompressor_decodeStringV2".} =
  if a1 < 1:
    a0[].clear()
    return true
  var ok = false
  if a1 < 0x100000:
    var buffer = newSeq[char](int(a1) + 16)
    ok = decodeString(self, addr buffer[0], a1, a2, a3)
    discard assign(a0[], addr buffer[0])
  else:
    let heap = rakMallocEx(uint32(a1), scFile, 0x1f6)
    ok = decodeString(self, cast[ptr char](heap), a1, a2, a3)
    discard assign(a0[], cast[ptr char](heap))
    rakFreeEx(heap, scFile, 0x1f9)
  ok
