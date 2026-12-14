import winbase

{.push stackTrace: off.}

const nbTurns* = not compileOption("threads") or defined(nbTurns)

proc cExchange8(p: ptr uint8, v: uint8, order: cint): uint8 {.importc: "__atomic_exchange_n", nodecl.}
proc cExchange32(p: ptr uint32, v: uint32, order: cint): uint32 {.importc: "__atomic_exchange_n", nodecl.}
proc cCas8(p: ptr uint8, expected: ptr uint8, desired: uint8, weak: bool, ok, fail: cint): bool {.importc: "__atomic_compare_exchange_n", nodecl.}
proc cCas32(p: ptr uint32, expected: ptr uint32, desired: uint32, weak: bool, ok, fail: cint): bool {.importc: "__atomic_compare_exchange_n", nodecl.}
proc cAdd32(p: ptr uint32, v: uint32, order: cint): uint32 {.importc: "__atomic_fetch_add", nodecl.}
proc cLoad8(p: ptr uint8, order: cint): uint8 {.importc: "__atomic_load_n", nodecl.}
proc cLoad32(p: ptr uint32, order: cint): uint32 {.importc: "__atomic_load_n", nodecl.}
proc cLoadWord(p: ptr uint, order: cint): uint {.importc: "__atomic_load_n", nodecl.}
proc cStore8(p: ptr uint8, v: uint8, order: cint) {.importc: "__atomic_store_n", nodecl.}
proc cStore32(p: ptr uint32, v: uint32, order: cint) {.importc: "__atomic_store_n", nodecl.}
proc cStoreWord(p: ptr uint, v: uint, order: cint) {.importc: "__atomic_store_n", nodecl.}
proc cFence(order: cint) {.importc: "__atomic_thread_fence", nodecl.}

const seqCst = 5.cint

proc load8*(p: pointer): uint8 {.inline, raises: [].} = cLoad8(cast[ptr uint8](p), seqCst)
proc load32*(p: pointer): uint32 {.inline, raises: [].} = cLoad32(cast[ptr uint32](p), seqCst)
proc loadWord*(p: pointer): uint {.inline, raises: [].} = cLoadWord(cast[ptr uint](p), seqCst)
proc store8*(p: pointer, v: uint8) {.inline, raises: [].} = cStore8(cast[ptr uint8](p), v, seqCst)
proc store32*(p: pointer, v: uint32) {.inline, raises: [].} = cStore32(cast[ptr uint32](p), v, seqCst)
proc storeWord*(p: pointer, v: uint) {.inline, raises: [].} = cStoreWord(cast[ptr uint](p), v, seqCst)
proc xchg8*(p: pointer, v: uint8): uint8 {.inline, raises: [].} = cExchange8(cast[ptr uint8](p), v, seqCst)
proc xchg32*(p: pointer, v: uint32): uint32 {.inline, raises: [].} = cExchange32(cast[ptr uint32](p), v, seqCst)
proc add32*(p: pointer, v: uint32): uint32 {.inline, raises: [].} = cAdd32(cast[ptr uint32](p), v, seqCst)
proc memoryFence*() {.inline, raises: [].} = cFence(seqCst)

proc cas32*(p: pointer, expected: uint32, desired: uint32): bool {.inline, raises: [].} =
  var e = expected
  cCas32(cast[ptr uint32](p), addr e, desired, false, seqCst, seqCst)

proc cmpxchg8*(p: pointer, expected: uint8, desired: uint8): uint8 {.inline, raises: [].} =
  result = expected
  discard cCas8(cast[ptr uint8](p), addr result, desired, false, seqCst, seqCst)

proc cmpxchg32*(p: pointer, expected: uint32, desired: uint32): uint32 {.inline, raises: [].} =
  result = expected
  discard cCas32(cast[ptr uint32](p), addr result, desired, false, seqCst, seqCst)

var tagSlot: uint32

proc threadTag*(): uint32 {.inline, raises: [].} =
  cast[uint32](cast[uint](tlsGetValue(tagSlot)))

proc setThreadTag*(tag: uint32) {.raises: [].} =
  discard tlsSetValue(tagSlot, cast[pointer](uint(tag)))

const heapSlots* = 4096
var threadHeaps*: array[heapSlots, int]

proc workerHeapBytes*(): int =
  let current = int(threadTag()) and (heapSlots - 1)
  for slot, bytes in threadHeaps:
    if slot != current:
      result += bytes

type
  SrwLock = object
    word: pointer
  ConditionVariable = object
    word: pointer
  Bucket = object
    lock: SrwLock
    cond: ConditionVariable
    pad: array[48, uint8]

