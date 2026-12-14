import api

const bsFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\BitStream.cpp"

template bytes(p: untyped): untyped = cast[ptr UncheckedArray[uint8]](p)

template onStack(self: untyped): bool = cast[pointer](self.data) == cast[pointer](addr self.stackData[0])

template at(self: untyped, byteIndex: uint32): untyped = self.data[int(byteIndex)]

proc bsRoom(self: var RakBitStream, bits: uint32) =
  var total = self.numberOfBitsUsed + bits
  if total != 0:
    if ((self.numberOfBitsAllocated - 1) shr 3) < ((total - 1) shr 3):

      if 0x100000'u32 < total:
        total = total + 0x100000'u32
      else:
        total = total * 2
      let size = (total + 7) shr 3
      let src = self.data
      if onStack(self):
        if 0x807'u32 < total + 7:
          let fresh = cast[ptr UncheckedArray[uint8]](rakMallocEx(size, bsFile, 0x2cf))
          self.data = fresh
          copyMem(fresh, src, int((self.numberOfBitsAllocated + 7) shr 3))
      else:
        self.data = cast[ptr UncheckedArray[uint8]](rakReallocEx(src, size, bsFile, 0x2d8))
    if self.numberOfBitsAllocated < total:
      self.numberOfBitsAllocated = total

template bsAlignUsed(self: untyped) =
  self.numberOfBitsUsed = self.numberOfBitsUsed + ((not (self.numberOfBitsUsed + 7)) and 7)

proc bsAlignRead(self: var RakBitStream): uint32 =
  self.readOffset = self.readOffset + ((not (self.readOffset + 7)) and 7)
  self.readOffset

proc getInstance(T: typedesc[RakBitStream]): ptr RakBitStream {.impl: "raknetbitstream_getInstance".} =
  let s = cast[ptr RakBitStream](allocShared0(sizeof(RakBitStream)))
  s.numberOfBitsUsed = 0
  s.numberOfBitsAllocated = 0x800
  s.readOffset = 0
  s.data = cast[ptr UncheckedArray[uint8]](addr s.stackData[0])
  s.copyData = true
  s

proc destroyInstance(T: typedesc[RakBitStream], a0: ptr RakBitStream) {.impl: "raknetbitstream_destroyInstance".} =
  if not a0.isNil:
    if a0.copyData and 0x800'u32 < a0.numberOfBitsAllocated:
      rakFreeEx(a0.data, bsFile, 0x90)
    deallocShared(a0)

proc construct(self: var RakBitStream) {.impl: "raknetbitstream_construct".} =
  self.numberOfBitsUsed = 0
  self.numberOfBitsAllocated = 0x800
  self.readOffset = 0
  self.data = cast[ptr UncheckedArray[uint8]](addr self.stackData[0])
  self.copyData = true

proc construct(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_constructV2".} =
  self.numberOfBitsUsed = 0
  self.readOffset = 0
  if a0 < 0x101:
    self.data = cast[ptr UncheckedArray[uint8]](addr self.stackData[0])
    self.numberOfBitsAllocated = 0x800
  else:
    self.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(a0, bsFile, 0x5a))
    self.numberOfBitsAllocated = a0 shl 3
  self.copyData = true

proc construct(self: var RakBitStream, a0: ptr uint8, a1: uint32, a2: bool) {.impl: "raknetbitstream_constructV3".} =
  self.numberOfBitsUsed = a1 * 8
  self.readOffset = 0
  self.copyData = a2
  self.numberOfBitsAllocated = a1 * 8
  if a2:
    if a1 == 0:
      self.data = nil
    else:
      var dest: ptr UncheckedArray[uint8]
      if a1 < 0x100:
        dest = cast[ptr UncheckedArray[uint8]](addr self.stackData[0])
        self.numberOfBitsAllocated = 0x800
      else:
        dest = cast[ptr UncheckedArray[uint8]](rakMallocEx(a1, bsFile, 0x76))
      self.data = dest
      copyMem(dest, a0, int(a1))
  else:
    self.data = cast[ptr UncheckedArray[uint8]](a0)

