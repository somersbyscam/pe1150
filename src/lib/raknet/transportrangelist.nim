import api

const rlFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet/DS_RangeList.h"

proc rangeNodeCompare(key: RakNetUint24_t, node: DataStructuresRangeNode[RakNetUint24_t]): int32 {.nimcall, raises: [].} =
  var r = 0xffffffff'u32
  if node.minIndex.val <= key.val:
    r = uint32(key.val != node.minIndex.val)
  cast[int32](r)

proc deserialize(self: var DataStructuresRangeList[RakNetUint24_t], a0: ptr RakBitStream): bool {.impl: "datastructuresrangelist_deserialize".} =
  type Node = DataStructuresRangeNode[RakNetUint24_t]
  let list = addr self.ranges.orderedList
  if list.allocationSize != 0:
    if 0x200'u32 < list.allocationSize:
      if not list.listArray.isNil:
        rakDeleteArray(list.listArray)
      list.allocationSize = 0
      list.listArray = nil
    list.listSize = 0
  a0.readOffset = a0.readOffset + ((not (a0.readOffset + 7)) and 7)
  var countBytes: array[2, uint8]
  var count = 0'u16
  if readBits(a0[], addr countBytes[0], 0x10, true):
    count = (uint16(countBytes[0]) shl 8) or uint16(countBytes[1])
  var flag = 0'u8
  var i = 0'u16
  while i < count:
    discard readBits(a0[], addr flag, 8, true)
    var off = a0.readOffset
    var pad = (not (off + 7)) and 7
    a0.readOffset = pad + off
    if a0.numberOfBitsUsed < pad + 0x18 + off:
      return false
    var at = int((pad + off) shr 3)
    let first = uint32(a0.data[at]) or (uint32(a0.data[at + 1]) shl 8) or (uint32(a0.data[at + 2]) shl 16)
    a0.readOffset = pad + off + 0x18
    var second = first
    if flag == 0:
      off = a0.readOffset
      pad = (not (off + 7)) and 7
      a0.readOffset = pad + off
      if a0.numberOfBitsUsed < pad + 0x18 + off:
        return false
      at = int(a0.readOffset shr 3)
      second = uint32(a0.data[at]) or (uint32(a0.data[at + 1]) shl 8) or (uint32(a0.data[at + 2]) shl 16)
      a0.readOffset = a0.readOffset + 0x18
      if second < first:
        return false
    insert[Node](list[], Node(minIndex: RakNetUint24_t(val: first), maxIndex: RakNetUint24_t(val: second)), nil, 0)
    inc i
  true