proc acquireSRWLockExclusive(lock: var SrwLock) {.importc: "AcquireSRWLockExclusive", stdcall.}
proc releaseSRWLockExclusive(lock: var SrwLock) {.importc: "ReleaseSRWLockExclusive", stdcall.}
proc sleepConditionVariableSRW(cond: var ConditionVariable, lock: var SrwLock, ms: uint32, flags: uint32): WinBool {.importc: "SleepConditionVariableSRW", stdcall.}
proc wakeAllConditionVariable(cond: var ConditionVariable) {.importc: "WakeAllConditionVariable", stdcall.}

const bucketCount = 256

var buckets: array[bucketCount, Bucket]

proc bucketOf(p: pointer): ptr Bucket {.inline.} =
  let key = cast[uint](p) shr 2
  addr buckets[int((key xor (key shr 8) xor (key shr 16)) and (bucketCount - 1))]

proc wordWait*(p: pointer, seen: uint32, ms: uint32) {.raises: [].} =
  let bucket = bucketOf(p)
  when not nbTurns and not defined(useMalloc):

    threadHeaps[int(threadTag()) and (heapSlots - 1)] = getTotalMem()
  acquireSRWLockExclusive(bucket.lock)
  if load32(p) == seen:
    discard sleepConditionVariableSRW(bucket.cond, bucket.lock, ms, 0)
  releaseSRWLockExclusive(bucket.lock)

proc wordWakeAll*(p: pointer) {.raises: [].} =
  let bucket = bucketOf(p)
  acquireSRWLockExclusive(bucket.lock)
  wakeAllConditionVariable(bucket.cond)
  releaseSRWLockExclusive(bucket.lock)

proc wordWakeOne*(p: pointer) {.inline, raises: [].} =
  wordWakeAll(p)

var
  turnNext: uint32
  turnServing: uint32
  turnSwitches*: uint32
  turnTakenAt: uint32

proc getTickCount(): uint32 {.importc: "GetTickCount", stdcall.}

proc turnTake*() {.raises: [].} =
  when nbTurns:
    let mine = add32(addr turnNext, 1)
    while true:
      let serving = load32(addr turnServing)
      if serving == mine:
        break
      wordWait(addr turnServing, serving, infinite)
    turnTakenAt = getTickCount()

proc turnDrop*() {.raises: [].} =
  when nbTurns:
    discard add32(addr turnServing, 1)
    discard add32(addr turnSwitches, 1)
    wordWakeAll(addr turnServing)

template blocking*(body: untyped) =
  when nbTurns:
    let nbSavedFrame = getFrameState()
    turnDrop()
    body
    turnTake()
    setFrameState(nbSavedFrame)
  else:
    body

proc turnBreathe*() {.raises: [].} =
  when nbTurns:
    if load32(addr turnNext) - load32(addr turnServing) > 1 and getTickCount() != turnTakenAt:
      blocking:
        discard

proc rawLock*(word: pointer) {.raises: [].} =
  if cas32(word, 0, 1):
    return
  while xchg32(word, 2) != 0:
    wordWait(word, 2, infinite)

proc rawUnlock*(word: pointer) {.raises: [].} =
  if xchg32(word, 0) == 2:
    wordWakeOne(word)

const
  stateMask = 3'u32
  countOne = 4'u32
  countMask = 0x1ffc'u32
  typeMask = 0xc000'u32
  typeRecursive = 0x4000'u32

proc lockRecursive(mutex: pointer, tid: uint32): bool {.raises: [].} =
  while true:
    let v = load32(mutex)
    if (v and stateMask) == 0:
      if cas32(mutex, v, (v and typeMask) or (tid shl 16) or 1):
        return true
    elif (v shr 16) == tid:
      if cas32(mutex, v, v + countOne):
        return true
    else:
      return false

proc waitRecursive(mutex: pointer, tid: uint32) {.raises: [].} =
  while true:
    let v = load32(mutex)
    if (v and stateMask) == 0:

      if cas32(mutex, v, (v and typeMask) or (tid shl 16) or 2):
        return
    elif (v and stateMask) == 1:
      discard cas32(mutex, v, v + 1)
    else:
      wordWait(mutex, v, infinite)

proc mutexWait(mutex: pointer) {.raises: [].} =
  if (load32(mutex) and typeMask) == typeRecursive:
    waitRecursive(mutex, threadTag() and 0xffff)
  else:
    while xchg32(mutex, 2) != 0:
      wordWait(mutex, 2, infinite)

proc mutexLock*(mutex: pointer) {.raises: [].} =
  turnBreathe()
  if cas32(mutex, 0, 1):
    return
  if (load32(mutex) and typeMask) == typeRecursive:
    if lockRecursive(mutex, threadTag() and 0xffff):
      return
  blocking:
    mutexWait(mutex)

