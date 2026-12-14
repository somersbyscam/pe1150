import api
import statushelpers

proc destruct(self: LeveldbPosixEnv) {.impl: "leveldbposixenv_destruct".} =
  var msg = "Destroying Env::Default()\n\0"
  discard stdioFwrite(addr msg[0], 1, 0x1b, libcStderr())
  libcAbort()

proc newSequentialFile(self: LeveldbPosixEnv, fname: string, res: ptr LeveldbSequentialFile): LevelDbStatus {.impl: "leveldbposixenv_newSequentialFile".} =
  let f = stdioFopen(fname, "r")
  if f == nil:
    res[] = nil
    return posixError(fname, libcErrno())
  res[] = LeveldbPosixSequentialFile(filename: fname, file: f)

proc mmapLimitAcquire(self: LeveldbPosixEnv): bool =
  if self.mmapLimitAllowed <= 0:
    return false
  self.mmapLimitMu.lock()
  let x = self.mmapLimitAllowed
  if x <= 0:
    self.mmapLimitMu.unlock()
    return false
  self.mmapLimitAllowed = x - 1
  self.mmapLimitMu.unlock()
  true

proc mmapLimitRelease(self: LeveldbPosixEnv) =
  self.mmapLimitMu.lock()
  self.mmapLimitAllowed += 1
  self.mmapLimitMu.unlock()

