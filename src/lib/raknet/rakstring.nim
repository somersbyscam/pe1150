import api
import core/util/coreutiltext

const rsFile = "C:\\DarwinWork\\14\\s\\handheld\\project\\VS2015\\dependencies\\Raknet\\Raknet.Shared\\..\\..\\..\\..\\..\\src-deps\\raknet\\RakString.cpp"

type
  RsShared = ptr RakNetRakStringSharedString
  RsChars = ptr UncheckedArray[char]

var
  rsPoolMutex: RakNetSimpleMutex
  rsPoolMutexReady: bool
  rsToStringIndexS: int32
  rsToStringBufS: array[0x40 * 0x40, char]
  rsToStringIndexU: int32
  rsToStringBufU: array[0x40 * 0x40, char]
  rsEmptyChars: array[1, char]

proc asCharArray(p: ptr char): RsChars = cast[RsChars](p)

proc cLen(p: ptr char): int =
  let s = asCharArray(p)
  while s[result] != '\0':
    inc result

proc cCopy(dst: ptr char, src: ptr char, n: int) =
  let d = asCharArray(dst)
  let s = asCharArray(src)
  for i in 0 ..< n:
    d[i] = s[i]

proc cCat(dst: ptr char, src: ptr char) =
  let at = cLen(dst)
  cCopy(cast[ptr char](addr asCharArray(dst)[at]), src, cLen(src) + 1)

proc cCmp(a: ptr char, b: ptr char): int32 =
  let x = asCharArray(a)
  let y = asCharArray(b)
  var i = 0
  while true:
    if x[i] != y[i]:
      return int32(uint8(x[i])) - int32(uint8(y[i]))
    if x[i] == '\0':
      return 0
    inc i

proc cNCmp(a: ptr char, b: ptr char, n: int): int32 =
  let x = asCharArray(a)
  let y = asCharArray(b)
  var i = 0
  while i < n:
    if x[i] != y[i]:
      return int32(uint8(x[i])) - int32(uint8(y[i]))
    if x[i] == '\0':
      return 0
    inc i

proc asCharPointer(c: cstring): ptr char = cast[ptr char](c)

type RsVaList = object
  at: uint

proc formatNext(src: var RsVaList, want: FormatWant): FormatSlot =
  var bits = 0'u64
  if src.at != 0:
    bits = cast[ptr uint64](src.at)[]
    src.at += 8
  case want
  of fwInt:
    result.i = cast[int64](bits)
  of fwFloat:
    result.f = cast[float64](bits)
  of fwString:
    let p = cast[ptr char](bits)
    if p.isNil:
      result.s = "(null)"
    else:
      let n = cLen(p)
      result.s = newString(n)
      for k in 0 ..< n:
        result.s[k] = asCharArray(p)[k]

proc rsVsnprintf(buf: ptr char, size: int, fmt: ptr char, args: pointer): int =
  var src = RsVaList(at: cast[uint](args))
  var format = newString(cLen(fmt))
  for k in 0 ..< format.len:
    format[k] = asCharArray(fmt)[k]
  let text = formatBionic(format, src)
  if size > 0:
    let n = min(text.len, size - 1)
    for k in 0 ..< n:
      asCharArray(buf)[k] = text[k]
    asCharArray(buf)[n] = '\0'
  text.len

proc rsWord(p: pointer): uint64 = cast[uint64](p)

proc rsEmpty(): RsShared =
  result = addr stat_RakNetRakString_emptyString
  if result.cStr != addr rsEmptyChars[0]:
    result.cStr = addr rsEmptyChars[0]
    result.bigString = addr rsEmptyChars[0]

proc getPoolMutex(T: typedesc[RakNet]): ptr RakNetSimpleMutex {.impl: "raknetrakstring_getPoolMutex".} =
  if not rsPoolMutexReady:
    construct(rsPoolMutex)
    rsPoolMutexReady = true
  addr rsPoolMutex

proc rsPoolLock() = lock(getPoolMutex(RakNet)[])
proc rsPoolUnlock() = unlock(getPoolMutex(RakNet)[])

proc rsLockShared(s: RsShared) =
  if not s.refCountMutex.isNil:
    lock(s.refCountMutex[])

proc rsUnlockShared(s: RsShared) =
  if not s.refCountMutex.isNil:
    unlock(s.refCountMutex[])

proc rsNewShared(line: uint32): RsShared =
  result = cast[RsShared](rakMallocEx(0x84, rsFile, line))
  let m = cast[ptr RakNetSimpleMutex](allocShared0(sizeof(RakNetSimpleMutex)))
  construct(m[])
  result.refCountMutex = m

proc rsPush(s: RsShared) =
  let list = addr stat_RakNetRakString_freeList
  if list.listSize == list.allocationSize:
    listGrow(list[])
  list.listArray[int(list.listSize)] = s
  list.listSize = list.listSize + 1

proc rsTake(line: uint32): RsShared =
  let list = addr stat_RakNetRakString_freeList
  if list.listSize == 0:
    for k in 0 ..< 0x80:
      rsPush(rsNewShared(line))
  result = list.listArray[int(list.listSize) - 1]
  if list.listSize != 0:
    list.listSize = list.listSize - 1

proc rsAllocate(self: var RakNetRakString, size: uint32) =
  rsPoolLock()
  self.sharedString = rsTake(0x536)
  rsPoolUnlock()
  let s = self.sharedString
  s.refCount = 1
  if size < 0x71:
    s.bytesUsed = 0x70
    s.cStr = addr s.smallString[0]
  else:
    s.bytesUsed = size * 2
    let p = cast[ptr char](rakMallocEx(size * 2, rsFile, 0x54a))
    s.bigString = p
    s.cStr = p

proc rsGrow(s: RsShared, size: uint32) =
  let used = s.bytesUsed
  if size <= used:
    return
  var wanted = 0x70'u32
  if size > 0x70:
    wanted = size * 2
  if used < 0x71 and wanted > 0x70:
    let p = cast[ptr char](rakMallocEx(wanted, rsFile, 0xa5))
    s.bigString = p
    cCopy(p, addr s.smallString[0], cLen(addr s.smallString[0]) + 1)
    s.cStr = s.bigString
  elif used > 0x70:
    let p = cast[ptr char](rakReallocEx(s.bigString, wanted, rsFile, 0xab))
    s.bigString = p
    s.cStr = p
  s.bytesUsed = wanted

