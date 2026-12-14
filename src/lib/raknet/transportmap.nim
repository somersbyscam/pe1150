import api

proc set(self: var DataStructuresMap[int32, ptr RakNetHuffmanEncodingTree], a0: int32, a1: ptr RakNetHuffmanEncodingTree) {.impl: "datastructuresmap_set".} =
  type Node = DataStructuresMapMapNode[int32, ptr RakNetHuffmanEncodingTree]
  let key = a0
  let size = self.mapNodeList.listSize
  var position = 0'u32
  if size != 0:
    var upper = int32(size) - 1
    var lower = 0'i32
    var index = int32(size) div 2
    while true:
      let there = self.mapNodeList.listArray[int(index)].mapNodeKey
      if key == there:
        self.mapNodeList.listArray[int(index)].mapNodeData = a1
        return
      var next = index + 1
      if key < there:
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
    if position < size:
      insert[Node](self.mapNodeList, Node(mapNodeKey: key, mapNodeData: a1), position, "", 0)
      return
  insert[Node](self.mapNodeList, Node(mapNodeKey: key, mapNodeData: a1), "", 0)