proc setNumberOfBitsAllocated(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_setNumberOfBitsAllocated".} =
  self.numberOfBitsAllocated = a0

proc destruct(self: var RakBitStream) {.impl: "raknetbitstream_destruct".} =
  if self.copyData and 0x800'u32 < self.numberOfBitsAllocated:
    rakFreeEx(self.data, bsFile, 0x90)

proc reset(self: var RakBitStream) {.impl: "raknetbitstream_reset".} =
  self.numberOfBitsUsed = 0
  self.readOffset = 0

proc write(self: var RakBitStream, a0: cstring, a1: uint32) {.impl: "raknetbitstream_write".} =
  if a1 != 0:
    let bits = a1 * 8
    if (self.numberOfBitsUsed and 7) == 0:
      bsRoom(self, bits)
      copyMem(addr self.data[int((self.numberOfBitsUsed + 7) shr 3)], a0, int(a1))
      self.numberOfBitsUsed = self.numberOfBitsUsed + bits
    else:
      writeBits(self, cast[ptr uint8](a0), bits, true)

proc addBitsAndReallocate(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_addBitsAndReallocate".} =
  bsRoom(self, a0)

proc writeBits(self: var RakBitStream, a0: ptr uint8, a1: uint32, a2: bool) {.impl: "raknetbitstream_writeBits".} =
  bsRoom(self, a1)
  var bits = a1
  var src = bytes(a0)
  var used = self.numberOfBitsUsed
  if ((used or bits) and 7) == 0:
    copyMem(addr self.data[int(used shr 3)], src, int(bits shr 3))
    self.numberOfBitsUsed = self.numberOfBitsUsed + bits
  elif bits != 0:
    let mod8 = used and 7
    let room = 8 - mod8
    if a2:
      if mod8 == 0:
        while true:
          let b = src[0]
          if bits < 8:
            self.data[int(used shr 3)] = uint8(uint32(b) shl (8 - bits))
            self.numberOfBitsUsed = self.numberOfBitsUsed + bits
            return
          src = bytes(addr src[1])
          self.data[int(used shr 3)] = b
          used = self.numberOfBitsUsed + 8
          self.numberOfBitsUsed = used
          bits -= 8
          if bits == 0: break
      else:
        var back = 0'u32 - bits
        while true:
          back = back + 8
          var word = uint32(src[0])
          if bits < 8:
            word = word shl (back and 0x1f)
          self.data[int(used shr 3)] = self.data[int(used shr 3)] or uint8((word and 0xff) shr mod8)
          if room < 8 and room < bits:
            self.data[int((self.numberOfBitsUsed shr 3) + 1)] = uint8((word and 0xff) shl (room and 0x1f))
          if bits < 8:
            self.numberOfBitsUsed = self.numberOfBitsUsed + bits
            return
          src = bytes(addr src[1])
          used = self.numberOfBitsUsed + 8
          self.numberOfBitsUsed = used
          bits -= 8
          if bits == 0: break
    else:
      while true:
        let b = src[0]
        if mod8 == 0:
          self.data[int(used shr 3)] = b
        else:
          self.data[int(used shr 3)] = self.data[int(used shr 3)] or (b shr mod8)
          if room < 8 and room < bits:
            self.data[int((self.numberOfBitsUsed shr 3) + 1)] = uint8(uint32(b) shl (room and 0x1f))
        if bits < 8:
          self.numberOfBitsUsed = self.numberOfBitsUsed + bits
          return
        src = bytes(addr src[1])
        used = self.numberOfBitsUsed + 8
        self.numberOfBitsUsed = used
        bits -= 8
        if bits == 0: break

proc write(self: var RakBitStream, a0: ptr RakBitStream) {.impl: "raknetbitstream_writeV2".} =
  write(self, a0, a0.numberOfBitsUsed - a0.readOffset)

proc write(self: var RakBitStream, a0: ptr RakBitStream, a1: uint32) {.impl: "raknetbitstream_writeV3".} =
  bsRoom(self, a1)
  var bits = a1
  var off = a0.readOffset
  if (off and 7) == 0 and (self.numberOfBitsUsed and 7) == 0:
    let count = bits shr 3
    copyMem(addr self.data[int(self.numberOfBitsUsed shr 3)], addr a0.data[int(off shr 3)], int(count))
    bits = bits - count * 8
    off = (count + (off shr 3)) * 8
    a0.readOffset = off
    self.numberOfBitsUsed = self.numberOfBitsUsed + count * 8
  while bits != 0 and off + 1 <= a0.numberOfBitsUsed:
    bits -= 1
    let used = self.numberOfBitsUsed
    let bit = (0x80'u32 shr (off and 7)) and uint32(a0.data[int(off shr 3)])
    if (used and 7) == 0:
      self.data[int(used shr 3)] = if bit == 0: 0'u8 else: 0x80'u8
    elif bit != 0:
      self.data[int(used shr 3)] = self.data[int(used shr 3)] or uint8(0x80 shr int(used and 7))
    off = a0.readOffset + 1
    a0.readOffset = off
    self.numberOfBitsUsed = self.numberOfBitsUsed + 1

proc write(self: var RakBitStream, a0: var RakBitStream, a1: uint32) {.impl: "raknetbitstream_writeV4".} =
  write(self, addr a0, a1)

proc write(self: var RakBitStream, a0: var RakBitStream) {.impl: "raknetbitstream_writeV5".} =
  write(self, addr a0, a0.numberOfBitsUsed - a0.readOffset)

proc read(self: var RakBitStream, a0: ptr RakBitStream, a1: uint32): bool {.impl: "raknetbitstream_read".} =
  let ok = a1 <= self.numberOfBitsUsed - self.readOffset
  if ok:
    write(a0[], addr self, a1)
  ok

proc read(self: var RakBitStream, a0: ptr RakBitStream): bool {.impl: "raknetbitstream_readV2".} =
  write(a0[], addr self, self.numberOfBitsUsed - self.readOffset)
  true

proc read(self: var RakBitStream, a0: var RakBitStream, a1: uint32): bool {.impl: "raknetbitstream_readV3".} =
  let ok = a1 <= self.numberOfBitsUsed - self.readOffset
  if ok:
    write(a0, addr self, a1)
  ok

proc read(self: var RakBitStream, a0: var RakBitStream): bool {.impl: "raknetbitstream_readV4".} =
  write(a0, addr self, self.numberOfBitsUsed - self.readOffset)
  true

proc read(self: var RakBitStream, a0: ptr char, a1: uint32): bool {.impl: "raknetbitstream_readV5".} =
  let off = self.readOffset
  let bits = a1 * 8
  if (off and 7) == 0:
    if self.numberOfBitsUsed < off + bits:
      return false
    copyMem(a0, addr self.data[int(off shr 3)], int(a1))
    self.readOffset = self.readOffset + bits
    return true
  readBits(self, cast[ptr uint8](a0), bits, true)

proc readBits(self: var RakBitStream, a0: ptr uint8, a1: uint32, a2: bool): bool {.impl: "raknetbitstream_readBits".} =
  if a1 == 0:
    return false
  var bits = a1
  let start = self.readOffset
  if self.numberOfBitsUsed < start + bits:
    return false
  if ((start or bits) and 7) == 0:
    copyMem(a0, addr self.data[int(start shr 3)], int(bits shr 3))
    self.readOffset = self.readOffset + bits
    return true
  let mod8 = start and 7
  var dst = bytes(a0)
  zeroMem(dst, int((bits + 7) shr 3))
  var off = self.readOffset
  if mod8 == 0:
    while true:
      let b = dst[0] or self.data[int(off shr 3)]
      dst[0] = b
      if bits < 8:
        if a2:
          dst[0] = b shr (8 - bits)
        self.readOffset = self.readOffset + bits
        return true
      off = self.readOffset + 8
      dst = bytes(addr dst[1])
      bits -= 8
      self.readOffset = off
      if bits == 0: break
  else:
    let room = 8 - mod8
    if a2:
      while true:
        var word = uint32(dst[0]) or (uint32(self.data[int(off shr 3)]) shl mod8)
        dst[0] = uint8(word)
        if room < bits:
          word = word or (uint32(self.data[int((self.readOffset shr 3) + 1)]) shr (room and 0x1f))
          dst[0] = uint8(word)
        if bits < 8:
          dst[0] = uint8((word and 0xff) shr (8 - bits))
          self.readOffset = self.readOffset + bits
          return true
        off = self.readOffset + 8
        dst = bytes(addr dst[1])
        bits -= 8
        self.readOffset = off
        if bits == 0: break
    else:
      while true:
        let b = dst[0] or uint8((uint32(self.data[int(off shr 3)]) shl mod8) and 0xff)
        dst[0] = b
        if room < bits:
          dst[0] = (self.data[int((self.readOffset shr 3) + 1)] shr (room and 0x1f)) or b
        if bits < 8:
          self.readOffset = self.readOffset + bits
          return true
        off = self.readOffset + 8
        dst = bytes(addr dst[1])
        bits -= 8
        self.readOffset = off
        if bits == 0: break
  true

proc resetReadPointer(self: var RakBitStream) {.impl: "raknetbitstream_resetReadPointer".} =
  self.readOffset = 0

proc resetWritePointer(self: var RakBitStream) {.impl: "raknetbitstream_resetWritePointer".} =
  self.numberOfBitsUsed = 0

proc write0(self: var RakBitStream) {.impl: "raknetbitstream_write0".} =
  bsRoom(self, 1)
  var used = self.numberOfBitsUsed
  if (used and 7) == 0:
    self.data[int(used shr 3)] = 0
    used = self.numberOfBitsUsed
  self.numberOfBitsUsed = used + 1

proc write1(self: var RakBitStream) {.impl: "raknetbitstream_write1".} =
  bsRoom(self, 1)
  let used = self.numberOfBitsUsed
  if (used and 7) == 0:
    self.data[int(used shr 3)] = 0x80
  else:
    self.data[int(used shr 3)] = self.data[int(used shr 3)] or uint8(0x80 shr int(used and 7))
  self.numberOfBitsUsed = self.numberOfBitsUsed + 1

proc readBit(self: var RakBitStream): bool {.impl: "raknetbitstream_readBit".} =
  let off = self.readOffset
  let b = self.data[int(off shr 3)]
  self.readOffset = off + 1
  (uint32(b) and (0x80'u32 shr (off and 7))) != 0

proc writeAlignedBytes(self: var RakBitStream, a0: ptr uint8, a1: uint32) {.impl: "raknetbitstream_writeAlignedBytes".} =
  bsAlignUsed(self)
  write(self, cast[cstring](a0), a1)

proc endianSwapBytes(self: var RakBitStream, a0: int32, a1: int32) {.impl: "raknetbitstream_endianSwapBytes".} =
  if (uint32(a1) and 0xfffffffe'u32) != 0:
    var hi = int(a0) + int(a1) - 1
    var lo = int(a0)
    for _ in 0 ..< int(uint32(a1) shr 1):
      let b = self.data[lo]
      self.data[lo] = self.data[hi]
      self.data[hi] = b
      dec hi
      inc lo

proc reverseBytesInPlace(T: typedesc[RakBitStream], a0: ptr uint8, a1: uint32) {.impl: "raknetbitstream_reverseBytesInPlace".} =
  if (a1 and 0xfffffffe'u32) != 0:
    let p = bytes(a0)
    var hi = int(a1) - 1
    var lo = 0
    for _ in 0 ..< int(a1 shr 1):
      let b = p[lo]
      p[lo] = p[hi]
      p[hi] = b
      dec hi
      inc lo

proc writeAlignedBytesSafe(self: var RakBitStream, a0: cstring, a1: uint32, a2: uint32) {.impl: "raknetbitstream_writeAlignedBytesSafe".} =
  var local: array[4, uint8]
  if a0.isNil or a1 == 0:
    writeCompressed(self, addr local[0], 0x20, true)
  else:
    local[1] = uint8(a1 shr 16)
    local[0] = uint8(a1 shr 24)
    local[2] = uint8(a1 shr 8)
    local[3] = uint8(a1)
    writeCompressed(self, addr local[0], 0x20, true)
    let count = if a2 <= a1: a2 else: a1
    bsAlignUsed(self)
    write(self, a0, count)

proc readAlignedBytes(self: var RakBitStream, a0: ptr uint8, a1: uint32): bool {.impl: "raknetbitstream_readAlignedBytes".} =
  if a1 == 0:
    return false
  let off = bsAlignRead(self)
  if self.numberOfBitsUsed < off + a1 * 8:
    return false
  copyMem(a0, addr self.data[int(off shr 3)], int(a1))
  self.readOffset = self.readOffset + a1 * 8
  true

proc bsReadAlignedSafe(self: var RakBitStream, dst: ptr char, length: ptr uint32, limit: uint32): bool =
  var local: array[4, uint8]
  if not readCompressed(self, addr local[0], 0x20, true):
    return false
  let lenBytes = cast[ptr UncheckedArray[uint8]](length)
  lenBytes[0] = local[3]
  lenBytes[1] = local[2]
  lenBytes[2] = local[1]
  lenBytes[3] = local[0]
  var count = length[]
  if limit < length[]:
    length[] = limit
    count = limit
  if count != 0:
    let off = bsAlignRead(self)
    if self.numberOfBitsUsed < off + count * 8:
      return false
    copyMem(dst, addr self.data[int(off shr 3)], int(count))
    self.readOffset = self.readOffset + count * 8
  true

proc readAlignedBytesSafe(self: var RakBitStream, a0: ptr char, a1: var int32, a2: int32): bool {.impl: "raknetbitstream_readAlignedBytesSafe".} =
  bsReadAlignedSafe(self, a0, cast[ptr uint32](addr a1), cast[uint32](a2))

proc readAlignedBytesSafe(self: var RakBitStream, a0: ptr char, a1: var uint32, a2: uint32): bool {.impl: "raknetbitstream_readAlignedBytesSafeV2".} =
  bsReadAlignedSafe(self, a0, addr a1, a2)

proc readAlignedBytesSafeAlloc(self: var RakBitStream, a0: ptr pointer, a1: var int32, a2: uint32): bool {.impl: "raknetbitstream_readAlignedBytesSafeAlloc".} =
  readAlignedBytesSafeAlloc(self, a0, cast[ptr uint32](addr a1)[], a2)

proc readAlignedBytesSafeAlloc(self: var RakBitStream, a0: ptr pointer, a1: var uint32, a2: uint32): bool {.impl: "raknetbitstream_readAlignedBytesSafeAllocV2".} =
  rakFreeEx(a0[], bsFile, 0x19b)
  a0[] = nil
  var local: array[4, uint8]
  if not readCompressed(self, addr local[0], 0x20, true):
    return false
  let lenBytes = cast[ptr UncheckedArray[uint8]](addr a1)
  lenBytes[0] = local[3]
  lenBytes[1] = local[2]
  lenBytes[2] = local[1]
  lenBytes[3] = local[0]
  var count = a1
  if a2 < a1:
    a1 = a2
    count = a2
  if count == 0:
    return true
  let dest = rakMallocEx(count, bsFile, 0x1a3)
  a0[] = dest
  let n = a1
  if n == 0:
    return false
  let off = bsAlignRead(self)
  if self.numberOfBitsUsed < off + n * 8:
    return false
  copyMem(dest, addr self.data[int(off shr 3)], int(n))
  self.readOffset = self.readOffset + n * 8
  true

proc setData(self: var RakBitStream, a0: ptr uint8) {.impl: "raknetbitstream_setData".} =
  self.data = bytes(a0)
  self.copyData = false

proc writeCompressed(self: var RakBitStream, a0: ptr uint8, a1: uint32, a2: bool) {.impl: "raknetbitstream_writeCompressed".} =
  let src = bytes(a0)
  var current = int32(a1 shr 3) - 1
  var top = src[current]
  let match = if a2: 0'u8 else: 0xff'u8
  while current != 0:
    if top != match:
      write0(self)
      writeBits(self, a0, uint32(current) * 8 + 8, true)
      return
    write1(self)
    top = src[current - 1]
    dec current
  if a2:
    if top < 0x10:
      write1(self)
      writeBits(self, addr src[current], 4, true)
      return
  elif 0xef < top:
    write1(self)
    writeBits(self, addr src[current], 4, true)
    return
  write0(self)
  writeBits(self, addr src[current], 8, true)

proc readCompressed(self: var RakBitStream, a0: ptr uint8, a1: uint32, a2: bool): bool {.impl: "raknetbitstream_readCompressed".} =
  let dst = bytes(a0)
  let fill = if a2: 0'u8 else: 0xf0'u8
  let match = if a2: 0'u8 else: 0xff'u8
  var off = self.readOffset
  var next = off + 1
  var fail = self.numberOfBitsUsed < next
  var current = int32(a1 shr 3) - 1
  while current != 0:
    if fail:
      return false
    let b = self.data[int(off shr 3)]
    self.readOffset = next
    if (uint32(b) and (0x80'u32 shr (off and 7))) == 0:
      return readBits(self, a0, uint32(current) * 8 + 8, true)
    dst[current] = match
    off = self.readOffset
    next = off + 1
    fail = self.numberOfBitsUsed < next
    dec current
  if fail:
    return false
  let b = self.data[int(off shr 3)]
  self.readOffset = next
  if (uint32(b) and (0x80'u32 shr (off and 7))) == 0:
    if not readBits(self, a0, 8, true):
      return false
  else:
    if not readBits(self, a0, 4, true):
      return false
    dst[0] = dst[0] or fill
  true

proc getNumberOfBitsAllocated(self: RakBitStream): uint32 {.impl: "raknetbitstream_getNumberOfBitsAllocated".} =
  self.numberOfBitsAllocated

proc padWithZeroToByteLength(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_padWithZeroToByteLength".} =
  let used0 = self.numberOfBitsUsed
  if ((used0 + 7) shr 3) < a0:
    let pad = (not (used0 + 7)) and 7
    self.numberOfBitsUsed = pad + used0
    let count = a0 - ((pad + 7 + used0) shr 3)
    let bits = count * 8
    bsRoom(self, bits)
    zeroMem(addr self.data[int((self.numberOfBitsUsed + 7) shr 3)], int(count))
    self.numberOfBitsUsed = self.numberOfBitsUsed + bits

proc bsNlz(x: uint64, width: int32): int32 =
  var v = x
  var n = width
  var step = int32(width div 2)
  while step >= 4 or step == 2:
    let y = v shr uint64(step)
    if y != 0:
      n -= step
      v = y
    step = step div 2
  if (v shr 1) != 0:
    return n - 2
  n - int32(v)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: int8): int32 {.impl: "raknetbitstream_numberOfLeadingZeroes".} =
  bsNlz(uint64(cast[uint8](a0)), 8)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: uint8): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV2".} =
  bsNlz(uint64(a0), 8)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: int16): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV3".} =
  bsNlz(uint64(cast[uint16](a0)), 16)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: uint16): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV4".} =
  bsNlz(uint64(a0), 16)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: int32): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV5".} =
  bsNlz(uint64(cast[uint32](a0)), 32)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: uint32): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV6".} =
  bsNlz(uint64(a0), 32)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: int64): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV7".} =
  bsNlz(cast[uint64](a0), 64)

proc numberOfLeadingZeroes(T: typedesc[RakBitStream], a0: uint64): int32 {.impl: "raknetbitstream_numberOfLeadingZeroesV8".} =
  bsNlz(a0, 64)

proc assertStreamEmpty(self: var RakBitStream) {.impl: "raknetbitstream_assertStreamEmpty".} =
  discard

proc bsBitText(self: RakBitStream, dst: ptr UncheckedArray[char]) =
  let used = self.numberOfBitsUsed
  if used == 0:
    let text = "No bits\n"
    for i in 0 ..< text.len:
      dst[i] = text[i]
    dst[text.len] = '\0'
    return
  var pos = 0'u32
  if 7 < used + 7:
    var byteIndex = 0'u32
    while true:
      var low = 0'u32
      if byteIndex == ((used - 1) shr 3):
        low = (not (used - 1)) and 7
      var bit = 7'u32
      var here = pos
      while true:
        here = pos
        dst[int(here)] = if ((uint32(self.data[int(byteIndex)]) shr (bit and 0x1f)) and 1) != 0: '1' else: '0'
        if bit == 0:
          break
        bit -= 1
        pos = here + 1
        if not (low <= bit):
          break
      pos = here + 2
      dst[int(here + 1)] = ' '
      if 1999 < pos:
        break
      byteIndex += 1
      if not (byteIndex < ((used + 7) shr 3)):
        break
  dst[int(pos)] = '\n'
  dst[int(pos + 1)] = '\0'

proc printBits(self: RakBitStream, a0: ptr char) {.impl: "raknetbitstream_printBits".} =
  bsBitText(self, cast[ptr UncheckedArray[char]](a0))

proc printBits(self: RakBitStream) {.impl: "raknetbitstream_printBitsV2".} =
  var text: array[2048, char]
  bsBitText(self, cast[ptr UncheckedArray[char]](addr text[0]))
  let log = RakNet.rakDebugLogCallback
  if not log.isNil:
    discard log("%s", [fmtArg($cast[cstring](addr text[0]))])

proc bsHexText(self: RakBitStream, dst: ptr UncheckedArray[char]) =
  let digits = "0123456789abcdef"
  if 7 < self.numberOfBitsUsed + 7:
    var i = 0'u32
    var pos = 0
    while true:
      let b = self.data[int(i)]
      dst[pos] = digits[int(b shr 4)]
      dst[pos + 1] = digits[int(b and 15)]
      dst[pos + 2] = ' '
      dst[pos + 3] = '\0'
      i += 1
      pos += 3
      if not (i < ((self.numberOfBitsUsed + 7) shr 3)):
        break

proc printHex(self: RakBitStream, a0: ptr char) {.impl: "raknetbitstream_printHex".} =
  bsHexText(self, cast[ptr UncheckedArray[char]](a0))

proc printHex(self: RakBitStream) {.impl: "raknetbitstream_printHexV2".} =
  var text: array[2048, char]
  bsHexText(self, cast[ptr UncheckedArray[char]](addr text[0]))
  let log = RakNet.rakDebugLogCallback
  if not log.isNil:
    discard log("%s", [fmtArg($cast[cstring](addr text[0]))])

proc copyData(self: RakBitStream, a0: ptr pointer): uint32 {.impl: "raknetbitstream_copyData".} =
  let size = (self.numberOfBitsUsed + 7) shr 3
  let dest = rakMallocEx(size, bsFile, 0x38a)
  a0[] = dest
  copyMem(dest, self.data, int(size))
  self.numberOfBitsUsed

proc ignoreBits(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_ignoreBits".} =
  self.readOffset = self.readOffset + a0

proc ignoreBytes(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_ignoreBytes".} =
  self.readOffset = self.readOffset + a0 * 8

proc setWriteOffset(self: var RakBitStream, a0: uint32) {.impl: "raknetbitstream_setWriteOffset".} =
  self.numberOfBitsUsed = a0

proc assertCopyData(self: var RakBitStream) {.impl: "raknetbitstream_assertCopyData".} =
  if not self.copyData:
    self.copyData = true
    if self.numberOfBitsAllocated == 0:
      self.data = nil
    else:
      let size = (self.numberOfBitsAllocated + 7) shr 3
      let dest = cast[ptr UncheckedArray[uint8]](rakMallocEx(size, bsFile, 0x3d5))
      copyMem(dest, self.data, int(size))
      self.data = dest

proc isNetworkOrderInternal(T: typedesc[RakBitStream]): bool {.impl: "raknetbitstream_isNetworkOrderInternal".} =
  false

proc reverseBytes(T: typedesc[RakBitStream], a0: ptr uint8, a1: ptr uint8, a2: uint32) {.impl: "raknetbitstream_reverseBytes".} =
  let src = bytes(a0)
  let dst = bytes(a1)
  var k = int(a2)
  var i = 0
  while k > 0:
    dst[i] = src[k - 1]
    inc i
    dec k

proc read(self: var RakBitStream, a0: ptr char): bool {.impl: "raknetbitstream_readV6".} =
  RakNetRakString.deserialize(a0, addr self)

proc read(self: var RakBitStream, a0: ptr uint8): bool {.impl: "raknetbitstream_readV7".} =
  RakNetRakString.deserialize(cast[ptr char](a0), addr self)

proc writeAlignedVar8(self: var RakBitStream, a0: cstring) {.impl: "raknetbitstream_writeAlignedVar8".} =
  bsRoom(self, 8)
  let src = cast[ptr UncheckedArray[uint8]](a0)
  self.data[int(self.numberOfBitsUsed shr 3)] = src[0]
  self.numberOfBitsUsed = self.numberOfBitsUsed + 8

proc readAlignedVar8(self: var RakBitStream, a0: ptr char): bool {.impl: "raknetbitstream_readAlignedVar8".} =
  let ok = self.readOffset + 8 <= self.numberOfBitsUsed
  if ok:
    a0[] = char(self.data[int(self.readOffset shr 3)])
    self.readOffset = self.readOffset + 8
  ok

proc writeAlignedVar16(self: var RakBitStream, a0: cstring) {.impl: "raknetbitstream_writeAlignedVar16".} =
  bsRoom(self, 16)
  let src = cast[ptr UncheckedArray[uint8]](a0)
  let at = int(self.numberOfBitsUsed shr 3)
  self.data[at] = src[1]
  self.data[at + 1] = src[0]
  self.numberOfBitsUsed = self.numberOfBitsUsed + 16

proc readAlignedVar16(self: var RakBitStream, a0: ptr char): bool {.impl: "raknetbitstream_readAlignedVar16".} =
  let ok = self.readOffset + 16 <= self.numberOfBitsUsed
  if ok:
    let dst = cast[ptr UncheckedArray[uint8]](a0)
    let at = int(self.readOffset shr 3)
    dst[0] = self.data[at + 1]
    dst[1] = self.data[at]
    self.readOffset = self.readOffset + 16
  ok

proc writeAlignedVar32(self: var RakBitStream, a0: cstring) {.impl: "raknetbitstream_writeAlignedVar32".} =
  bsRoom(self, 32)
  let src = cast[ptr UncheckedArray[uint8]](a0)
  let at = int(self.numberOfBitsUsed shr 3)
  self.data[at] = src[3]
  self.data[at + 1] = src[2]
  self.data[at + 2] = src[1]
  self.data[at + 3] = src[0]
  self.numberOfBitsUsed = self.numberOfBitsUsed + 32

proc readAlignedVar32(self: var RakBitStream, a0: ptr char): bool {.impl: "raknetbitstream_readAlignedVar32".} =
  let ok = self.readOffset + 32 <= self.numberOfBitsUsed
  if ok:
    let dst = cast[ptr UncheckedArray[uint8]](a0)
    let at = int(self.readOffset shr 3)
    dst[0] = self.data[at + 3]
    dst[1] = self.data[at + 2]
    dst[2] = self.data[at + 1]
    dst[3] = self.data[at]
    self.readOffset = self.readOffset + 32
  ok

proc bsFloat16Step(lo: float32, hi: float32, v: uint32): float32 =
  let unit = cast[float32](0x37800080'u32)
  ((hi - lo) * unit) * float32(v) + lo

proc readFloat16(self: var RakBitStream, a0: var float32, a1: float32, a2: float32): bool {.impl: "raknetbitstream_readFloat16".} =
  var raw: array[2, uint8]
  if not readBits(self, addr raw[0], 0x10, true):
    return false
  let v = bsFloat16Step(a1, a2, (uint32(raw[0]) shl 8) or uint32(raw[1]))
  a0 = v
  if a1 <= v:
    if a2 < v:
      a0 = a2
  else:
    a0 = a1
  true

proc bsFloat16Write(self: var RakBitStream, v: float32, lo: float32, hi: float32) =
  let top = cast[float32](0x477fff00'u32)
  let scaled = ((v - lo) * top) / (hi - lo)
  var clamped = 0.0'f32
  clamped = maxss(0.0'f32, scaled)
  clamped = minss(clamped, top)
  let n = cast[uint32](ftoi(clamped))
  var raw: array[2, uint8]
  raw[0] = uint8((n shr 8) and 0xff)
  raw[1] = uint8(n and 0xff)
  writeBits(self, addr raw[0], 0x10, true)

proc serializeFloat16(self: var RakBitStream, a0: bool, a1: var float32, a2: float32, a3: float32): bool {.impl: "raknetbitstream_serializeFloat16".} =
  if a0:
    bsFloat16Write(self, a1, a2, a3)
    return true
  var raw: array[2, uint8]
  if not readBits(self, addr raw[0], 0x10, true):
    return false
  let v = bsFloat16Step(a2, a3, (uint32(raw[0]) shl 8) or uint32(raw[1]))
  a1 = v
  if a2 <= v:
    if a3 < v:
      a1 = a3
  else:
    a1 = a2
  true

proc writeFloat16(self: var RakBitStream, a0: float32, a1: float32, a2: float32) {.impl: "raknetbitstream_writeFloat16".} =
  bsFloat16Write(self, a0, a1, a2)

proc write(self: var RakBitStream, a0: RakSystemAddress) {.impl: "raknetbitstream_writeV6".} =
  var version = a0.getIPVersion()
  writeBits(self, addr version, 8, true)
  if a0.getIPVersion() == 4:
    var inverted = not rakAddrU32(a0, 4)
    writeBits(self, cast[ptr uint8](addr inverted), 0x20, true)
    var port = rakAddrU16(a0, 2)
    writeBits(self, cast[ptr uint8](addr port), 0x10, true)
  else:
    var copy = a0
    writeBits(self, addr copy.address[0], 0xe0, true)
