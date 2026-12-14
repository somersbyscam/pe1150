import api

proc extend(T: typedesc[LeveldbCrc32c], a0: uint32, a1: LeveldbBuf, a2: uint32): uint32 {.impl: "leveldbcrc32c_extend".} =
  var p = a1
  let e = ldbAt(a1, a2)
  var l = not a0
  template step1() =
    l = ldbCrcTable[0][int((l and 0xff) xor uint32(p[0]))] xor (l shr 8)
    p = ldbAt(p, 1)
  template step4() =
    let c = l xor ldbDecodeFixed32(p)
    p = ldbAt(p, 4)
    l = ldbCrcTable[3][int(c and 0xff)] xor ldbCrcTable[2][int((c shr 8) and 0xff)] xor
        ldbCrcTable[1][int((c shr 16) and 0xff)] xor ldbCrcTable[0][int(c shr 24)]
  var x = cast[LeveldbBuf]((cast[uint](p) + 3) and not 3'u)
  if ldbLess(e, x) or x == p:
    x = p
  while p != x:
    step1()
  while ldbDiff(e, p) >= 16:
    step4()
    step4()
    step4()
    step4()
  while ldbDiff(e, p) >= 4:
    step4()
  while p != e:
    step1()
  not l