proc insert(self: var DataStructuresRangeList[RakNetUint24_t], a0: RakNetUint24_t) {.impl: "datastructuresrangelist_insert".} =
  type Node = DataStructuresRangeNode[RakNetUint24_t]
  let list = addr self.ranges.orderedList
  let size = list.listSize
  let value = a0.val
  if size == 0:
    discard insert[RakNetUint24_t, Node](self.ranges, a0, Node(minIndex: a0, maxIndex: a0), true, rlFile, 0xa3, rangeNodeCompare)
    return
  let nodes = list.listArray
  var upper = int32(size) - 1
  var lower = 0'i32
  var index = int32(size) div 2
  var position = 0'u32
  while true:
    let there = nodes[int(index)].minIndex.val
    if value == there:
      position = uint32(index)
      break
    var next = index + 1
    if value < there:
      next = lower
      upper = index - 1
    if upper < next:
      position = uint32(next)
      break
    position = 0
    index = next + (upper - next) div 2
    if index < 0:
      break
    lower = next
    if int32(size) <= index:
      break
  if position == size:
    let nextFree = (nodes[int(size) - 1].maxIndex.val + 1) and 0xffffff'u32
    if value == nextFree:
      nodes[int(size) - 1].maxIndex.val = value
    elif nextFree < value:
      discard insert[RakNetUint24_t, Node](self.ranges, a0, Node(minIndex: a0, maxIndex: a0), true, rlFile, 0xb0, rangeNodeCompare)
    return
  let minHere = nodes[int(position)].minIndex.val
  let below = (minHere + 0xffffff'u32) and 0xffffff'u32
  if value < below:
    insert[Node](self.ranges.orderedList, Node(minIndex: a0, maxIndex: a0), position, rlFile, 0xb9)
    return
  if value == below:

    nodes[int(position)].minIndex.val = value
    if position == 0:
      return
    if ((nodes[int(position) - 1].maxIndex.val + 1) and 0xffffff'u32) != nodes[int(position)].minIndex.val:
      return
    nodes[int(position) - 1].maxIndex.val = nodes[int(position)].maxIndex.val
    if size <= position:
      return
    if position < size - 1:
      for k in int(position) ..< int(size) - 1:
        nodes[k] = nodes[k + 1]
  else:
    let maxHere = nodes[int(position)].maxIndex.val
    if minHere <= value and value <= maxHere:
      return
    if value != ((maxHere + 1) and 0xffffff'u32):
      return
    nodes[int(position)].maxIndex.val = value
    if size - 1 <= position:
      return
    if nodes[int(position) + 1].minIndex.val != ((value + 1) and 0xffffff'u32):
      return
    nodes[int(position) + 1].minIndex.val = minHere
    if size <= position:
      return
    for k in int(position) ..< int(size) - 1:
      nodes[k] = nodes[k + 1]
  list.listSize = size - 1

proc serialize(self: var DataStructuresRangeList[RakNetUint24_t], a0: ptr RakBitStream, a1: uint32, a2: bool): uint32 {.impl: "datastructuresrangelist_serialize".} =
  let list = addr self.ranges.orderedList
  var temp: RakBitStream
  construct(temp)
  var count = 0'u16
  var bitsCounted = 0'u32
  if list.listSize != 0 and 0x50'u32 < a1:
    var i = 1'u32
    while true:
      let node = list.listArray[int(i) - 1]
      var flag = uint8(node.minIndex.val == node.maxIndex.val)
      writeBits(temp, addr flag, 8, true)
      temp.numberOfBitsUsed = temp.numberOfBitsUsed + ((not (temp.numberOfBitsUsed + 7)) and 7)
      addBitsAndReallocate(temp, 0x18)
      var at = int(temp.numberOfBitsUsed shr 3)
      temp.data[at] = uint8(node.minIndex.val)
      temp.data[at + 1] = uint8(node.minIndex.val shr 8)
      temp.data[at + 2] = uint8(node.minIndex.val shr 16)
      if node.minIndex.val == node.maxIndex.val:
        bitsCounted += 0x28
        temp.numberOfBitsUsed = temp.numberOfBitsUsed + 0x18
      else:
        temp.numberOfBitsUsed = temp.numberOfBitsUsed + ((not (temp.numberOfBitsUsed + 7)) and 7) + 0x18
        addBitsAndReallocate(temp, 0x18)
        at = int(temp.numberOfBitsUsed shr 3)
        temp.data[at] = uint8(node.maxIndex.val)
        temp.data[at + 1] = uint8(node.maxIndex.val shr 8)
        temp.data[at + 2] = uint8(node.maxIndex.val shr 16)
        temp.numberOfBitsUsed = temp.numberOfBitsUsed + 0x18
        bitsCounted += 0x48
      count += 1
      if not (i < list.listSize):
        break
      i += 1
      if not (bitsCounted + 0x51 <= a1):
        break
  let aligned = a0.numberOfBitsUsed + ((not (a0.numberOfBitsUsed + 7)) and 7)
  a0.numberOfBitsUsed = aligned
  var countBytes: array[2, uint8]
  countBytes[0] = uint8(count shr 8)
  countBytes[1] = uint8(count)
  writeBits(a0[], addr countBytes[0], 0x10, true)
  let afterCount = a0.numberOfBitsUsed
  write(a0[], addr temp, temp.numberOfBitsUsed)
  if count != 0 and a2:
    let size = list.listSize
    var gone = size
    if size != count:
      let nodes = list.listArray
      var k = 0'u32
      while true:
        nodes[int(k)] = nodes[int(count) + int(k)]
        k += 1
        if not (k < size - uint32(count)):
          break
      gone = uint32(count)
    list.listSize = size - gone
  destruct(temp)
  (bitsCounted - aligned) + afterCount

proc rangeNodeComp(T: typedesc[DataStructures], a0: RakNetUint24_t, a1: DataStructuresRangeNode[RakNetUint24_t]): int32 {.impl: "datastructuresrangelist_rangeNodeComp".} =
  rangeNodeCompare(a0, a1)
