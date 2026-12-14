import api

proc init(self: var BinaryHeap) {.impl: "binaryheap_init".} =
  self.heap = newSeq[ptr Node](1024)
  self.count = 0

proc construct(self: var BinaryHeap) {.impl: "binaryheap_construct".} =
  self.heap = newSeq[ptr Node](1024)
  self.count = 0

proc destruct(self: var BinaryHeap) {.impl: "binaryheap_destruct".} =
  discard

proc insert(self: var BinaryHeap, node: ptr Node) {.impl: "binaryheap_insert".} =
  if self.count == int32(self.heap.len):
    self.heap.setLen(self.heap.len * 2)
  let i = self.count
  self.heap[i] = node
  node.heapIdx = i
  self.count = i + 1
  self.upHeap(i)

proc upHeap(self: var BinaryHeap, index: int32) {.impl: "binaryheap_upHeap".} =
  let node = self.heap[index]
  var i = index
  if i > 0:
    let cost = node.unk18
    while true:
      let parent = (i - 1) shr 1
      let p = self.heap[parent]
      if p.unk18 <= cost:
        break
      self.heap[i] = p
      p.heapIdx = i
      i = parent
      if not (0 < i):
        break
  self.heap[i] = node
  node.heapIdx = i

proc clear(self: var BinaryHeap) {.impl: "binaryheap_clear".} =
  self.count = 0

proc peek(self: var BinaryHeap): ptr Node {.impl: "binaryheap_peek".} =
  self.heap[0]

proc pop(self: var BinaryHeap): ptr Node {.impl: "binaryheap_pop".} =
  let last = self.count
  let top = self.heap[0]
  self.count = last - 1
  self.heap[0] = self.heap[last - 1]
  self.heap[last - 1] = nil
  if last > 1:
    self.downHeap(0)
  top.heapIdx = -1
  top

proc downHeap(self: var BinaryHeap, index: int32) {.impl: "binaryheap_downHeap".} =
  let node = self.heap[index]
  var i = index
  let size = self.count
  var child = i * 2 + 1
  if child < size:
    let cost = node.unk18
    while true:
      let left = self.heap[child]
      var right: ptr Node = nil
      var rightCost = 3.4028234663852886e38'f32
      if child + 1 < size:
        right = self.heap[child + 1]
        rightCost = right.unk18
      if rightCost <= left.unk18:
        if right == nil or cost <= rightCost:
          break
        self.heap[i] = right
        right.heapIdx = i
        i = child + 1
      else:
        if cost <= left.unk18:
          break
        self.heap[i] = left
        left.heapIdx = i
        i = child
      child = i * 2 + 1
      if not (child < size):
        break
  self.heap[i] = node
  node.heapIdx = i

proc remove(self: var BinaryHeap, node: ptr Node) {.impl: "binaryheap_remove".} =
  let last = self.count
  self.count = last - 1
  let idx = node.heapIdx
  self.heap[idx] = self.heap[last - 1]
  self.heap[last - 1] = nil
  if idx < self.count:
    let moved = self.heap[idx]
    if node.unk18 <= moved.unk18:
      self.downHeap(idx)
    else:
      self.upHeap(idx)
  node.heapIdx = -1

proc changeCost(self: var BinaryHeap, node: ptr Node, cost: float32) {.impl: "binaryheap_changeCost".} =
  let old = node.unk18
  node.unk18 = cost
  let idx = node.heapIdx
  if not (old > cost):
    self.downHeap(idx)
  else:
    self.upHeap(idx)

proc size(self: var BinaryHeap): int32 {.impl: "binaryheap_size".} =
  self.count

proc isEmpty(self: var BinaryHeap): bool {.impl: "binaryheap_isEmpty".} =
  self.count == 0
