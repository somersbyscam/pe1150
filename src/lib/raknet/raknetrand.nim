import api

proc seedMT(T: typedesc[RakNet], a0: uint32) {.impl: "raknetrand_seedMT".} =
  var word = a0 or 1
  RakNet.mtLeft = 0
  RakNet.mtState[0] = word
  for i in 1 .. 623:
    word = word * 0x10dcd'u32
    RakNet.mtState[i] = word

proc seedMT(T: typedesc[RakNet], a0: uint32, a1: ptr uint32, a2: var ptr uint32, a3: var int32) {.impl: "raknetrand_seedMTV2".} =
  let st = cast[ptr UncheckedArray[uint32]](a1)
  var word = a0 or 1
  a3 = 0
  st[0] = word
  for i in 1 .. 623:
    word = word * 0x10dcd'u32
    st[i] = word

proc reloadMT(T: typedesc[RakNet]) {.impl: "raknetrand_reloadMT".} =
  discard RakNet.reloadMT(addr RakNet.mtState[0], RakNet.mtNext, RakNet.mtLeft)

proc reloadMT(T: typedesc[RakNet], a0: ptr uint32, a1: var ptr uint32, a2: var int32): uint32 {.impl: "raknetrand_reloadMTV2".} =
  let st = cast[ptr UncheckedArray[uint32]](a0)
  if a2 < -1:

    RakNet.mtLeft = 0
    var word = 0x1105'u32
    RakNet.mtState[0] = word
    for i in 1 .. 623:
      word = word * 0x10dcd'u32
      RakNet.mtState[i] = word
  a2 = 0x26f
  a1 = addr st[1]
  var s0 = st[0]
  var s1 = st[1]
  var idx = 0x18d
  var next = 0
  var mag = 0'u32
  var cur = 0'u32
  while true:
    cur = s1
    mag = if (cur and 1) != 0: 0x9908b0df'u32 else: 0'u32
    st[idx - 0x18d] = mag xor (((cur and 0x7ffffffe'u32) or (s0 and 0x80000000'u32)) shr 1) xor st[idx]
    next = idx - 0x18b
    inc idx
    s0 = cur
    s1 = st[next]
    if idx == 0x270: break
  idx = 0
  var t = st[next]
  var prev = cur
  var w = 0'u32
  while true:
    w = t
    mag = if (w and 1) != 0: 0x9908b0df'u32 else: 0'u32
    st[idx + 0xe3] = mag xor (((w and 0x7ffffffe'u32) or (prev and 0x80000000'u32)) shr 1) xor st[idx]
    next = idx + 0xe5
    inc idx
    prev = w
    t = st[next]
    if idx == 0x18c: break
  let first = st[0]
  mag = if (first and 1) != 0: 0x9908b0df'u32 else: 0'u32
  st[0x26f] = mag xor (((first and 0x7ffffffe'u32) or (w and 0x80000000'u32)) shr 1) xor st[0x18c]
  rakTemper(first)

proc randomMT(T: typedesc[RakNet]): uint32 {.impl: "raknetrand_randomMT".} =
  if RakNet.mtLeft < 1:
    RakNet.mtLeft = RakNet.mtLeft -% 1
    return RakNet.reloadMT(addr RakNet.mtState[0], RakNet.mtNext, RakNet.mtLeft)
  let cell = cast[ptr UncheckedArray[uint32]](RakNet.mtNext)
  RakNet.mtLeft = RakNet.mtLeft -% 1
  RakNet.mtNext = addr cell[1]
  rakTemper(cell[0])

proc randomMT(T: typedesc[RakNet], a0: ptr uint32, a1: var ptr uint32, a2: var int32): uint32 {.impl: "raknetrand_randomMTV2".} =
  let left = a2
  a2 = left -% 1
  if left < 1:
    return RakNet.reloadMT(a0, a1, a2)
  let cell = cast[ptr UncheckedArray[uint32]](a1)
  a1 = addr cell[1]
  rakTemper(cell[0])

proc frandomMT(T: typedesc[RakNet]): float32 {.impl: "raknetrand_frandomMT".} =
  rakMtToFloat(RakNet.randomMT())

proc frandomMT(T: typedesc[RakNet], a0: ptr uint32, a1: var ptr uint32, a2: var int32): float32 {.impl: "raknetrand_frandomMTV2".} =
  rakMtToFloat(RakNet.randomMT(a0, a1, a2))

proc fillBufferMT(T: typedesc[RakNet], a0: pointer, a1: uint32) {.impl: "raknetrand_fillBufferMT".} =
  var dst = cast[ptr UncheckedArray[uint8]](a0)
  var left = a1
  var word = 0'u32
  while true:
    word = RakNet.randomMT()
    if left < 4: break
    copyMem(dst, addr word, 4)
    dst = cast[ptr UncheckedArray[uint8]](addr dst[4])
    left -= 4
  if left > 0:
    copyMem(dst, addr word, int(left))

proc fillBufferMT(T: typedesc[RakNet], a0: pointer, a1: uint32, a2: ptr uint32, a3: var ptr uint32, a4: var int32) {.impl: "raknetrand_fillBufferMTV2".} =
  var dst = cast[ptr UncheckedArray[uint8]](a0)
  var left = a1
  var word = 0'u32
  while true:
    word = RakNet.randomMT(a2, a3, a4)
    if left < 4: break
    copyMem(dst, addr word, 4)
    dst = cast[ptr UncheckedArray[uint8]](addr dst[4])
    left -= 4
  if left > 0:
    copyMem(dst, addr word, int(left))
