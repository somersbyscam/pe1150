import api
import statushelpers

proc destruct(self: LeveldbEnv) {.impl: "leveldbenv_destruct".} = discard

proc newAppendableFile(self: LeveldbEnv, fname: string, res: ptr LeveldbWritableFile): LevelDbStatus {.impl: "leveldbenv_newAppendableFile".} =
  statusNotSupported(ldbSlice("NewAppendableFile"), ldbSlice(fname))

proc log(T: typedesc[Leveldb], infoLog: LeveldbLogger, format: string, args: openArray[FormatArg]) {.impl: "leveldbenv_log".} =
  if infoLog != nil:
    infoLog.logv(format, @args)

proc doWriteStringToFile(T: typedesc[Leveldb], env: LeveldbEnv, data: LeveldbSlice, fname: string, shouldSync: bool): LevelDbStatus {.impl: "leveldbenv_doWriteStringToFile".} =
  var file: LeveldbWritableFile
  var s = env.newWritableFile(fname, addr file)
  if not s.ok:
    return s
  s = file.append(data)
  if s.ok and shouldSync:
    s = file.sync()
  if s.ok:
    s = file.close()
  if file != nil:
    file.destruct()
  if not s.ok:
    discard env.deleteFile(fname)
  s

proc writeStringToFile(T: typedesc[Leveldb], env: LeveldbEnv, data: LeveldbSlice, fname: string): LevelDbStatus {.impl: "leveldbenv_writeStringToFile".} =
  Leveldb.doWriteStringToFile(env, data, fname, false)

proc writeStringToFileSync(T: typedesc[Leveldb], env: LeveldbEnv, data: LeveldbSlice, fname: string): LevelDbStatus {.impl: "leveldbenv_writeStringToFileSync".} =
  Leveldb.doWriteStringToFile(env, data, fname, true)

proc readFileToString(T: typedesc[Leveldb], env: LeveldbEnv, fname: string, data: ptr string): LevelDbStatus {.impl: "leveldbenv_readFileToString".} =
  data[].setLen(0)
  var file: LeveldbSequentialFile
  var s = env.newSequentialFile(fname, addr file)
  if not s.ok:
    return s
  const kBufferSize = 8192
  let space = cast[ptr char](alloc(kBufferSize))
  while true:
    var fragment = LeveldbSlice()
    s = file.read(kBufferSize, addr fragment, space)
    if not s.ok:
      break
    ldbAppend(data, fragment.data, fragment.size)
    if fragment.size == 0:
      break
  dealloc(space)
  if file != nil:
    file.destruct()
  s

proc initDefaultEnvEntry() {.nimcall, raises: [].} =
  Leveldb.initDefaultEnv()

proc default(T: typedesc[LeveldbEnv]): LeveldbEnv {.impl: "leveldbenv_default".} =
  discard threadOnce(addr LeveldbEnv.once, initDefaultEnvEntry)
  LeveldbEnv.defaultEnv
