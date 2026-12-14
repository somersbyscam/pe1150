import api

const bqFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\DS_ByteQueue.cpp"

proc construct(self: var DataStructuresByteQueue) {.impl: "datastructuresbytequeue_construct".} =
  self.readOffset = 0
  self.readBuffer = nil
  self.lengthAllocated = 0
  self.writeOffset = 0

proc destruct(self: var DataStructuresByteQueue) {.impl: "datastructuresbytequeue_destruct".} =
  if self.lengthAllocated != 0:
    rakFreeEx(self.readBuffer, bqFile, 0x1a)
  self.lengthAllocated = 0
  self.writeOffset = 0
  self.readOffset = 0
  self.readBuffer = nil

proc clear(self: var DataStructuresByteQueue, a0: cstring, a1: uint32) {.impl: "datastructuresbytequeue_clear".} =
  if self.lengthAllocated != 0:
    rakFreeEx(self.readBuffer, a0, a1)
  self.lengthAllocated = 0
  self.writeOffset = 0
  self.readOffset = 0
  self.readBuffer = nil

proc writeBytes(self: var DataStructuresByteQueue, a0: cstring, a1: uint32, a2: cstring, a3: uint32): uint32 {.impl: "datastructuresbytequeue_writeBytes".} =
  var src = cast[ptr UncheckedArray[uint8]](a0)
  let readOff = self.readOffset
  var writeOff = self.writeOffset
  var used = writeOff - readOff
  if writeOff < readOff:
    used = used + self.lengthAllocated
  if self.lengthAllocated == 0 or (self.lengthAllocated + not used) < a1:
    let old = self.lengthAllocated
    let want = a1 + 1 + old
    let grow = if 0xff < want: want else: 0x100'u32
    self.lengthAllocated = grow + old
    let buf = cast[ptr UncheckedArray[uint8]](rakReallocEx(self.readBuffer, grow + old, a2, a3))
    self.readBuffer = buf
    writeOff = self.writeOffset
    if writeOff < self.readOffset:
      if grow < writeOff:
        copyMem(addr buf[int(old)], buf, int(grow))
        moveMem(buf, addr buf[int(grow)], int(self.writeOffset - grow))
        writeOff = self.writeOffset - grow
        self.writeOffset = writeOff
      else:
        copyMem(addr buf[int(old)], buf, int(writeOff))
        writeOff = used + self.readOffset
        self.writeOffset = writeOff
  var dest = cast[ptr UncheckedArray[uint8]](addr self.readBuffer[int(writeOff)])
  var count = a1
  if self.lengthAllocated - writeOff < a1:
    copyMem(dest, src, int(self.lengthAllocated - writeOff))
    dest = self.readBuffer
    src = cast[ptr UncheckedArray[uint8]](addr src[int(self.lengthAllocated - self.writeOffset)])
    count = a1 - (self.lengthAllocated - self.writeOffset)
  copyMem(dest, src, int(count))
  let at = self.writeOffset
  self.writeOffset = (a1 + at) mod self.lengthAllocated
  (a1 + at) div self.lengthAllocated

proc getBytesWritten(self: DataStructuresByteQueue): uint32 {.impl: "datastructuresbytequeue_getBytesWritten".} =
  result = self.writeOffset - self.readOffset
  if self.writeOffset < self.readOffset:
    result = result + self.lengthAllocated

proc readBytes(self: var DataStructuresByteQueue, a0: ptr char, a1: uint32, a2: bool): bool {.impl: "datastructuresbytequeue_readBytes".} =
  let readOff = self.readOffset
  let writeOff = self.writeOffset
  var avail = writeOff - readOff
  if writeOff < readOff:
    avail = avail + self.lengthAllocated
  var count = a1
  if avail < count:
    count = avail
  if count == 0:
    return false
  var dst = cast[ptr UncheckedArray[uint8]](a0)
  var copied = false
  if writeOff < readOff:
    let tail = self.lengthAllocated - readOff
    if count <= tail:
      copyMem(dst, addr self.readBuffer[int(readOff)], int(count))
      copied = true
    else:
      copyMem(dst, addr self.readBuffer[int(readOff)], int(tail))
      dst = cast[ptr UncheckedArray[uint8]](addr dst[int(tail)])
      copyMem(dst, self.readBuffer, int(count - tail))
      copied = true
  else:
    copyMem(dst, addr self.readBuffer[int(readOff)], int(count))
  if not a2:
    self.readOffset = (count + self.readOffset) mod self.lengthAllocated
  true

proc incrementReadOffset(self: var DataStructuresByteQueue, a0: uint32): uint32 {.impl: "datastructuresbytequeue_incrementReadOffset".} =
  let at = self.readOffset
  self.readOffset = (at + a0) mod self.lengthAllocated
  (at + a0) div self.lengthAllocated

proc peekContiguousBytes(self: DataStructuresByteQueue, a0: ptr uint32): ptr uint8 {.impl: "datastructuresbytequeue_peekContiguousBytes".} =
  var stop = self.writeOffset
  if stop < self.readOffset:
    stop = self.lengthAllocated
  a0[] = stop - self.readOffset
  cast[ptr uint8](addr self.readBuffer[int(self.readOffset)])

proc decrementReadOffset(self: var DataStructuresByteQueue, a0: uint32) {.impl: "datastructuresbytequeue_decrementReadOffset".} =
  let at = self.readOffset
  var next = at - a0
  if at < a0:
    next = next + self.lengthAllocated
  self.readOffset = next

proc print(self: DataStructuresByteQueue) {.impl: "datastructuresbytequeue_print".} =
  var at = self.readOffset
  let stop = self.writeOffset
  while at != stop:
    let log = RakNet.rakDebugLogCallback
    if not log.isNil:
      discard log("%i ", [fmtArg(int32(cast[int8](self.readBuffer[int(at)])))])
    inc at
  let log = RakNet.rakDebugLogCallback
  if not log.isNil:
    discard log("\n", [])