proc newRandomAccessFile(self: LeveldbPosixEnv, fname: string, res: ptr LeveldbRandomAccessFile): LevelDbStatus {.impl: "leveldbposixenv_newRandomAccessFile".} =
  res[] = nil
  var s: LevelDbStatus
  let fd = posixOpen(fname, 0, 0)
  if fd < 0:
    s = posixError(fname, libcErrno())
  elif self.mmapLimitAcquire():
    var size: uint64
    s = self.getFileSize(fname, addr size)
    if s.ok:
      let length = uint32(size and 0xffffffff'u64)
      let base = posixMmap(length, 1, 1, fd, 0)
      if base != cast[pointer](-1):
        res[] = LeveldbPosixMmapReadableFile(filename: fname, mmappedRegion: base, length: length, limiter: self)
      else:
        s = posixError(fname, libcErrno())
    discard libcClose(fd)
    if not s.ok:
      self.mmapLimitRelease()
  else:
    res[] = LeveldbPosixRandomAccessFile(filename: fname, fd: fd)
  s

proc newWritableFile(self: LeveldbPosixEnv, fname: string, res: ptr LeveldbWritableFile): LevelDbStatus {.impl: "leveldbposixenv_newWritableFile".} =
  let f = stdioFopen(fname, "w")
  if f == nil:
    res[] = nil
    result = posixError(fname, libcErrno())
  else:
    res[] = LeveldbPosixWritableFile(filename: fname, file: f)

proc newAppendableFile(self: LeveldbPosixEnv, fname: string, res: ptr LeveldbWritableFile): LevelDbStatus {.impl: "leveldbposixenv_newAppendableFile".} =
  let f = stdioFopen(fname, "a")
  if f == nil:
    res[] = nil
    result = posixError(fname, libcErrno())
  else:
    res[] = LeveldbPosixWritableFile(filename: fname, file: f)

proc fileExists(self: LeveldbPosixEnv, fname: string): bool {.impl: "leveldbposixenv_fileExists".} =
  stdioAccess(fname, 0) == 0

proc getChildren(self: LeveldbPosixEnv, dir: string, res: ptr seq[string]): LevelDbStatus {.impl: "leveldbposixenv_getChildren".} =
  res[].setLen(0)
  let d = stdioOpendir(dir)
  if d == nil:
    return posixError(dir, libcErrno())
  var name: string
  while stdioReaddir(d, name):
    res[].add name
  discard stdioClosedir(d)

proc deleteFile(self: LeveldbPosixEnv, fname: string): LevelDbStatus {.impl: "leveldbposixenv_deleteFile".} =
  if libcUnlink(fname) != 0:
    result = posixError(fname, libcErrno())

proc createDir(self: LeveldbPosixEnv, name: string): LevelDbStatus {.impl: "leveldbposixenv_createDir".} =
  if stdioMkdir(name, 0x1ed) != 0:
    result = posixError(name, libcErrno())

proc deleteDir(self: LeveldbPosixEnv, name: string): LevelDbStatus {.impl: "leveldbposixenv_deleteDir".} =
  if stdioRmdir(name) != 0:
    result = posixError(name, libcErrno())

proc getFileSize(self: LeveldbPosixEnv, fname: string, size: ptr uint64): LevelDbStatus {.impl: "leveldbposixenv_getFileSize".} =
  var sbuf: McFileStat
  if stdioStat(fname, sbuf) != 0:
    size[] = 0
    result = posixError(fname, libcErrno())
  else:
    size[] = uint64(sbuf.sizeLow) or (uint64(sbuf.sizeHigh) shl 32)

proc renameFile(self: LeveldbPosixEnv, src: string, target: string): LevelDbStatus {.impl: "leveldbposixenv_renameFile".} =
  if stdioRename(src, target) != 0:
    result = posixError(src, libcErrno())

proc lockOrUnlock(fd: int32, lock: bool): int32 =
  libcSetErrno(0)
  posixFcntlSetLk(fd, if lock: 1'i16 else: 2'i16)

proc locksInsert(self: LeveldbPosixEnv, fname: string): bool =
  self.locksMu.lock()
  result = self.lockedFiles.incl(fname)
  self.locksMu.unlock()

proc locksRemove(self: LeveldbPosixEnv, fname: string) =
  self.locksMu.lock()
  self.lockedFiles.excl(fname)
  self.locksMu.unlock()

proc lockFile(self: LeveldbPosixEnv, fname: string, lock: ptr LeveldbFileLock): LevelDbStatus {.impl: "leveldbposixenv_lockFile".} =
  lock[] = nil
  let fd = posixOpen(fname, 0x42, 0x1a4)
  if fd < 0:
    result = posixError(fname, libcErrno())
  elif not self.locksInsert(fname):
    discard libcClose(fd)
    result = statusIOError("lock " & fname, "already held by process")
  elif lockOrUnlock(fd, true) == -1:
    result = posixError("lock " & fname, libcErrno())
    discard libcClose(fd)
    self.locksRemove(fname)
  else:
    lock[] = LeveldbPosixFileLock(fd: fd, name: fname)

proc unlockFile(self: LeveldbPosixEnv, lock: LeveldbFileLock): LevelDbStatus {.impl: "leveldbposixenv_unlockFile".} =
  let myLock = cast[LeveldbPosixFileLock](lock)
  if lockOrUnlock(myLock.fd, false) == -1:
    result = posixError("unlock", libcErrno())
  self.locksRemove(myLock.name)
  discard libcClose(myLock.fd)
  if myLock != nil:
    myLock.destruct()

proc bgThreadEntry(arg: pointer): pointer {.nimcall, raises: [].} =
  LeveldbPosixEnv.bgThreadWrapper(arg)

proc schedule(self: LeveldbPosixEnv, function: LeveldbEnvFunction, arg: pointer) {.impl: "leveldbposixenv_schedule".} =
  threadMutexLock(addr self.mu)

  if not self.startedBgthread:
    self.startedBgthread = true
    pthreadCall("create thread", threadCreate(self.bgthread, nil, bgThreadEntry, cast[pointer](self)))

  if self.queue.len == 0:
    threadCondSignal(addr self.bgsignal)
  self.queue.add LeveldbPosixEnvBGItem()
  self.queue[^1].function = function
  self.queue[^1].arg = arg
  threadMutexUnlock(addr self.mu)

proc startThreadEntry(arg: pointer): pointer {.nimcall, raises: [].} =
  Leveldb.startThreadWrapper(arg)

proc startThread(self: LeveldbPosixEnv, function: LeveldbEnvFunction, arg: pointer) {.impl: "leveldbposixenv_startThread".} =
  var t: uint32
  let state = cast[ptr LeveldbStartThreadState](alloc0(sizeof(LeveldbStartThreadState)))
  state.userFunction = function
  state.arg = arg
  pthreadCall("start thread", threadCreate(t, nil, startThreadEntry, state))

proc getTestDirectory(self: LeveldbPosixEnv, path: ptr string): LevelDbStatus {.impl: "leveldbposixenv_getTestDirectory".} =
  var env: string
  if libcGetenv("TEST_TMPDIR", env) and env.len != 0 and env[0] != '\0':
    path[] = env
  else:
    path[] = Util.format("/tmp/leveldbtest-%d", [fmtArg(cast[int32](libcGeteuid()))])
  discard self.createDir(path[])

proc gettidEntry(): uint64 {.nimcall, raises: [].} =
  LeveldbPosixEnv.gettid()

proc newLogger(self: LeveldbPosixEnv, fname: string, res: ptr LeveldbLogger): LevelDbStatus {.impl: "leveldbposixenv_newLogger".} =
  let f = stdioFopen(fname, "w")
  if f == nil:
    res[] = nil
    return posixError(fname, libcErrno())
  res[] = LeveldbPosixLogger(file: f, gettid: gettidEntry)

proc nowMicros(self: LeveldbPosixEnv): uint64 {.impl: "leveldbposixenv_nowMicros".} =
  var sec, usec: int32
  if nbTimeOfDayHook.isNil:
    stubHit("gettimeofday")
  else:
    nbTimeOfDayHook(sec, usec)
  cast[uint64](int64(sec) * 1000000 + int64(usec))

proc sleepForMicroseconds(self: LeveldbPosixEnv, micros: int32) {.impl: "leveldbposixenv_sleepForMicroseconds".} =
  if nbSleepUsHook.isNil:
    stubHit("usleep")
  else:
    nbSleepUsHook(micros)

proc bgThreadWrapper(T: typedesc[LeveldbPosixEnv], arg: pointer): pointer {.impl: "leveldbposixenv_bgThreadWrapper".} =
  let self {.cursor.} = cast[LeveldbPosixEnv](arg)
  while true:

    threadMutexLock(addr self.mu)
    while self.queue.len == 0:
      pthreadCall("wait", threadCondWait(addr self.bgsignal, addr self.mu))
    let function = self.queue[0].function
    let itemArg = self.queue[0].arg
    self.queue.delete(0)
    threadMutexUnlock(addr self.mu)
    function(itemArg)

proc gettid(T: typedesc[LeveldbPosixEnv]): uint64 {.impl: "leveldbposixenv_gettid".} =
  uint64(threadSelf())
