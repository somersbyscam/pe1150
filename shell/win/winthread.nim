import api
from workbuffers import releaseWorkBuffers
import winbase, winsync

export winsync

{.push stackTrace: off.}

const
  maxThreads = 4096
  workerStack = 16 * 1024 * 1024

type
  SetDescriptionProc = proc (thread: Handle, name: ptr uint16): int32 {.stdcall, raises: [].}
  ThreadSlot = object
    state: uint32
    detached: bool
    handle: Handle
    entry: proc () {.closure, raises: [].}
    rawEntry: proc (arg: pointer): pointer {.nimcall, raises: [].}
    rawArg: pointer
    lastError: int32
    name: array[48, char]

var
  setThreadDescription: SetDescriptionProc
  slots: array[maxThreads, ThreadSlot]
  slotLock: uint32
  threadsStarted*: uint32
  threadsLive*: uint32
  threadsPeak*: uint32

proc takeSlot(): uint32 {.raises: [].} =
  rawLock(addr slotLock)
  for i in 1 ..< maxThreads:
    if slots[i].state == 0:
      slots[i].state = 1
      slots[i].detached = false
      slots[i].handle = nil
      slots[i].lastError = 0
      slots[i].name[0] = '\0'
      result = uint32(i)
      break
  rawUnlock(addr slotLock)
  if result == 0:
    quit("shell: thread table is full", 71)
  let live = add32(addr threadsLive, 1) + 1
  discard add32(addr threadsStarted, 1)
  if live > threadsPeak:
    threadsPeak = live

proc freeSlot(id: uint32) {.raises: [].} =
  rawLock(addr slotLock)
  slots[id].state = 0
  rawUnlock(addr slotLock)

proc selfId*(): uint32 {.raises: [].} =
  result = threadTag()
  if result == 0:

    result = takeSlot()
    setThreadTag(result)

proc threadErrno*(): var int32 {.raises: [].} =
  slots[selfId()].lastError

