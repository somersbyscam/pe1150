import api

staticinit 827:
  constructLocal(PerfTimer.test, proc (): ref PerfTimer {.closure, raises: [].} =

    new(result)
    construct(result[], threadSelf()))

func smearBits(v: uint32): uint32 =
  var u = (v shr 1) or v
  u = (u shr 2) or u
  u = (u shr 4) or u
  u = (u shr 8) or u
  (u shr 16) or u

proc queueIndex(smeared: uint32): int =
  int(PerfTimer.MultiplyDeBruijnBitPosition[int(((not smeared) and (smeared + 1)) * 0x77cb531'u32 shr 27)])

func nodeAt(base: ptr PerfTimerNode, index: int): ptr PerfTimerNode =
  cast[ptr PerfTimerNode](cast[uint](base) + uint(index) * uint(sizeof(PerfTimerNode)))

proc writeValue[T](stream: var RakBitStream, value: T) =
  var v = value
  if RakBitStream.isNetworkOrderInternal():
    stream.writeBits(cast[ptr uint8](addr v), uint32(sizeof(T) * 8), true)
  else:
    var wire: array[8, uint8]
    RakBitStream.reverseBytes(cast[ptr uint8](addr v), addr wire[0], uint32(sizeof(T)))
    stream.writeBits(addr wire[0], uint32(sizeof(T) * 8), true)

proc addBytes(content: var string, stream: RakBitStream) =
  let size = int((stream.numberOfBitsUsed + 7) shr 3)
  if size != 0:
    let at = content.len
    content.setLen(at + size)
    copyMem(addr content[at], stream.data, size)

proc construct(self: var PerfTimer, threadId: uint32) {.impl: "perftimer_construct".} =
  self.stack = @[]
  for queue in self.idleQueues.mitems:
    queue = @[]
  self.blocks = @[]
  self.depth = 0
  self.unkc4 = default(array[244, byte])
  self.stringIds = initHashMap[uint, int32]()
  self.nextStringId = 0
  self.bits = nil
  self.threadId = threadId
  self.frameCount = 0
  self.threadName = ""

  let fresh = cast[ptr RakBitStream](alloc0(sizeof(RakBitStream)))
  construct(fresh[])
  let old = self.bits
  self.bits = fresh
  if old != nil:
    destruct(old[])
    dealloc(old)
  for queue in self.idleQueues.mitems:
    queue = newSeqOfCap[ptr PerfTimerNode](0x800)
  self.threadName = BackgroundWorker.getWorkerForThread(threadId).getName()

proc destruct(self: var PerfTimer) {.impl: "perftimer_destruct".} =
  let idText = if self.threadId != 0: $self.threadId else: "thread::id of a non-executing thread"
  let path = PerfTimer.mPath & "/profiler/profile" & idText & ".txt"
  var content = ""
  var header: RakBitStream
  construct(header)
  header.writeValue(uint16(self.stringIds.len and 0xffff))
  var sorted: SortedMap[int32, uint]
  for name, id in self.stringIds.pairs:
    sorted[id] = name
  content.addBytes(header)
  for id, name in sorted.pairs:
    let text = cast[cstring](name)

    let length = if text.isNil: 0 else: text.len
    content.add char(length and 0xff)
    for i in 0 ..< length:
      content.add text[i]
  var counter: RakBitStream
  construct(counter)
  counter.writeValue(cast[uint32](self.frameCount))
  content.addBytes(counter)
  content.addBytes(self.bits[])
  discard fstreamWriteText(path, content)
  for node in self.blocks.mitems:
    if node != nil:
      dealloc(node)
    node = nil
  self.blocks = @[]
  destruct(counter)
  destruct(header)
  self.threadName = ""
  if self.bits != nil:
    destruct(self.bits[])
    dealloc(self.bits)
  self.bits = nil
  self.stringIds.clear()
  self.idleQueues = default(array[14, seq[ptr PerfTimerNode]])
  self.stack = @[]

proc allocate(self: var PerfTimer, count: int32): ptr PerfTimerNode {.impl: "perftimer_allocate".} =
  let smeared = smearBits(cast[uint32](count) - 1)
  let index = queueIndex(smeared)
  if self.idleQueues[index].len == 0:
    result = self.allocateNodes(self.idleQueues[index], cast[int32](smeared + 1))
  else:
    result = self.idleQueues[index].pop()

proc roundToPower2(T: typedesc[PerfTimer], v: uint32): uint32 {.impl: "perftimer_roundToPower2".} =
  var u = (v - 1) shr 1 or (v - 1)
  u = u shr 2 or u
  u = u shr 4 or u
  u = u shr 8 or u
  (u shr 16 or u) + 1

proc getIdleQueue(self: var PerfTimer, size: int32): pointer {.impl: "perftimer_getIdleQueue".} =
  let low = cast[uint32](-size) and cast[uint32](size)
  cast[pointer](addr self.idleQueues[int(PerfTimer.MultiplyDeBruijnBitPosition[int((low * 0x77cb531'u32) shr 27)])])

proc allocateNodes(self: var PerfTimer, queue: var seq[ptr PerfTimerNode], count: int32): ptr PerfTimerNode {.impl: "perftimer_allocateNodes".} =
  let total = uint(cast[uint32](count)) * 0x400'u
  let first = cast[ptr PerfTimerNode](alloc0(int(total) * sizeof(PerfTimerNode)))
  self.blocks.add first
  var run = first
  for i in 0 ..< 0x3ff:
    run = nodeAt(run, int(count))
    queue.add run
  first

proc rawRelease(self: var PerfTimer, node: ptr PerfTimerNode, count: int32) {.impl: "perftimer_rawRelease".} =
  let index = queueIndex(smearBits(cast[uint32](count) - 1))
  self.idleQueues[index].add node

proc push(self: var PerfTimer, name: cstring, file: cstring, line: int32) {.impl: "perftimer_push".} =
  if not PerfTimer.mEnabled:
    if self.depth == 0:
      return
  if self.depth == 0:
    var node: ptr PerfTimerNode
    if self.idleQueues[0].len == 0:
      node = self.allocateNodes(self.idleQueues[0], 1)
    else:
      node = self.idleQueues[0].pop()
    let now = getTimeS()
    node.name = name
    node.file = file
    node.line = line
    node.childCount = 0
    node.duration = 0
    node.start = now
    node.children = nil
    self.stack.add node
  else:
    let parent = self.stack[^1]
    if parent.childCount == 0:
      var fresh: ptr PerfTimerNode
      if self.idleQueues[0].len == 0:
        fresh = self.allocateNodes(self.idleQueues[0], 1)
      else:
        fresh = self.idleQueues[0].pop()
      parent.children = fresh
    else:
      let old = parent.children
      let smeared = smearBits(uint32(parent.childCount))
      let index = queueIndex(smeared)
      var fresh: ptr PerfTimerNode
      if self.idleQueues[index].len == 0:
        fresh = self.allocateNodes(self.idleQueues[index], cast[int32](smeared + 1))
      else:
        fresh = self.idleQueues[index].pop()
      parent.children = fresh
      copyMem(parent.children, old, int(parent.childCount) * sizeof(PerfTimerNode))
      self.rawRelease(old, int32(parent.childCount))
    let slot = int(parent.childCount)
    let children = parent.children
    let now = getTimeS()
    let child = nodeAt(children, slot)
    child.name = name
    child.file = file
    child.line = line
    child.childCount = 0
    child.duration = 0
    child.start = now
    child.children = nil
    inc parent.childCount
    self.stack.add child
  inc self.depth

proc pop(self: var PerfTimer) {.impl: "perftimer_pop".} =
  if self.depth != 0:
    dec self.depth
    let node = self.stack[^1]
    node.duration = getTimeS() - node.start
    if self.depth == 0:
      inc self.frameCount
      let top = self.stack[^1]
      self.serialize(top)
      self.releaseNodeChildren(top)
    self.stack.setLen(self.stack.len - 1)

proc serialize(self: var PerfTimer, node: ptr PerfTimerNode) {.impl: "perftimer_serialize".} =
  let nameId = self.getStringId(node.name)
  self.bits[].writeValue(nameId)
  let fileId = self.getStringId(node.file)
  self.bits[].writeValue(fileId)
  self.bits[].writeValue(node.line)
  self.bits[].writeValue(node.duration)
  self.bits[].writeValue(node.start)
  self.bits[].writeValue(node.childCount)
  var i = 0
  while i < int(node.childCount):
    self.serialize(nodeAt(node.children, i))
    inc i

proc releaseNodeChildren(self: var PerfTimer, node: ptr PerfTimerNode) {.impl: "perftimer_releaseNodeChildren".} =
  for i in 0 ..< int(node.childCount):
    self.releaseNodeChildren(nodeAt(node.children, i))
  node.children = nil
  node.start = 0
  node.duration = 0
  node.line = 0
  node.childCount = 0
  node.name = nil
  node.file = nil
  self.rawRelease(node, int32(node.childCount))

proc getMostSignificantBit(T: typedesc[PerfTimer], v: int32): int32 {.impl: "perftimer_getMostSignificantBit".} =
  let low = cast[uint32](-v) and cast[uint32](v)
  PerfTimer.MultiplyDeBruijnBitPosition[int((low * 0x77cb531'u32) shr 27)]

proc getStringId(self: var PerfTimer, name: cstring): uint16 {.impl: "perftimer_getStringId".} =
  let key = cast[uint](name)
  if key in self.stringIds:
    return uint16(cast[uint32](self.stringIds.getOrDefault(key)) and 0xffff)
  let id = self.nextStringId
  self.stringIds[key] = id
  inc self.nextStringId
  uint16(cast[uint32](id) and 0xffff)

proc init(T: typedesc[PerfTimer], path: string) {.impl: "perftimer_init".} =
  PerfTimer.mPath = path
  let directory = path & "/profiler"
  discard McFile.deleteDirectory(directory, true)
  discard McFile.createFolder(directory)