proc mutexUnlock*(mutex: pointer) {.raises: [].} =
  if (load32(mutex) and typeMask) == typeRecursive:
    while true:
      let v = load32(mutex)
      if (v and countMask) != 0:
        if cas32(mutex, v, v - countOne):
          return
      elif cas32(mutex, v, v and typeMask):
        if (v and stateMask) == 2:
          wordWakeOne(mutex)
        return
  elif xchg32(mutex, 0) == 2:
    wordWakeOne(mutex)

proc mutexInit*(mutex: pointer, attr: pointer) {.raises: [].} =
  var word = 0'u32
  if attr != nil:
    word = (cast[ptr uint32](attr)[] and 3) shl 14
  store32(mutex, word)

var realtimeNs*: proc (): int64 {.nimcall, raises: [].}

proc condSignal*(cond: pointer) {.raises: [].} =
  discard add32(cond, 1)
  wordWakeOne(cond)

proc condBroadcast*(cond: pointer) {.raises: [].} =
  discard add32(cond, 1)
  wordWakeAll(cond)

proc condWait*(cond: pointer, mutex: pointer): int32 {.raises: [].} =
  let seen = load32(cond)
  mutexUnlock(mutex)
  blocking:
    wordWait(cond, seen, infinite)
    if not cas32(mutex, 0, 1):
      mutexWait(mutex)
  0

proc condTimedWait*(cond: pointer, mutex: pointer, sec: int32, nsec: int32): int32 {.raises: [].} =
  let seen = load32(cond)
  mutexUnlock(mutex)
  result = 0
  blocking:
    while load32(cond) == seen:
      let now = realtimeNs()
      let nowSec = cast[int32](now div 1000000000)
      let left = int64(sec -% nowSec) * 1000000000 + int64(nsec) - now mod 1000000000
      if left <= 0:
        result = 110
        break
      wordWait(cond, seen, uint32(min((left + 999999) div 1000000, 0x7fffffff'i64)))
    if not cas32(mutex, 0, 1):
      mutexWait(mutex)

proc onceRun*(control: pointer, init: proc () {.nimcall, raises: [].}): int32 {.raises: [].} =
  while true:
    let v = load32(control)
    if v == 2:
      return 0
    if v == 0:
      if cas32(control, 0, 1):
        init()
        store32(control, 2)
        wordWakeAll(control)
        return 0
    else:
      blocking:
        wordWait(control, 1, infinite)

const maxKeys = 256

type KeySlot = object
  generation: uint32
  value: pointer

var
  valuesSlot: uint32
  keyUsed: array[maxKeys, uint32]
  keyGeneration: array[maxKeys, uint32]
  keyDestructor: array[maxKeys, proc (p: pointer) {.nimcall, raises: [].}]

proc keyCreate*(key: var uint32, destructor: proc (p: pointer) {.nimcall, raises: [].}): int32 {.raises: [].} =
  for i in 0 ..< maxKeys:
    if cas32(addr keyUsed[i], 0, 1):
      keyDestructor[i] = destructor

      discard add32(addr keyGeneration[i], 1)
      key = uint32(i)
      return 0
  11

proc keyDelete*(key: uint32): int32 {.raises: [].} =
  if key >= maxKeys or keyUsed[key] == 0:
    return 22
  keyDestructor[key] = nil
  store32(addr keyUsed[key], 0)
  0

proc keyGet*(key: uint32): pointer {.raises: [].} =
  let values = cast[ptr array[maxKeys, KeySlot]](tlsGetValue(valuesSlot))
  if values == nil or key >= maxKeys:
    return nil
  if values[key].generation != load32(addr keyGeneration[key]):
    return nil
  values[key].value

proc keySet*(key: uint32, value: pointer): int32 {.raises: [].} =
  if key >= maxKeys or keyUsed[key] == 0:
    return 22
  var values = cast[ptr array[maxKeys, KeySlot]](tlsGetValue(valuesSlot))
  if values == nil:
    values = cast[ptr array[maxKeys, KeySlot]](ccalloc(maxKeys, csize_t(sizeof(KeySlot))))
    discard tlsSetValue(valuesSlot, values)
  values[key].generation = load32(addr keyGeneration[key])
  values[key].value = value
  0

proc keysThreadExit*() {.raises: [].} =
  let values = cast[ptr array[maxKeys, KeySlot]](tlsGetValue(valuesSlot))
  if values == nil:
    return
  for round in 0 ..< 4:
    var again = false
    for key in 0 ..< maxKeys:
      let value = values[key].value
      if value != nil and keyUsed[key] != 0 and values[key].generation == load32(addr keyGeneration[key]):
        values[key].value = nil
        let destructor = keyDestructor[key]
        if destructor != nil:
          destructor(value)
          again = true
    if not again:
      break
  discard tlsSetValue(valuesSlot, nil)
  cfree(values)

proc syncInit*() =
  tagSlot = tlsAlloc()
  valuesSlot = tlsAlloc()