proc threadMain(param: pointer): uint32 {.stdcall.} =
  let id = cast[uint32](cast[uint](param))
  setThreadTag(id)
  when compileOption("threads"):

    setupForeignThreadGc()
  turnTake()
  when nbTurns:
    setFrame(nil)
  let slot = addr slots[id]
  if slot.entry != nil:
    slot.entry()
    slot.entry = nil
  elif slot.rawEntry != nil:
    discard slot.rawEntry(slot.rawArg)
  keysThreadExit()
  releaseWorkBuffers()
  turnDrop()
  when compileOption("threads"):
    tearDownForeignThreadGc()
  threadHeaps[int(id) and (heapSlots - 1)] = 0
  discard add32(addr threadsLive, 0xffffffff'u32)
  if slot.detached:
    discard closeHandle(slot.handle)
    freeSlot(id)
  else:
    store32(addr slot.state, 2)
  0

proc launch(id: uint32) {.raises: [].} =
  let handle = createThread(nil, workerStack, threadMain, cast[pointer](uint(id)), createSuspended or stackSizeParamIsAReservation, nil)
  if handle == nil:
    quit("shell: CreateThread failed " & $getLastError(), 71)
  slots[id].handle = handle
  discard resumeThread(handle)

proc hookStart(entry: proc () {.closure, raises: [].}): uint32 {.nimcall, raises: [].} =
  result = takeSlot()
  slots[result].entry = entry
  slots[result].rawEntry = nil
  launch(result)

proc hookJoin(thread: uint32) {.nimcall, raises: [].} =
  if thread == 0 or thread >= maxThreads or slots[thread].state == 0:
    return
  let handle = slots[thread].handle
  blocking:
    discard waitForSingleObject(handle, infinite)
  discard closeHandle(handle)
  freeSlot(thread)

proc hookYield() {.nimcall, raises: [].} =
  blocking:
    discard switchToThread()

proc hookName(name: string) {.nimcall, raises: [].} =
  let slot = addr slots[selfId()]
  let n = min(name.len, slot.name.len - 1)
  for i in 0 ..< n:
    slot.name[i] = name[i]
  slot.name[n] = '\0'
  if setThreadDescription != nil:
    let wide = widen(name)
    discard setThreadDescription(getCurrentThread(), wide.p)

proc threadNames*(): seq[string] {.raises: [].} =
  for i in 1 ..< maxThreads:
    if load32(addr slots[i].state) == 1:
      result.add $i & ":" & $cast[cstring](addr slots[i].name[0])

type
  AttrWords = array[6, uint32]

proc hookAttrInit(attr: pointer): int32 {.nimcall, raises: [].} =
  zeroMem(attr, sizeof(AttrWords))
  0

proc hookAttrSetSchedParam(attr: pointer, priority: int32): int32 {.nimcall, raises: [].} =
  cast[ptr AttrWords](attr)[2] = cast[uint32](priority)
  0

proc hookAttrSetStackSize(attr: pointer, size: uint32): int32 {.nimcall, raises: [].} =
  cast[ptr AttrWords](attr)[1] = size
  0

proc hookAttrSetDetachState(attr: pointer, state: int32): int32 {.nimcall, raises: [].} =
  cast[ptr AttrWords](attr)[0] = cast[uint32](state)
  0

proc hookCreate(thread: var uint32, attr: pointer, entry: proc (arg: pointer): pointer {.nimcall, raises: [].}, arg: pointer): int32 {.nimcall, raises: [].} =
  let id = takeSlot()
  slots[id].entry = nil
  slots[id].rawEntry = entry
  slots[id].rawArg = arg
  slots[id].detached = attr != nil and cast[ptr AttrWords](attr)[0] == 1
  thread = id
  launch(id)
  0

var nbShellCores*: uint32

proc hookHardwareConcurrency(): uint32 {.nimcall, raises: [].} =
  if nbShellCores != 0:
    return nbShellCores
  var info: SystemInfo
  getSystemInfo(info)
  info.numberOfProcessors

proc installThreadHooks*() =
  syncInit()
  let kernel = getModuleHandleA("kernelbase.dll")
  if kernel != nil:
    setThreadDescription = cast[SetDescriptionProc](getProcAddress(kernel, "SetThreadDescription"))

  discard selfId()
  turnTake()
  nbThreadSelfHook = proc (): uint32 {.nimcall, raises: [].} = selfId()
  nbThreadStartHook = hookStart
  nbThreadJoinHook = hookJoin
  nbThreadNameHook = hookName
  nbThreadYieldHook = hookYield
  nbThreadMutexInitHook = proc (mutex: pointer, attr: pointer) {.nimcall, raises: [].} = mutexInit(mutex, attr)
  nbThreadMutexDestroyHook = proc (mutex: pointer) {.nimcall, raises: [].} = discard
  nbThreadMutexLockHook = proc (mutex: pointer) {.nimcall, raises: [].} = mutexLock(mutex)
  nbThreadMutexUnlockHook = proc (mutex: pointer) {.nimcall, raises: [].} = mutexUnlock(mutex)
  nbThreadMutexAttrInitHook = proc (attr: pointer) {.nimcall, raises: [].} = cast[ptr uint32](attr)[] = 0
  nbThreadMutexAttrDestroyHook = proc (attr: pointer) {.nimcall, raises: [].} = discard
  nbThreadCondInitHook = proc (cond: pointer, attr: pointer) {.nimcall, raises: [].} = store32(cond, 0)
  nbThreadCondDestroyHook = proc (cond: pointer) {.nimcall, raises: [].} = discard
  nbThreadCondSignalHook = proc (cond: pointer) {.nimcall, raises: [].} = condSignal(cond)
  nbThreadCondBroadcastHook = proc (cond: pointer) {.nimcall, raises: [].} = condBroadcast(cond)
  nbThreadCondWaitHook = proc (cond: pointer, mutex: pointer): int32 {.nimcall, raises: [].} = condWait(cond, mutex)
  nbThreadCondTimedWaitHook = proc (cond: pointer, mutex: pointer, sec: int32, nsec: int32): int32 {.nimcall, raises: [].} =
    condTimedWait(cond, mutex, sec, nsec)
  nbThreadOnceHook = proc (control: pointer, init: proc () {.nimcall, raises: [].}): int32 {.nimcall, raises: [].} =
    onceRun(control, init)
  nbThreadAttrInitHook = hookAttrInit
  nbThreadAttrSetSchedParamHook = hookAttrSetSchedParam
  nbThreadAttrSetStackSizeHook = hookAttrSetStackSize
  nbThreadAttrSetDetachStateHook = hookAttrSetDetachState
  nbThreadCreateHook = hookCreate
  nbThreadAtomicAddHook = proc (p: pointer, delta: int32): int32 {.nimcall, raises: [].} =
    cast[int32](add32(p, cast[uint32](delta)))
  nbThreadAtomicXchg8Hook = proc (p: pointer, v: uint8): uint8 {.nimcall, raises: [].} = xchg8(p, v)
  nbThreadAtomicXchg32Hook = proc (p: pointer, v: uint32): uint32 {.nimcall, raises: [].} = xchg32(p, v)
  nbThreadAtomicCmpXchg8Hook = proc (p: pointer, expected: uint8, desired: uint8): uint8 {.nimcall, raises: [].} =
    cmpxchg8(p, expected, desired)
  nbThreadAtomicCmpXchg32Hook = proc (p: pointer, expected: uint32, desired: uint32): uint32 {.nimcall, raises: [].} =
    cmpxchg32(p, expected, desired)
  nbThreadFenceHook = proc () {.nimcall, raises: [].} = memoryFence()
  nbThreadAtomicLoadHook = proc (p: pointer, size: int32): uint {.nimcall, raises: [].} =
    case size
    of 1: uint(load8(p))
    of 4: uint(load32(p))
    else: loadWord(p)
  nbThreadAtomicStoreHook = proc (p: pointer, size: int32, v: uint) {.nimcall, raises: [].} =
    case size
    of 1: store8(p, uint8(v and 0xff))
    of 4: store32(p, uint32(v and 0xffffffff'u))
    else: storeWord(p, v)
  nbThreadKeyCreateHook = proc (key: var uint32, destructor: proc (p: pointer) {.nimcall, raises: [].}): int32 {.nimcall, raises: [].} =
    keyCreate(key, destructor)
  nbThreadKeyDeleteHook = proc (key: uint32): int32 {.nimcall, raises: [].} = keyDelete(key)
  nbThreadGetSpecificHook = proc (key: uint32): pointer {.nimcall, raises: [].} = keyGet(key)
  nbThreadSetSpecificHook = proc (key: uint32, value: pointer): int32 {.nimcall, raises: [].} = keySet(key, value)
  nbThreadHardwareConcurrencyHook = hookHardwareConcurrency

proc threadHooksComplete*(): bool =
  not (nbThreadSelfHook.isNil or nbThreadStartHook.isNil or nbThreadJoinHook.isNil or nbThreadNameHook.isNil or
    nbThreadYieldHook.isNil or nbThreadMutexInitHook.isNil or nbThreadMutexDestroyHook.isNil or
    nbThreadMutexLockHook.isNil or nbThreadMutexUnlockHook.isNil or nbThreadMutexAttrInitHook.isNil or
    nbThreadMutexAttrDestroyHook.isNil or nbThreadCondInitHook.isNil or nbThreadCondDestroyHook.isNil or
    nbThreadCondSignalHook.isNil or nbThreadCondBroadcastHook.isNil or nbThreadCondWaitHook.isNil or
    nbThreadCondTimedWaitHook.isNil or nbThreadOnceHook.isNil or nbThreadAttrInitHook.isNil or
    nbThreadAttrSetSchedParamHook.isNil or nbThreadAttrSetStackSizeHook.isNil or
    nbThreadAttrSetDetachStateHook.isNil or nbThreadCreateHook.isNil or nbThreadAtomicAddHook.isNil or
    nbThreadAtomicXchg8Hook.isNil or nbThreadAtomicXchg32Hook.isNil or nbThreadAtomicCmpXchg8Hook.isNil or
    nbThreadAtomicCmpXchg32Hook.isNil or nbThreadFenceHook.isNil or nbThreadAtomicLoadHook.isNil or
    nbThreadAtomicStoreHook.isNil or nbThreadKeyCreateHook.isNil or nbThreadKeyDeleteHook.isNil or
    nbThreadGetSpecificHook.isNil or nbThreadSetSpecificHook.isNil)