proc rsSetText(self: var RakNetRakString, text: ptr char) =
  if text.isNil or text[] == '\0':
    self.sharedString = rsEmpty()
  else:
    let n = cLen(text)
    rsAllocate(self, uint32(n + 1))
    cCopy(self.sharedString.cStr, text, n + 1)

proc rsShare(self: var RakNetRakString, src: RakNetRakString) =
  let s = src.sharedString
  if s != rsEmpty():
    rsLockShared(s)
    let c = s.refCount
    if c == 0:
      self.sharedString = rsEmpty()
    else:
      self.sharedString = s
      s.refCount = c + 1
    rsUnlockShared(s)

proc rsFree(self: var RakNetRakString) =
  let s = self.sharedString
  if s == rsEmpty():
    return
  rsLockShared(s)
  s.refCount = s.refCount - 1
  let left = s.refCount
  rsUnlockShared(s)
  if left == 0:
    if s.bytesUsed > 0x70:
      rakFreeEx(s.bigString, rsFile, 0x5f4)
    rsPoolLock()
    rsPush(s)
    rsPoolUnlock()
  self.sharedString = rsEmpty()

proc rsClone(self: var RakNetRakString) =
  let s = self.sharedString
  if s == rsEmpty():
    return
  rsLockShared(s)
  if s.refCount == 1:
    rsUnlockShared(s)
  else:
    s.refCount = s.refCount - 1
    rsUnlockShared(s)
    let text = self.sharedString.cStr
    if text.isNil or text[] == '\0':
      self.sharedString = rsEmpty()
    else:
      let n = cLen(text)
      rsAllocate(self, uint32(n + 1))
      cCopy(self.sharedString.cStr, text, n + 1)

proc rsAppend(self: var RakNetRakString, text: ptr char) =
  if text.isNil or text[] == '\0':
    return
  if self.sharedString == rsEmpty():
    rsSetText(self, text)
  else:
    rsClone(self)
    let add = cLen(text)
    let s = self.sharedString
    let have = cLen(s.cStr)
    rsGrow(s, uint32(add + 1 + have))
    cCat(self.sharedString.cStr, text)

proc rsAssign(self: var RakNetRakString, src: RakNetRakString) =
  rsFree(self)
  rsShare(self, src)

proc rakStringComp(T: typedesc[RakNetRakString], a0: RakNetRakString, a1: RakNetRakString): int32 {.impl: "raknetrakstring_rakStringComp".} =
  cCmp(a0.sharedString.cStr, a1.sharedString.cStr)

proc strCmp(self: RakNetRakString, a0: RakNetRakString): int32 {.impl: "raknetrakstring_strCmp".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr)

proc construct(self: var RakNetRakString) {.impl: "raknetrakstring_construct".} =
  self.sharedString = rsEmpty()

proc construct(self: var RakNetRakString, a0: ptr RakNetRakStringSharedString) {.impl: "raknetrakstring_constructV2".} =
  self.sharedString = a0

