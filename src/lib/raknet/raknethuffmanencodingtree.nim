import api

const hetFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\DS_HuffmanEncodingTree.cpp"

type
  LinkedNodePtr = ptr DataStructuresLinkedListNode[ptr HuffmanEncodingTreeNode]

proc newLinkedNode(item: ptr HuffmanEncodingTreeNode): LinkedNodePtr =
  result = cast[LinkedNodePtr](allocShared0(sizeof(DataStructuresLinkedListNode[ptr HuffmanEncodingTreeNode])))
  result.item = item

proc construct(self: var RakNetHuffmanEncodingTree) {.impl: "raknethuffmanencodingtree_construct".} =
  self.root = nil

proc destruct(self: var RakNetHuffmanEncodingTree) {.impl: "raknethuffmanencodingtree_destruct".} =
  freeMemory(self)

proc freeMemory(self: var RakNetHuffmanEncodingTree) {.impl: "raknethuffmanencodingtree_freeMemory".} =
  if not self.root.isNil:

    var todo: seq[ptr HuffmanEncodingTreeNode]
    todo.add self.root
    var at = 0
    while at < todo.len:
      let node = todo[at]
      inc at
      if not node.left.isNil:
        todo.add node.left
      if not node.right.isNil:
        todo.add node.right
      deallocShared(node)
    for i in 0 ..< 256:
      rakFreeEx(self.encodingTable[i].encoding, hetFile, 0x3b)
    self.root = nil

proc insertNodeIntoSortedList(self: var RakNetHuffmanEncodingTree, a0: ptr HuffmanEncodingTreeNode, a1: ptr DataStructuresLinkedList[ptr HuffmanEncodingTreeNode]) {.impl: "raknethuffmanencodingtree_insertNodeIntoSortedList".} =
  let list = a1
  let size = list.listSize
  if size == 0:
    let node = newLinkedNode(a0)
    list.root = node
    node.next = node
    node.prev = node
    list.listSize = 1
    list.position = node
    return
  let root = list.root
  var cur: LinkedNodePtr
  if root.isNil:
    cur = list.position
  else:
    list.position = root
    cur = root
  let weight = a0.weight
  var count = size
  while true:
    if weight <= cur.item.weight:

      if size == 1:
        let node = newLinkedNode(a0)
        list.position = node
        root.next = node
        root.prev = node
        node.prev = root
        node.next = root
        list.root = node
        list.listSize = 2
        return
      let node = newLinkedNode(a0)
      let before = cur.prev
      before.next = node
      node.prev = before
      cur.prev = node
      node.next = cur
      if cur == root:
        list.root = node
        list.position = node
      list.listSize = size + 1
      return
    let next = cur.next
    if next != root:
      list.position = next
      cur = next
    dec count
    if count == 0:
      break

  if not root.isNil:
    cur = root.prev
    list.position = cur
  if size == 1:
    let node = newLinkedNode(a0)
    root.next = node
    root.prev = node
    node.prev = root
    node.next = root
    list.listSize = 2
    list.position = root
    return
  let node = newLinkedNode(a0)
  node.prev = cur
  node.next = cur.next
  cur.next.prev = node
  cur.next = node
  list.listSize = size + 1

