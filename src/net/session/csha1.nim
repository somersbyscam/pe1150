import api

func rol(v: uint32, n: int): uint32 {.inline.} =
  (v shl n) or (v shr (32 - n))

func byteAt(p: ptr uint8, i: int): ptr uint8 {.inline.} =
  cast[ptr uint8](cast[uint](p) + uint(i))

proc resetState(self: var CSHA1) =
  self.state[0] = 0x67452301'u32
  self.state[1] = 0xefcdab89'u32
  self.state[2] = 0x98badcfe'u32
  self.state[3] = 0x10325476'u32
  self.state[4] = 0xc3d2e1f0'u32
  self.count[0] = 0
  self.count[1] = 0

proc reportText(self: CSHA1, reportType: int32, text: var string): bool =
  const hex = "0123456789ABCDEF"
  if (reportType or 2) == 2:
    for i in 0 ..< 20:
      if i != 0 and reportType == 0:
        text.add(' ')
      text.add(hex[int(self.digest[i] shr 4)])
      text.add(hex[int(self.digest[i] and 0xf)])
    return true
  if reportType == 1:
    for i in 0 ..< 20:
      if i != 0:
        text.add(' ')
      text.add($self.digest[i])
    return true
  false

proc construct(self: var CSHA1) {.impl: "csha1_construct".} =
  self.blockPtr = addr self.workspace[0]
  self.resetState()

proc Reset(self: var CSHA1) {.impl: "csha1_Reset".} =
  self.resetState()

proc destruct(self: var CSHA1) {.impl: "csha1_destruct".} =
  self.resetState()

proc Transform(self: var CSHA1, state: ptr uint32, buffer: ptr uint8) {.impl: "csha1_Transform".} =
  let st = cast[ptr UncheckedArray[uint32]](state)
  copyMem(addr self.workspace[0], buffer, 64)
  var a = st[0]
  var b = st[1]
  var c = st[2]
  var d = st[3]
  var e = st[4]
  for i in 0 ..< 80:
    var w: uint32
    if i < 16:
      let v = self.workspace[i]
      w = (v shr 24) or ((v and 0xff0000'u32) shr 8) or ((v and 0xff00'u32) shl 8) or (v shl 24)
    else:
      w = rol(self.workspace[(i + 13) and 15] xor self.workspace[(i + 8) and 15] xor
        self.workspace[(i + 2) and 15] xor self.workspace[i and 15], 1)
    self.workspace[i and 15] = w
    var f: uint32
    var k: uint32
    if i < 20:
      f = ((c xor d) and b) xor d
      k = 0x5a827999'u32
    elif i < 40:
      f = b xor c xor d
      k = 0x6ed9eba1'u32
    elif i < 60:
      f = ((b or c) and d) or (b and c)
      k = 0x8f1bbcdc'u32
    else:
      f = b xor c xor d
      k = 0xca62c1d6'u32
    let t = rol(a, 5) + f + e + k + w
    e = d
    d = c
    c = rol(b, 30)
    b = a
    a = t
  st[0] = st[0] + a
  st[1] = st[1] + b
  st[2] = st[2] + c
  st[3] = st[3] + d
  st[4] = st[4] + e

proc Update(self: var CSHA1, data: ptr uint8, size: uint32) {.impl: "csha1_Update".} =
  let old = self.count[0]
  var j = (old shr 3) and 0x3f
  self.count[0] = old + (size shl 3)
  if self.count[0] < old:
    self.count[1] = self.count[1] + 1
  self.count[1] = self.count[1] + (size shr 29)
  var i: uint32 = 0
  if j + size > 0x3f'u32:
    i = 0x40'u32 - j
    copyMem(addr self.buffer[int(j)], data, int(i))
    self.Transform(addr self.state[0], addr self.buffer[0])
    while i + 0x3f'u32 < size:
      self.Transform(addr self.state[0], byteAt(data, int(i)))
      i = i + 0x40
    j = 0
  if size != i:
    copyMem(addr self.buffer[int(j)], byteAt(data, int(i)), int(size - i))