proc construct(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_constructV3".} =
  var two = [a0, '\0']
  if a0 == '\0':
    self.sharedString = rsEmpty()
  else:
    rsAllocate(self, 2)
    cCopy(self.sharedString.cStr, addr two[0], 2)

proc assign(self: var RakNetRakString, a0: cstring) {.impl: "raknetrakstring_assign".} =
  rsSetText(self, asCharPointer(a0))

proc construct(self: var RakNetRakString, a0: uint8) {.impl: "raknetrakstring_constructV4".} =
  construct(self, char(a0))

proc assign(self: var RakNetRakString, a0: cstring, a1: ptr char) {.impl: "raknetrakstring_assignV2".} =
  let fmt = asCharPointer(a0)
  if fmt.isNil or fmt[] == '\0':
    self.sharedString = rsEmpty()
    return
  var local: array[512, char]
  let n = rsVsnprintf(addr local[0], 0x200, fmt, a1)
  if n == -1 or cLen(fmt) > 0x1fe:

    var size = 0x1fa0'u32
    var buf = cast[ptr char](rakReallocEx(nil, size, rsFile, 0x571))
    if buf.isNil:
      (RakNet.notifyOutOfMemory)(rsFile, 0x574)
      if local[0] == '\0':
        self.sharedString = rsEmpty()
      else:
        rsSetText(self, addr local[0])
      return
    var last = buf
    while true:
      last = buf
      let r = rsVsnprintf(last, int(size), fmt, a1)
      if r != -1:
        if last[] == '\0':
          self.sharedString = rsEmpty()
        else:
          rsSetText(self, last)
        rakFreeEx(last, rsFile, 0x584)
        return
      size = size * 2
      buf = cast[ptr char](rakReallocEx(last, size, rsFile, 0x571))
      if buf.isNil:
        break
    (RakNet.notifyOutOfMemory)(rsFile, 0x574)
    if last[] == '\0':
      self.sharedString = rsEmpty()
    else:
      rsSetText(self, last)
    rakFreeEx(last, rsFile, 0x578)
    return
  if local[0] == '\0':
    self.sharedString = rsEmpty()
  else:
    rsSetText(self, addr local[0])

proc construct(self: var RakNetRakString, a0: ptr uint8, a1: pointer) {.impl: "raknetrakstring_constructV5".} =
  assign(self, cast[cstring](a0), cast[ptr char](a1))

proc construct(self: var RakNetRakString, a0: cstring, a1: pointer) {.impl: "raknetrakstring_constructV6".} =
  assign(self, a0, cast[ptr char](a1))

proc construct(self: var RakNetRakString, a0: RakNetRakString) {.impl: "raknetrakstring_constructV7".} =
  self.sharedString = rsEmpty()
  rsShare(self, a0)

proc destruct(self: var RakNetRakString) {.impl: "raknetrakstring_destruct".} =
  rsFree(self)

proc free(self: var RakNetRakString) {.impl: "raknetrakstring_free".} =
  rsFree(self)

proc assign(self: var RakNetRakString, a0: RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_assignV3".} =
  rsAssign(self, a0)
  addr self

proc assign2(self: var RakNetRakString, a0: cstring): ptr RakNetRakString {.impl: "raknetrakstring_assign2".} =
  rsFree(self)
  rsSetText(self, asCharPointer(a0))
  addr self

proc assign(self: var RakNetRakString, a0: ptr char): ptr RakNetRakString {.impl: "raknetrakstring_assignV4".} =
  rsFree(self)
  rsSetText(self, a0)
  addr self

proc assign(self: var RakNetRakString, a0: ptr uint8): ptr RakNetRakString {.impl: "raknetrakstring_assignV5".} =
  rsFree(self)
  rsSetText(self, cast[ptr char](a0))
  addr self

proc assign2(self: var RakNetRakString, a0: ptr uint8): ptr RakNetRakString {.impl: "raknetrakstring_assign2V2".} =
  rsFree(self)
  rsSetText(self, cast[ptr char](a0))
  addr self

proc assign(self: var RakNetRakString, a0: char): ptr RakNetRakString {.impl: "raknetrakstring_assignV6".} =
  var two = [a0, '\0']
  rsFree(self)
  if a0 == '\0':
    self.sharedString = rsEmpty()
  else:
    rsAllocate(self, 2)
    cCopy(self.sharedString.cStr, addr two[0], 2)
  addr self

proc realloc(self: var RakNetRakString, a0: ptr RakNetRakStringSharedString, a1: uint32) {.impl: "raknetrakstring_realloc".} =
  rsGrow(a0, a1)

proc `+=`(self: var RakNetRakString, a0: RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_operator".} =
  if a0.sharedString != rsEmpty():
    if self.sharedString == rsEmpty():
      rsAssign(self, a0)
    else:
      rsClone(self)
      let rhs = a0.sharedString.cStr
      let addLen = cLen(rhs)
      let s = self.sharedString
      let have = cLen(s.cStr)

      rsGrow(s, uint32(addLen + 1 + have * 2))
      cCat(self.sharedString.cStr, a0.sharedString.cStr)
  addr self

proc isEmpty(self: RakNetRakString): bool {.impl: "raknetrakstring_isEmpty".} =
  self.sharedString == rsEmpty()

proc clone(self: var RakNetRakString) {.impl: "raknetrakstring_clone".} =
  rsClone(self)

proc getLength(self: RakNetRakString): uint32 {.impl: "raknetrakstring_getLength".} =
  uint32(cLen(self.sharedString.cStr))

proc `+=`(self: var RakNetRakString, a0: cstring): ptr RakNetRakString {.impl: "raknetrakstring_operatorV2".} =
  rsAppend(self, asCharPointer(a0))
  addr self

proc `+=`(self: var RakNetRakString, a0: ptr char) {.impl: "raknetrakstring_operatorV3".} =
  rsAppend(self, a0)

proc `+=`(self: var RakNetRakString, a0: ptr uint8) {.impl: "raknetrakstring_operatorV4".} =
  rsAppend(self, cast[ptr char](a0))

proc `+=2`(self: var RakNetRakString, a0: ptr uint8) {.impl: "raknetrakstring_2".} =
  rsAppend(self, cast[ptr char](a0))

proc `+=`(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_operatorV5".} =
  var two = [a0, '\0']
  rsAppend(self, addr two[0])

proc `[]`(self: RakNetRakString, a0: uint32): uint8 {.impl: "raknetrakstring_operatorV6".} =
  uint8(asCharArray(self.sharedString.cStr)[int(a0)])

proc `==`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV7".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) == 0

proc `==`(self: RakNetRakString, a0: cstring): bool {.impl: "raknetrakstring_operatorV8".} =
  cCmp(self.sharedString.cStr, asCharPointer(a0)) == 0

proc `==`(self: RakNetRakString, a0: ptr char): bool {.impl: "raknetrakstring_operatorV9".} =
  cCmp(self.sharedString.cStr, a0) == 0

proc `<`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV10".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) < 0

proc `<=`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV11".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) <= 0

proc `>`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV12".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) > 0

proc `>=`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV13".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) >= 0

proc `!=`(self: RakNetRakString, a0: RakNetRakString): bool {.impl: "raknetrakstring_operatorV14".} =
  cCmp(self.sharedString.cStr, a0.sharedString.cStr) != 0

proc `!=`(self: RakNetRakString, a0: cstring): bool {.impl: "raknetrakstring_operatorV15".} =
  cCmp(self.sharedString.cStr, asCharPointer(a0)) != 0

proc `!=`(self: RakNetRakString, a0: ptr char): bool {.impl: "raknetrakstring_operatorV16".} =
  cCmp(self.sharedString.cStr, a0) != 0

proc `+`(a0: RakNetRakString, a1: RakNetRakString): RakNetRakString {.impl: "raknetrakstring_operatorV17".} =
  let l = a0.sharedString
  let r = a1.sharedString
  let empty = rsEmpty()
  if l == empty:
    if r == empty:
      result.sharedString = empty
      return
    rsLockShared(r)
    if r.refCount != 0:
      r.refCount = r.refCount + 1
      rsUnlockShared(r)
      result.sharedString = r
      return
    rsUnlockShared(r)
    rsLockShared(l)
    l.refCount = l.refCount + 1
    rsUnlockShared(l)
    result.sharedString = l
    return
  if r == empty:
    rsLockShared(l)
    l.refCount = l.refCount + 1
    rsUnlockShared(l)
    result.sharedString = l
    return
  let ll = cLen(l.cStr)
  let rl = cLen(r.cStr)
  var size = 0x70'u32
  if 0x70 < ll + 1 + rl:
    size = uint32((ll + rl) * 2 + 2)
  rsPoolLock()
  let s = rsTake(0x145)
  rsPoolUnlock()
  s.bytesUsed = size
  s.refCount = 1
  var dest: ptr char
  if size < 0x71:
    dest = addr s.smallString[0]
  else:
    dest = cast[ptr char](rakMallocEx(size, rsFile, 0x159))
    s.bigString = dest
  s.cStr = dest
  cCopy(dest, l.cStr, ll + 1)
  cCat(s.cStr, r.cStr)
  result.sharedString = s

proc lockMutex(T: typedesc[RakNetRakString]) {.impl: "raknetrakstring_lockMutex".} =
  rsPoolLock()

proc unlockMutex(T: typedesc[RakNetRakString]) {.impl: "raknetrakstring_unlockMutex".} =
  rsPoolUnlock()

proc toLower(self: var RakNetRakString): ptr char {.impl: "raknetrakstring_toLower".} =
  rsClone(self)
  let n = cLen(self.sharedString.cStr)
  for k in 0 ..< n:
    let c = asCharArray(self.sharedString.cStr)[k]
    if c in {'A' .. 'Z'}:
      asCharArray(self.sharedString.cStr)[k] = char(uint8(c) + 0x20)
  self.sharedString.cStr

proc toLower(self: var RakNetRakString, a0: uint8): uint8 {.impl: "raknetrakstring_toLowerV2".} =
  if a0 in {uint8('A') .. uint8('Z')}: a0 + 0x20 else: a0

proc toUpper(self: var RakNetRakString): ptr char {.impl: "raknetrakstring_toUpper".} =
  rsClone(self)
  let n = cLen(self.sharedString.cStr)
  for k in 0 ..< n:
    let c = asCharArray(self.sharedString.cStr)[k]
    if c in {'a' .. 'z'}:
      asCharArray(self.sharedString.cStr)[k] = char(uint8(c) - 0x20)
  self.sharedString.cStr

proc toUpper(self: var RakNetRakString, a0: uint8): uint8 {.impl: "raknetrakstring_toUpperV2".} =
  if a0 in {uint8('a') .. uint8('z')}: a0 - 0x20 else: a0

proc set(self: var RakNetRakString, a0: cstring, a1: pointer) {.impl: "raknetrakstring_set".} =
  rsFree(self)
  assign(self, a0, cast[ptr char](a1))

proc clear(self: var RakNetRakString) {.impl: "raknetrakstring_clear".} =
  rsFree(self)

proc rsUtf8Length(s: RsChars): int32 =
  var count = 0'i32
  var next = 0
  var start = 0
  while true:
    var at = next
    while cast[int8](s[at]) > 0:
      next = at + 1
      at = next
    count = count + int32(at - start)
    var b = uint8(s[at])
    while true:
      if b == 0:
        return count
      if cast[int8](b) > 0:
        break
      if (b and 0xf0) == 0xf0:
        at += 4
      elif (b and 0xf0) == 0xe0:
        at += 3
      else:
        at += 2
      inc count
      b = uint8(s[at])
    next = at + 1
    start = at

proc porges_strlen2(T: typedesc[RakNet], a0: ptr char): int32 {.impl: "raknetrakstring_porgesstrlen2".} =
  rsUtf8Length(asCharArray(a0))

proc getLengthUTF8(self: RakNetRakString): int32 {.impl: "raknetrakstring_getLengthUTF8".} =
  rsUtf8Length(asCharArray(self.sharedString.cStr))

proc replace(self: var RakNetRakString, a0: uint32, a1: uint32, a2: uint8) {.impl: "raknetrakstring_replace".} =
  rsClone(self)
  var at = a0
  var left = a1
  while left != 0:
    asCharArray(self.sharedString.cStr)[int(at)] = char(a2)
    at = at + 1
    left = left - 1

proc setChar(self: var RakNetRakString, a0: uint32, a1: uint8) {.impl: "raknetrakstring_setChar".} =
  rsClone(self)
  asCharArray(self.sharedString.cStr)[int(a0)] = char(a1)

proc subStr(self: RakNetRakString, a0: uint32, a1: uint32): RakNetRakString {.impl: "raknetrakstring_subStr".} =
  let len = uint32(cLen(self.sharedString.cStr))
  let empty = rsEmpty()
  if a1 == 0 or len < a0 or len - a0 == 0:
    result.sharedString = empty
    return
  var local: RakNetRakString
  local.sharedString = empty
  var n = len - a0
  if a1 < n:
    n = a1
  rsAllocate(local, n + 1)
  let dst = local.sharedString
  var k = 0'u32
  while k < n:
    asCharArray(dst.cStr)[int(k)] = asCharArray(self.sharedString.cStr)[int(k + a0)]
    inc k
  asCharArray(dst.cStr)[int(n)] = '\0'
  if local.sharedString == empty:
    result.sharedString = empty
  else:
    rsLockShared(dst)
    if dst.refCount == 0:
      result.sharedString = empty
    else:
      dst.refCount = dst.refCount + 1
      result.sharedString = dst
    rsUnlockShared(dst)
  rsFree(local)

proc setChar(self: var RakNetRakString, a0: uint32, a1: RakNetRakString) {.impl: "raknetrakstring_setCharV2".} =
  rsClone(self)
  var firstHalf = subStr(self, 0, a0)
  var secondHalf = subStr(self, a0 + 1, 0xffffffff'u32)
  rsAssign(self, firstHalf)
  discard `+=`(self, a1)
  discard `+=`(self, secondHalf)
  rsFree(secondHalf)
  rsFree(firstHalf)

proc find(self: var RakNetRakString, a0: cstring, a1: uint32): uint32 {.impl: "raknetrakstring_find".} =
  let s = asCharArray(self.sharedString.cStr)
  let len = uint32(cLen(self.sharedString.cStr))
  let text = asCharPointer(a0)
  var pos = a1
  if not text.isNil and pos < len and text[] != '\0':
    let t = asCharArray(text)
    var first = 0'u32
    let tl = uint32(cLen(text))
    var run = 0'u32
    var c = t[0]
    while true:
      if c == s[int(pos)]:
        if run == 0:
          first = pos
        inc run
      else:
        run = 0
      if tl <= run:
        return first
      inc pos
      if len <= pos:
        break
      c = t[int(run)]
  0xffffffff'u32

proc truncateUTF8(self: var RakNetRakString, a0: uint32) {.impl: "raknetrakstring_truncateUTF8".} =
  let p = asCharArray(self.sharedString.cStr)
  var b = uint8(p[0])
  if b != 0:
    var left = cast[int32](a0) + 1
    var at = 0
    var write = 0
    while true:
      dec left
      if left == 0:
        p[write] = '\0'
        return
      if cast[int8](b) < 1:
        if (b and 0xf0) == 0xf0:
          at += 4
        elif (b and 0xf0) == 0xe0:
          at += 3
        else:
          at += 2
      else:
        at += 1
      write = at
      b = uint8(p[at])
      if b == 0:
        break

proc truncate(self: var RakNetRakString, a0: uint32) {.impl: "raknetrakstring_truncate".} =
  if a0 < uint32(cLen(self.sharedString.cStr)):
    rsClone(self)
    asCharArray(self.sharedString.cStr)[int(a0)] = '\0'

proc allocate(self: var RakNetRakString, a0: uint32) {.impl: "raknetrakstring_allocate".} =
  rsAllocate(self, a0)

proc erase(self: var RakNetRakString, a0: uint32, a1: uint32) {.impl: "raknetrakstring_erase".} =
  let len = uint32(cLen(self.sharedString.cStr))
  rsClone(self)
  var at = a0
  if at < len - a1:
    while true:
      asCharArray(self.sharedString.cStr)[int(at)] = asCharArray(self.sharedString.cStr)[int(at + a1)]
      inc at
      if len - a1 == at:
        break
    at = len - a1
  asCharArray(self.sharedString.cStr)[int(at)] = '\0'

proc terminateAtLastCharacter(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_terminateAtLastCharacter".} =
  let s = asCharArray(self.sharedString.cStr)
  var n = cLen(self.sharedString.cStr)
  while true:
    if n < 1:
      return
    let at = n - 1
    n = n - 1
    if s[at] == a0:
      break
  rsClone(self)
  asCharArray(self.sharedString.cStr)[n] = '\0'

proc rsStartAfter(self: var RakNetRakString, index: int) =
  let len = cLen(self.sharedString.cStr)
  var local = subStr(self, uint32(index), uint32(len - index))
  rsAssign(self, local)
  rsFree(local)

proc startAfterLastCharacter(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_startAfterLastCharacter".} =
  let s = asCharArray(self.sharedString.cStr)
  let len = cLen(self.sharedString.cStr)
  var at = len
  while true:
    if at < 1:
      return
    let found = at
    at = at - 1
    if s[at] == a0:
      at = found
      break
  if at < len:
    rsStartAfter(self, at)

proc terminateAtFirstCharacter(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_terminateAtFirstCharacter".} =
  var s = asCharArray(self.sharedString.cStr)
  let len = cLen(self.sharedString.cStr)
  if len != 0:
    var at = 0
    while true:
      if at != 0 and s[at] == a0:
        rsClone(self)
        asCharArray(self.sharedString.cStr)[at] = '\0'
      if len - 1 == at:
        break
      inc at
      s = asCharArray(self.sharedString.cStr)

proc startAfterFirstCharacter(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_startAfterFirstCharacter".} =
  let s = asCharArray(self.sharedString.cStr)
  let len = uint32(cLen(self.sharedString.cStr))
  var at = 0'u32
  while true:
    if len <= at:
      return
    let c = s[int(at)]
    inc at
    if c == a0:
      break
  if at < len:
    rsStartAfter(self, int(at))

proc getCharacterCount(self: var RakNetRakString, a0: char): int32 {.impl: "raknetrakstring_getCharacterCount".} =
  let s = asCharArray(self.sharedString.cStr)
  let len = cLen(self.sharedString.cStr)
  for k in 0 ..< len:
    if s[k] == a0:
      inc result

proc removeCharacter(self: var RakNetRakString, a0: char) {.impl: "raknetrakstring_removeCharacter".} =
  if a0 == '\0':
    return
  var p = asCharArray(self.sharedString.cStr)
  var c = p[0]
  if c == '\0':
    p[0] = '\0'
  else:
    var write = 0
    var read = 1
    while true:
      if c == a0:
        rsClone(self)
      else:
        p[write] = c
        inc write
      p = asCharArray(self.sharedString.cStr)
      c = p[read]
      inc read
      if c == '\0':
        break
    p[write] = '\0'
    if write != 0:
      return
  rsFree(self)

proc strNCmp(self: RakNetRakString, a0: RakNetRakString, a1: uint32): int32 {.impl: "raknetrakstring_strNCmp".} =
  cNCmp(self.sharedString.cStr, a0.sharedString.cStr, int(a1))

proc strICmp(self: RakNetRakString, a0: RakNetRakString): int32 {.impl: "raknetrakstring_strICmp".} =
  RakNet.stricmp(cast[cstring](self.sharedString.cStr), cast[cstring](a0.sharedString.cStr))

proc printf(self: var RakNetRakString) {.impl: "raknetrakstring_printf".} =
  if not (RakNet.rakDebugLogCallback).isNil:
    discard (RakNet.rakDebugLogCallback)("%s", [fmtArg($cast[cstring](self.sharedString.cStr))])

proc fPrintf(self: var RakNetRakString, a0: ptr SFILE) {.impl: "raknetrakstring_fPrintf".} =
  discard stdioFputs(cast[cstring](self.sharedString.cStr), a0)

proc ipAddressMatch(self: var RakNetRakString, a0: cstring): bool {.impl: "raknetrakstring_ipAddressMatch".} =
  let text = asCharPointer(a0)
  if text.isNil or text[] == '\0' or cLen(text) > 0xf:
    return false
  var p = asCharArray(self.sharedString.cStr)
  var t = asCharArray(text)
  var mine = p[0]
  var theirs = t[0]
  if mine == theirs:
    var at = 0
    while true:
      inc at
      if mine == '\0':
        return true
      mine = p[at]
      theirs = t[at]
      if mine != theirs:
        break
  mine == '*' and theirs != '\0'

proc containsNonprintableExceptSpaces(self: RakNetRakString): int32 {.impl: "raknetrakstring_containsNonprintableExceptSpaces".} =
  let s = asCharArray(self.sharedString.cStr)
  let len = cLen(self.sharedString.cStr)
  for k in 0 ..< len:
    if cast[int8](s[k]) < 0x20 or s[k] == '\x7f':
      return 1
  0

proc isEmailAddress(self: RakNetRakString): bool {.impl: "raknetrakstring_isEmailAddress".} =
  if self.sharedString == rsEmpty():
    return false
  let s = asCharArray(self.sharedString.cStr)
  let len = cLen(self.sharedString.cStr)
  if len < 6:
    return false
  if s[len - 4] != '.' and s[len - 3] != '.':
    return false
  for k in 0 ..< len:
    if cast[int8](s[k]) < 0x21 or s[k] == '\x7f':
      return false
  var ats = 0
  for k in 0 ..< len:
    if s[k] == '@':
      inc ats
  if ats != 1:
    return false
  var dots = 0
  for k in 0 ..< len:
    if s[k] == '.':
      inc dots
  dots != 0

proc rsTakeLocal(self: var RakNetRakString, local: var RakNetRakString) =
  rsFree(self)
  if local.sharedString != rsEmpty():
    rsLockShared(local.sharedString)
    let c = local.sharedString.refCount
    if c == 0:
      self.sharedString = rsEmpty()
    else:
      self.sharedString = local.sharedString
      local.sharedString.refCount = c + 1
    rsUnlockShared(local.sharedString)
  rsFree(local)

proc urlEncode(self: var RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_urlEncode".} =
  var local: RakNetRakString
  local.sharedString = rsEmpty()
  let n = cLen(self.sharedString.cStr)
  rsAllocate(local, uint32(n * 3))
  let dst = asCharArray(local.sharedString.cStr)
  var hex: array[8, char]
  var w = 0
  for k in 0 ..< n:
    let b = uint8(asCharArray(self.sharedString.cStr)[k])
    if b < 0x30 or (b - 0x3a) < 7 or b > 0x7a or (b + 0xa5) < 6:
      discard RakNet.itoa(int32(b), addr hex[0], 16)
      dst[w] = '%'
      dst[w + 1] = hex[0]
      dst[w + 2] = hex[1]
      w += 2
    else:
      dst[w] = char(b)
    inc w
  dst[w] = '\0'
  rsTakeLocal(self, local)
  addr self

proc urlDecode(self: var RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_urlDecode".} =
  var local: RakNetRakString
  local.sharedString = rsEmpty()
  let n = uint32(cLen(self.sharedString.cStr))
  rsAllocate(local, n)
  let dst = asCharArray(local.sharedString.cStr)
  var at = 0'u32
  var w = 0
  if n != 0:
    while true:
      let src = asCharArray(self.sharedString.cStr)
      var c = src[int(at)]
      if c == '%':
        let c1 = src[int(at + 1)]
        let c2 = src[int(at + 2)]
        let hi = if uint8(c1) - 0x61 < 6: 9'u32 else: 0'u32
        let lo = if uint8(c2) - 0x61 < 6: 0xa9'u32 else: 0xd0'u32
        at += 2
        c = char((((hi + uint32(uint8(c1))) * 16) + lo + uint32(uint8(c2))) and 0xff)
      dst[w] = c
      inc w
      inc at
      if at >= n:
        break
  dst[w] = '\0'
  rsTakeLocal(self, local)
  addr self

proc splitURI(self: var RakNetRakString, a0: var RakNetRakString, a1: var RakNetRakString, a2: var RakNetRakString) {.impl: "raknetrakstring_splitURI".} =
  rsFree(a0)
  rsFree(a1)
  rsFree(a2)
  let s = self.sharedString.cStr
  let len = uint32(cLen(s))
  var n = 7'u32
  if cNCmp(s, asCharPointer("http://"), 7) != 0:
    n = if cNCmp(s, asCharPointer("https://"), 8) == 0: 8'u32 else: 0'u32
  if cNCmp(s, asCharPointer("www."), 4) == 0:
    n = n + 4
  if n != 0:
    rsAllocate(a0, n + 1)
    for k in 0 ..< int(n):
      asCharArray(a0.sharedString.cStr)[k] = asCharArray(self.sharedString.cStr)[k]
    asCharArray(a0.sharedString.cStr)[int(n)] = '\0'
  rsAllocate(a1, (len + 1) - n)
  let host = asCharArray(a1.sharedString.cStr)
  var i = 0'u32
  if n < len:
    while true:
      let c = asCharArray(self.sharedString.cStr)[int(i + n)]
      if c == '/':
        break
      host[int(i)] = c
      let probe = n + 1 + i
      inc i
      if probe >= len:
        break
    n = n + i
  host[int(i)] = '\0'
  let schemeLen = uint32(cLen(a0.sharedString.cStr))
  rsAllocate(a2, ((len + 1) - i) - schemeLen)
  let path = asCharArray(a2.sharedString.cStr)
  let rest = len - n
  var k = 0'u32
  if n <= len and rest != 0:
    var p = 0
    while true:
      path[p] = asCharArray(self.sharedString.cStr)[int(n)]
      inc n
      inc p
      if len == n:
        break
    k = rest
  path[int(k)] = '\0'

proc sqlEscape(self: var RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_sqlEscape".} =
  let len = cLen(self.sharedString.cStr)
  if len < 1:
    return addr self
  var quotes = 0
  for k in 0 ..< len:
    let c = asCharArray(self.sharedString.cStr)[k]
    if c == '"' or c == '\\' or c == '\'':
      inc quotes
  if quotes == 0:
    return addr self
  rsClone(self)
  var write = uint32(quotes + len)
  rsGrow(self.sharedString, write)
  var read = len + 1
  while read > 0:
    let s = asCharArray(self.sharedString.cStr)
    let c = s[read - 1]
    if c == '"' or c == '\\' or c == '\'':
      s[int(write)] = c
      s[int(write) - 1] = '\\'
      write = write - 2
    else:
      s[int(write)] = c
      write = write - 1
    dec read
  addr self

proc rsSplitFor(uri: ptr char, scheme: var RakNetRakString, host: var RakNetRakString, path: var RakNetRakString): bool =
  var whole: RakNetRakString
  whole.sharedString = rsEmpty()
  scheme.sharedString = rsEmpty()
  host.sharedString = rsEmpty()
  path.sharedString = rsEmpty()
  rsFree(whole)
  rsSetText(whole, uri)
  splitURI(whole, scheme, host, path)
  rsFree(whole)
  host.sharedString != rsEmpty() and path.sharedString != rsEmpty()

proc rsFormatDone(scheme: var RakNetRakString, host: var RakNetRakString, path: var RakNetRakString) =
  rsFree(scheme)
  rsFree(path)
  rsFree(host)

proc formatForPUTOrPost(T: typedesc[RakNetRakString], a0: cstring, a1: cstring, a2: cstring, a3: cstring, a4: cstring): RakNetRakString {.impl: "raknetrakstring_formatForPUTOrPost".} =
  var scheme, host, path: RakNetRakString
  result.sharedString = rsEmpty()
  if rsSplitFor(asCharPointer(a1), scheme, host, path):
    let kind = asCharPointer(a0)
    let contentType = asCharPointer(a2)
    let body = asCharPointer(a3)
    let extra = asCharPointer(a4)
    var args: array[8, uint64]
    var fmt: cstring
    if not extra.isNil and extra[] != '\0':
      fmt = "%s %s HTTP/1.1\r\n%s\r\nHost: %s\r\nContent-Type: %s\r\nContent-Length: %u\r\n\r\n%s"
      args = [rsWord(kind), rsWord(path.sharedString.cStr), rsWord(extra), rsWord(host.sharedString.cStr), rsWord(contentType), uint64(cLen(body)), rsWord(body), 0]
    else:
      fmt = "%s %s HTTP/1.1\r\nHost: %s\r\nContent-Type: %s\r\nContent-Length: %u\r\n\r\n%s"
      args = [rsWord(kind), rsWord(path.sharedString.cStr), rsWord(host.sharedString.cStr), rsWord(contentType), uint64(cLen(body)), rsWord(body), 0, 0]
    set(result, fmt, addr args[0])
  rsFormatDone(scheme, host, path)

proc formatForPOST(T: typedesc[RakNetRakString], a0: cstring, a1: cstring, a2: cstring, a3: cstring): RakNetRakString {.impl: "raknetrakstring_formatForPOST".} =
  RakNetRakString.formatForPUTOrPost("POST", a0, a1, a2, a3)

proc formatForPUT(T: typedesc[RakNetRakString], a0: cstring, a1: cstring, a2: cstring, a3: cstring): RakNetRakString {.impl: "raknetrakstring_formatForPUT".} =
  RakNetRakString.formatForPUTOrPost("PUT", a0, a1, a2, a3)

proc rsFormatPlain(uri: cstring, extraHeaders: cstring, withExtra: cstring, without: cstring): RakNetRakString =
  var scheme, host, path: RakNetRakString
  result.sharedString = rsEmpty()
  if rsSplitFor(asCharPointer(uri), scheme, host, path):
    let extra = asCharPointer(extraHeaders)
    var args: array[4, uint64]
    if not extra.isNil and extra[] != '\0':
      args = [rsWord(path.sharedString.cStr), rsWord(extra), rsWord(host.sharedString.cStr), 0]
      set(result, withExtra, addr args[0])
    else:
      args = [rsWord(path.sharedString.cStr), rsWord(host.sharedString.cStr), 0, 0]
      set(result, without, addr args[0])
  rsFormatDone(scheme, host, path)

proc formatForGET(T: typedesc[RakNetRakString], a0: cstring, a1: cstring): RakNetRakString {.impl: "raknetrakstring_formatForGET".} =
  rsFormatPlain(a0, a1, "GET %s HTTP/1.1\r\n%s\r\nHost: %s\r\n\r\n", "GET %s HTTP/1.1\r\nHost: %s\r\n\r\n")

proc formatForDELETE(T: typedesc[RakNetRakString], a0: cstring, a1: cstring): RakNetRakString {.impl: "raknetrakstring_formatForDELETE".} =
  rsFormatPlain(a0, a1, "DELETE %s HTTP/1.1\r\n%s\r\nContent-Length: 0\r\nHost: %s\r\nConnection: close\r\n\r\n", "DELETE %s HTTP/1.1\r\nContent-Length: 0\r\nHost: %s\r\nConnection: close\r\n\r\n")
proc makeFilePath(self: var RakNetRakString): ptr RakNetRakString {.impl: "raknetrakstring_makeFilePath".} =
  if self.sharedString == rsEmpty():
    return addr self
  var local: RakNetRakString
  local.sharedString = rsEmpty()
  rsShare(local, self)
  rsClone(local)
  var at = 0
  while true:
    let s = asCharArray(local.sharedString.cStr)
    if s[at] == '\\':
      s[at] = '/'
    elif s[at] == '\0':
      let n = cLen(local.sharedString.cStr)
      if s[n - 1] != '/':
        var slash = ['/', '\0']
        rsAppend(local, addr slash[0])
      if cCmp(local.sharedString.cStr, self.sharedString.cStr) != 0:
        rsFree(self)
        if local.sharedString != rsEmpty():
          rsShare(self, local)
      rsFree(local)
      return addr self
    inc at

proc rsFreeList(locked: bool) =
  let list = addr stat_RakNetRakString_freeList
  for k in 0 ..< int(list.listSize):
    let m = list.listArray[k].refCountMutex
    if not m.isNil:
      destruct(m[])
      deallocShared(m)
    rakFreeEx(list.listArray[k], rsFile, 0x4bc)
  if list.allocationSize != 0:
    if not list.listArray.isNil:
      rakDeleteArray(list.listArray)
    list.allocationSize = 0
    list.listArray = nil
    list.listSize = 0

proc freeMemory(T: typedesc[RakNetRakString]) {.impl: "raknetrakstring_freeMemory".} =
  rsPoolLock()
  rsFreeList(true)
  rsPoolUnlock()

proc freeMemoryNoMutex(T: typedesc[RakNetRakString]) {.impl: "raknetrakstring_freeMemoryNoMutex".} =
  rsFreeList(false)

proc rsWriteLength(bs: ptr RakBitStream, text: ptr char) =
  let len = uint16(cLen(text))
  var plain = len
  var swapped: uint16
  var src: ptr uint8
  if RakBitStream.isNetworkOrderInternal():
    src = cast[ptr uint8](addr plain)
  else:
    RakBitStream.reverseBytes(cast[ptr uint8](addr plain), cast[ptr uint8](addr swapped), 2)
    src = cast[ptr uint8](addr swapped)
  writeBits(bs[], src, 16, true)
  writeAlignedBytes(bs[], cast[ptr uint8](text), uint32(len))

proc serialize(self: RakNetRakString, a0: ptr RakBitStream) {.impl: "raknetrakstring_serialize".} =
  rsWriteLength(a0, self.sharedString.cStr)

proc serialize(T: typedesc[RakNetRakString], a0: cstring, a1: ptr RakBitStream) {.impl: "raknetrakstring_serializeV2".} =
  rsWriteLength(a1, asCharPointer(a0))

proc serializeCompressed(self: RakNetRakString, a0: ptr RakBitStream, a1: uint8, a2: bool) {.impl: "raknetrakstring_serializeCompressed".} =
  let text = self.sharedString.cStr
  var language = a1
  if a2:
    writeCompressed(a0[], addr language, 8, true)
  encodeString(RakNetStringCompressor.instance()[], cast[cstring](text), 0xffff, a0, language)

proc serializeCompressed(T: typedesc[RakNetRakString], a0: cstring, a1: ptr RakBitStream, a2: uint8, a3: bool) {.impl: "raknetrakstring_serializeCompressedV2".} =
  var language = a2
  if a3:
    writeCompressed(a1[], addr language, 8, true)
  encodeString(RakNetStringCompressor.instance()[], a0, 0xffff, a1, language)

proc rsReadLength(bs: ptr RakBitStream, len: var uint16): bool =
  if RakBitStream.isNetworkOrderInternal():
    return readBits(bs[], cast[ptr uint8](addr len), 16, true)
  var raw: array[2, uint8]
  if readBits(bs[], addr raw[0], 16, true):
    RakBitStream.reverseBytes(addr raw[0], cast[ptr uint8](addr len), 2)
    return true
  false

proc deserialize(self: var RakNetRakString, a0: ptr RakBitStream): bool {.impl: "raknetrakstring_deserialize".} =
  rsFree(self)
  var len = 0'u16
  var ok = rsReadLength(a0, len)
  if len == 0:
    let at = a0.readOffset
    a0.readOffset = (not (at + 7) and 7) + at
  else:
    rsAllocate(self, uint32(len) + 1)
    ok = readAlignedBytes(a0[], cast[ptr uint8](self.sharedString.cStr), uint32(len))
    if not ok:
      rsFree(self)
    else:
      asCharArray(self.sharedString.cStr)[int(len)] = '\0'
  ok

proc deserialize(T: typedesc[RakNetRakString], a0: ptr char, a1: ptr RakBitStream): bool {.impl: "raknetrakstring_deserializeV2".} =
  var len = 0'u16
  var ok = rsReadLength(a1, len)
  if ok and len != 0:
    ok = readAlignedBytes(a1[], cast[ptr uint8](a0), uint32(len))
  if not ok:
    a0[] = '\0'
  asCharArray(a0)[int(len)] = '\0'
  ok

proc deserializeCompressed(self: var RakNetRakString, a0: ptr RakBitStream, a1: bool): bool {.impl: "raknetrakstring_deserializeCompressed".} =
  var language = 0'u8
  if a1:
    discard readCompressed(a0[], addr language, 8, true)
  decodeString(RakNetStringCompressor.instance()[], addr self, 0xffff, a0, language)

proc deserializeCompressed(T: typedesc[RakNetRakString], a0: ptr char, a1: ptr RakBitStream, a2: bool): bool {.impl: "raknetrakstring_deserializeCompressedV2".} =
  var language = 0'u8
  if a2:
    discard readCompressed(a1[], addr language, 8, true)
  decodeString(RakNetStringCompressor.instance()[], a0, 0xffff, a1, language)

proc rsToStringRing(text: string, index: var int32, ring: var array[0x40 * 0x40, char]): ptr char =
  let at = int(index)
  for k in 0 ..< text.len:
    ring[at * 0x40 + k] = text[k]
  ring[at * 0x40 + text.len] = '\0'
  index = if index + 1 != 0x40: index + 1 else: 0
  addr ring[at * 0x40]

proc toString(T: typedesc[RakNetRakString], a0: int64): ptr char {.impl: "raknetrakstring_toString".} =
  rsToStringRing($a0, rsToStringIndexS, rsToStringBufS)

proc toString(T: typedesc[RakNetRakString], a0: uint64): ptr char {.impl: "raknetrakstring_toStringV2".} =
  rsToStringRing($a0, rsToStringIndexU, rsToStringBufU)

proc assign(self: var RakNetRakString, a0: cstring, a1: uint32, a2: uint32): RakNetRakString {.impl: "raknetrakstring_assignV7".} =
  let text = asCharPointer(a0)
  let len = uint32(cLen(text))
  rsClone(self)
  let empty = rsEmpty()
  if text.isNil or len < a1 or len - a1 == 0 or text[] == '\0':
    self.sharedString = empty
    result.sharedString = empty
    return
  var n = len - a1
  if a2 + a1 < len:
    n = a2
  rsAllocate(self, n + 1)
  cCopy(self.sharedString.cStr, cast[ptr char](addr asCharArray(text)[int(a1)]), int(n) + 1)
  asCharArray(self.sharedString.cStr)[int(n)] = '\0'
  if self.sharedString != empty:
    let s = self.sharedString
    rsLockShared(s)
    if s.refCount == 0:
      result.sharedString = empty
    else:
      s.refCount = s.refCount + 1
      result.sharedString = s
    rsUnlockShared(s)
    return
  result.sharedString = empty

proc nonVariadic(T: typedesc[RakNetRakString], a0: cstring): RakNetRakString {.impl: "raknetrakstring_nonVariadic".} =
  result.sharedString = rsEmpty()
  rsFree(result)
  rsSetText(result, asCharPointer(a0))

proc rsHash(text: ptr char): int32 =
  var h = 0'u32
  var at = 0
  while asCharArray(text)[at] != '\0':
    h = h * 0x1003f'u32 + cast[uint32](int32(cast[int8](asCharArray(text)[at])))
    inc at
  cast[int32](h)

proc toInteger(T: typedesc[RakNetRakString], a0: cstring): int32 {.impl: "raknetrakstring_toInteger".} =
  rsHash(asCharPointer(a0))

proc toInteger(T: typedesc[RakNetRakString], a0: RakNetRakString): int32 {.impl: "raknetrakstring_toIntegerV2".} =
  rsHash(a0.sharedString.cStr)

proc readIntFromSubstring(T: typedesc[RakNetRakString], a0: cstring, a1: uint32, a2: uint32): int32 {.impl: "raknetrakstring_readIntFromSubstring".} =
  if a2 >= 0x20:
    return 0
  var local: array[32, char]
  for k in 0 ..< int(a2):
    local[k] = asCharArray(asCharPointer(a0))[int(a1) + k]
  var at = 0
  while local[at] in {' ', '\t', '\n', '\r', '\v', '\f'}:
    inc at
  var negative = false
  if local[at] == '-':
    negative = true
    inc at
  elif local[at] == '+':
    inc at
  var v = 0'i64
  while local[at] in {'0' .. '9'}:
    v = v * 10 + int64(ord(local[at]) - ord('0'))
    if v > 0x80000000'i64:
      v = 0x80000000'i64
    inc at
  if negative:
    v = -v
  if v > 0x7fffffff'i64:
    v = 0x7fffffff'i64
  int32(v)

proc appendBytes(self: var RakNetRakString, a0: cstring, a1: uint32) {.impl: "raknetrakstring_appendBytes".} =
  let text = asCharPointer(a0)
  if self.sharedString == rsEmpty():
    rsAllocate(self, a1)

    cCopy(self.sharedString.cStr, text, int(a1))
    asCharArray(self.sharedString.cStr)[int(a1)] = '\0'
    return
  rsClone(self)
  let have = cLen(self.sharedString.cStr)
  rsGrow(self.sharedString, uint32(have) + 1 + a1)
  cCopy(cast[ptr char](addr asCharArray(self.sharedString.cStr)[have]), text, int(a1))
  asCharArray(self.sharedString.cStr)[have + int(a1)] = '\0'