proc generateFromFrequencyTable(self: var RakNetHuffmanEncodingTree, a0: ptr uint32) {.impl: "raknethuffmanencodingtree_generateFromFrequencyTable".} =
  let frequencies = cast[ptr UncheckedArray[uint32]](a0)
  var list: DataStructuresLinkedList[ptr HuffmanEncodingTreeNode]
  var leaves: array[256, ptr HuffmanEncodingTreeNode]
  freeMemory(self)
  for i in 0 ..< 256:
    let node = cast[ptr HuffmanEncodingTreeNode](allocShared0(sizeof(HuffmanEncodingTreeNode)))
    node.left = nil
    node.right = nil
    node.value = uint8(i)
    var weight = frequencies[i]
    if weight == 0:
      weight = 1
    node.weight = weight
    leaves[i] = node
    insertNodeIntoSortedList(self, node, addr list)
  var parent: ptr HuffmanEncodingTreeNode = nil
  while true:

    list.position = list.root
    let lesser = list.root.item
    var remaining = 0'u32
    var greater: ptr HuffmanEncodingTreeNode
    if list.listSize == 1:

      return
    let first = list.root
    first.prev.next = first.next
    first.next.prev = first.prev
    list.root = first.next
    list.position = first.next
    deallocShared(first)
    let second = list.root
    greater = second.item
    if list.listSize == 2:
      deallocShared(second)
      list.root = nil
      list.position = nil
      remaining = 0
    else:
      second.prev.next = second.next
      second.next.prev = second.prev
      list.root = second.next
      list.position = second.next
      deallocShared(second)
      remaining = list.listSize - 2
    list.listSize = remaining
    parent = cast[ptr HuffmanEncodingTreeNode](allocShared0(sizeof(HuffmanEncodingTreeNode)))
    parent.left = lesser
    parent.right = greater
    parent.weight = greater.weight + lesser.weight
    lesser.parent = parent
    greater.parent = parent
    if remaining == 0:
      break
    insertNodeIntoSortedList(self, parent, addr list)
  self.root = parent
  parent.parent = nil
  var bits: RakBitStream
  construct(bits)
  for i in 0 ..< 256:
    var path: array[257, uint8]
    var depth = 0
    var cur = leaves[i]
    while true:
      let up = cur.parent
      path[depth] = uint8(up.left != cur)
      inc depth
      cur = up
      if cur == self.root:
        break
    var at = depth - 1
    while true:
      if path[at] == 0:
        bits.write0()
      else:
        bits.write1()
      if at == 0:
        break
      dec at
    var data: pointer = nil
    let length = bits.copyData(addr data)
    self.encodingTable[i].encoding = cast[ptr uint8](data)
    self.encodingTable[i].bitLength = uint16(length and 0xff)
    bits.reset()
  destruct(bits)

proc encodeArray(self: var RakNetHuffmanEncodingTree, a0: ptr uint8, a1: uint32, a2: ptr RakBitStream) {.impl: "raknethuffmanencodingtree_encodeArray".} =
  let input = cast[ptr UncheckedArray[uint8]](a0)
  for i in 0 ..< int(a1):
    let entry = self.encodingTable[int(input[i])]
    writeBits(a2[], entry.encoding, uint32(entry.bitLength), false)
  if (a2.numberOfBitsUsed and 7) != 0:
    let room = 8 - (a2.numberOfBitsUsed and 7)
    for i in 0 ..< 256:
      if room < uint32(self.encodingTable[i].bitLength):
        writeBits(a2[], self.encodingTable[i].encoding, room, false)
        return

proc decodeArray(self: var RakNetHuffmanEncodingTree, a0: ptr RakBitStream, a1: uint32, a2: uint32, a3: ptr uint8): uint32 {.impl: "raknethuffmanencodingtree_decodeArray".} =
  let output = cast[ptr UncheckedArray[uint8]](a3)
  var count = 0'u32
  var node = self.root
  var left = a1
  while left != 0:
    let bit = readBit(a0[])
    node = if bit: node.right else: node.left
    if node.left.isNil and node.right.isNil:
      if count < a2:
        output[int(count)] = node.value
      inc count
      node = self.root
    dec left
  count

proc decodeArray(self: var RakNetHuffmanEncodingTree, a0: ptr uint8, a1: uint32, a2: ptr RakBitStream) {.impl: "raknethuffmanencodingtree_decodeArrayV2".} =
  if a1 != 0:
    var input: RakBitStream
    construct(input, a0, (a1 + 7) shr 3, false)
    var node = self.root
    var left = a1
    while left != 0:
      let bit = readBit(input)
      node = if bit: node.right else: node.left
      if node.left.isNil and node.right.isNil:
        writeBits(a2[], addr node.value, 8, true)
        node = self.root
      dec left
    destruct(input)
