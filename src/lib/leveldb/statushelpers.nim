import api

const
  ldbValueTypeForSeek* = ldbTypeValue

template isTrue*(x: bool): bool = x
template isTrue*(x: SomeInteger): bool = x != 0

template ldbNew*(T: typedesc): ptr T =
  cast[ptr T](alloc0(sizeof(T)))

proc ldbDelete*[T](p: ptr T) =
  if p != nil:
    reset(p[])
    dealloc(p)

proc assign*(dst: var string, p: pointer, n: uint32) =
  dst.setLen(int(n))
  if n != 0:
    copyMem(addr dst[0], p, int(n))

proc getVarint32Ptr*(p: LeveldbBuf, limit: LeveldbBuf, value: var uint32): LeveldbBuf =
  if ldbLess(p, limit):
    let r = uint32(p[0])
    if (r and 128) == 0:
      value = r
      return ldbAt(p, 1)
  Leveldb.getVarint32PtrFallback(p, limit, addr value)

func ok*(s: LevelDbStatus): bool {.inline.} = not s.failed
func isNotFound*(s: LevelDbStatus): bool {.inline.} = s.failed and s.code == 1
func isCorruption*(s: LevelDbStatus): bool {.inline.} = s.failed and s.code == 2
func isIOError*(s: LevelDbStatus): bool {.inline.} = s.failed and s.code == 5

proc ldbStatus*(code: LeveldbStatusCode, msg: LeveldbSlice, msg2: LeveldbSlice): LevelDbStatus =
  construct(result, code, msg, msg2)

proc statusNotFound*(msg: LeveldbSlice, msg2 = LeveldbSlice()): LevelDbStatus = ldbStatus(ldbStatusNotFound, msg, msg2)
proc statusCorruption*(msg: LeveldbSlice, msg2 = LeveldbSlice()): LevelDbStatus = ldbStatus(ldbStatusCorruption, msg, msg2)
proc statusNotSupported*(msg: LeveldbSlice, msg2 = LeveldbSlice()): LevelDbStatus = ldbStatus(ldbStatusNotSupported, msg, msg2)
proc statusInvalidArgument*(msg: LeveldbSlice, msg2 = LeveldbSlice()): LevelDbStatus = ldbStatus(ldbStatusInvalidArgument, msg, msg2)
proc statusIOError*(msg: LeveldbSlice, msg2 = LeveldbSlice()): LevelDbStatus = ldbStatus(ldbStatusIOError, msg, msg2)

proc statusCorruption*(msg: string, msg2 = ""): LevelDbStatus = ldbStatus(ldbStatusCorruption, ldbSlice(msg), ldbSlice(msg2))
proc statusIOError*(msg: string, msg2 = ""): LevelDbStatus = ldbStatus(ldbStatusIOError, ldbSlice(msg), ldbSlice(msg2))
proc statusInvalidArgument*(msg: string, msg2 = ""): LevelDbStatus = ldbStatus(ldbStatusInvalidArgument, ldbSlice(msg), ldbSlice(msg2))

proc posixError*(context: string, errNumber: int32): LevelDbStatus =
  statusIOError(context, libcStrerror(errNumber))

proc pthreadCall*(label: string, res: int32) =
  if res != 0:
    discard stdioFprintf(libcStderr(), Util.format("pthread %s: %s\n", [fmtArg(label), fmtArg(libcStrerror(res))]))
    libcAbort()

proc setInternalKey*(key: var LeveldbInternalKey, userKey: LeveldbSlice, s: uint64, t: LeveldbValueType) =
  Leveldb.appendInternalKey(addr key.rep, LeveldbParsedInternalKey(userKey: userKey, sequence: s, kind: t))

func encode*(key: LeveldbInternalKey): LeveldbSlice {.inline.} = ldbSlice(key.rep)

func userKey*(key: LeveldbInternalKey): LeveldbSlice {.inline.} = ldbExtractUserKey(ldbSlice(key.rep))

proc decodeFrom*(key: var LeveldbInternalKey, s: LeveldbSlice) =
  key.rep.assign(s.data, s.size)

proc allocate*(arena: var LeveldbArena, bytes: uint32): LeveldbBuf =
  if bytes <= arena.allocBytesRemaining:
    result = arena.allocPtr
    arena.allocPtr = ldbAt(arena.allocPtr, bytes)
    arena.allocBytesRemaining -= bytes
    return
  arena.allocateFallback(bytes)
