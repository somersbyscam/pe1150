import api
from workbuffers import releaseWorkBuffers
import ./sync
export sync, api.threadStart

{.push stackTrace: off.}

proc errnoPtr(): ptr int32 {.importc: "synErrno", cdecl.}
proc threadErrno*(): var int32 {.raises: [].} = errnoPtr()[]
proc spawnWorker(handle: ptr uint, fn: proc (arg: pointer): pointer {.cdecl.}, arg: pointer, stack: uint32): int32 {.importc: "synSpawn", cdecl.}
proc joinWorker(handle: uint): int32 {.importc: "synJoin", cdecl.}
proc setName(name: cstring) {.importc: "synSetName", cdecl.}
proc cpuCount(): uint32 {.importc: "synCpuCount", cdecl.}
proc cpuYield(): cint {.importc: "sched_yield", header: "<sched.h>".}

const maxThreads = 4096

type
  ThreadSlot = object
    state: uint32
    detached: bool
    handle: uint
    entry: proc () {.closure, raises: [].}
    rawEntry: proc (arg: pointer): pointer {.nimcall, raises: [].}
    rawArg: pointer

var
  slots: array[maxThreads, ThreadSlot]
  slotLock: uint32

proc takeSlot(): uint32 {.raises: [].} =
  rawLock(addr slotLock)
  for i in 1 ..< maxThreads:
    if slots[i].state == 0:
      slots[i].state = 1
      slots[i].detached = false
      slots[i].handle = 0
      result = uint32(i)
      break
  rawUnlock(addr slotLock)
  if result == 0:
    quit("shell: thread table is full", 71)

proc freeSlot(id: uint32) {.raises: [].} =
  rawLock(addr slotLock)
  slots[id].state = 0
  rawUnlock(addr slotLock)

proc selfId*(): uint32 {.raises: [].} =
  result = threadTag()
  if result == 0:
    result = takeSlot()
    setThreadTag(result)

proc threadMain(param: pointer): pointer {.cdecl.} =
  setupForeignThreadGc()
  let id = uint32(cast[uint](param))
  setThreadTag(id)
  let slot = addr slots[id]
  if slot.entry != nil:
    slot.entry()
    slot.entry = nil
  elif slot.rawEntry != nil:
    discard slot.rawEntry(slot.rawArg)
  keysThreadExit()
  releaseWorkBuffers()

  if slot.detached:
    freeSlot(id)
  tearDownForeignThreadGc()

proc launch(id: uint32, stack: uint32): int32 {.raises: [].} =
  let handle = if slots[id].detached: nil else: addr slots[id].handle
  result = spawnWorker(handle, threadMain, cast[pointer](uint(id)), max(stack, 4'u32 * 1024 * 1024))
  if result != 0:
    slots[id].entry = nil
    freeSlot(id)

proc hookStart(entry: proc () {.closure, raises: [].}): uint32 {.nimcall, raises: [].} =
  result = takeSlot()
  slots[result].entry = entry
  slots[result].rawEntry = nil
  let status = launch(result, 0)
  if status != 0:
    quit("cannot start worker " & $status, 71)

proc hookJoin(thread: uint32) {.nimcall, raises: [].} =
  if thread > 0 and thread < maxThreads and slots[thread].state != 0 and not slots[thread].detached:
    if joinWorker(slots[thread].handle) == 0:
      freeSlot(thread)

proc hookYield() {.nimcall, raises: [].} = discard cpuYield()

proc hookName(name: string) {.nimcall, raises: [].} =
  setName(name.cstring)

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
  let size = if attr == nil: 0'u32 else: cast[ptr AttrWords](attr)[1]
  result = launch(id, size)
  if result != 0:
    thread = 0

var nbShellCores*: uint32

proc hookHardwareConcurrency(): uint32 {.nimcall, raises: [].} =
  if nbShellCores != 0: nbShellCores else: cpuCount()

proc installThreadHooks*() =
  discard selfId()
  nbThreadSelfHook = proc (): uint32 {.nimcall, raises: [].} = selfId()
  nbThreadStartHook = hookStart
  nbThreadJoinHook = hookJoin
  nbThreadNameHook = hookName
  nbThreadYieldHook = hookYield
  nbThreadMutexInitHook = proc (mutex: pointer, attr: pointer) {.nimcall, raises: [].} = mutexInit(mutex, attr)
  nbThreadMutexDestroyHook = proc (mutex: pointer) {.nimcall, raises: [].} = discard
  nbThreadMutexLockHook = proc (mutex: pointer) {.nimcall, raises: [].} =
    if threadTag() == 0:
      discard selfId()
    mutexLock(mutex)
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