proc HashFile(self: var CSHA1, path: cstring): bool {.impl: "csha1_HashFile".} =
  if path == nil:
    return false
  let file = stdioFopen($path, "rb")
  if file == nil:
    return false
  var buffer = newSeq[uint8](0x80200)
  while true:
    let count = stdioFread(addr buffer[0], 1'u32, 0x80200'u32, file)
    if count == 0:
      break
    self.Update(addr buffer[0], count)
    if count <= 0x801ff'u32:
      break
  result = stdioFeof(file) != 0
  discard stdioFclose(file)

proc Final(self: var CSHA1) {.impl: "csha1_Final".} =
  var finalCount: array[8, uint8]
  for i in 0 ..< 8:
    finalCount[i] = uint8((self.count[if i >= 4: 0 else: 1] shr ((3 - (i and 3)) * 8)) and 0xff)
  var one = 0x80'u8
  self.Update(addr one, 1)
  while (self.count[0] and 0x1f8'u32) != 0x1c0'u32:
    var zero = 0'u8
    self.Update(addr zero, 1)
  self.Update(addr finalCount[0], 8)
  for i in 0 ..< 20:
    self.digest[i] = uint8((self.state[i shr 2] shr ((3 - (i and 3)) * 8)) and 0xff)
  for i in 0 ..< 64:
    self.buffer[i] = 0
  for i in 0 ..< 5:
    self.state[i] = 0
  self.count[0] = 0
  self.count[1] = 0
  self.Transform(addr self.state[0], addr self.buffer[0])

proc ReportHash_a(self: CSHA1, output: ptr char, reportType: CSHA1REPORT_TYPE): bool {.impl: "csha1_ReportHasha".} =
  if output == nil:
    return false
  var text: string
  if not self.reportText(int32(reportType), text):
    return false
  copyMem(output, cstring(text), text.len + 1)
  true

proc ReportHash(self: CSHA1, output: ptr char, reportType: CSHA1REPORT_TYPE): bool {.impl: "csha1_ReportHash".} =
  if output == nil:
    return false
  var text: string
  if not self.reportText(int32(reportType), text):
    return false
  copyMem(output, cstring(text), text.len + 1)
  true

proc ReportHashStl(self: CSHA1, output: var string, reportType: CSHA1REPORT_TYPE): bool {.impl: "csha1_ReportHashStl".} =
  var text: string
  if not self.reportText(int32(reportType), text):
    return false
  output = text
  true

proc GetHash(self: CSHA1, dest: ptr uint8): bool {.impl: "csha1_GetHash".} =
  if dest == nil:
    return false
  copyMem(dest, unsafeAddr self.digest[0], 20)
  true

proc GetHash(self: CSHA1): ptr uint8 {.impl: "csha1_GetHashV2".} =
  unsafeAddr self.digest[0]

proc HMAC(T: typedesc[CSHA1], a0: ptr uint8, a1: int32, a2: ptr uint8, a3: int32, a4: ptr uint8) {.impl: "csha1_HMAC".} =
  var keyLen = a1
  if keyLen > 0x40:
    keyLen = 0x40
  var inner: array[64, uint8]
  var outer: array[64, uint8]
  if keyLen > 0:
    copyMem(addr inner[0], a0, int(keyLen))
    copyMem(addr outer[0], a0, int(keyLen))
  for i in 0 ..< 64:
    inner[i] = inner[i] xor 0x36
    outer[i] = outer[i] xor 0x5c
  var first: CSHA1
  first.blockPtr = addr first.workspace[0]
  first.resetState()
  first.count[0] = 0x200
  first.Transform(addr first.state[0], addr inner[0])
  first.buffer = inner
  first.Update(a2, cast[uint32](a3))
  first.Final()
  var second: CSHA1
  second.blockPtr = addr second.workspace[0]
  second.resetState()
  second.count[0] = 0x200
  second.Transform(addr second.state[0], addr outer[0])
  second.buffer = outer
  second.Update(addr first.digest[0], 0x14)
  second.Final()
  copyMem(a4, addr second.digest[0], 20)
