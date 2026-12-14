import api
import statushelpers

proc destruct(self: LeveldbDB) {.impl: "leveldbdb_destruct".} = discard

proc put(self: LeveldbDB, opt: LeveldbWriteOptions, key: LeveldbSlice, value: LeveldbSlice): LevelDbStatus {.impl: "leveldbdb_put".} =
  var batch: LeveldbWriteBatch
  construct(batch)
  batch.put(key, value)
  result = self.write(opt, addr batch)
  destruct(batch)

proc delete(self: LeveldbDB, opt: LeveldbWriteOptions, key: LeveldbSlice): LevelDbStatus {.impl: "leveldbdb_delete".} =
  var batch: LeveldbWriteBatch
  construct(batch)
  batch.delete(key)
  result = self.write(opt, addr batch)
  destruct(batch)

proc open(T: typedesc[LeveldbDB], options: LeveldbOptions, dbname: string, dbptr: ptr LeveldbDB): LevelDbStatus {.impl: "leveldbdb_open".} =
  dbptr[] = nil
  let impl = newLeveldbDBImpl(options, dbname)
  impl.mutex.lock()
  var edit: LeveldbVersionEdit
  edit.clear()

  var saveManifest = false
  var s = impl.recover(addr edit, addr saveManifest)
  if s.ok and impl.mem == nil:

    let newLogNumber = impl.versions[].newFileNumber()
    var lfile: LeveldbWritableFile
    s = options.env.newWritableFile(Leveldb.logFileName(dbname, newLogNumber), addr lfile)
    if s.ok:
      edit.hasLogNumber = true
      edit.logNumber = newLogNumber
      impl.logfile = lfile
      impl.logfileNumber = newLogNumber
      impl.log = ldbNew(LeveldbLogWriter)
      construct(impl.log[], lfile)
      impl.mem = ldbNew(LeveldbMemTable)
      construct(impl.mem[], impl.internalComparator)
      memRef(impl.mem)
  if s.ok and saveManifest:
    edit.hasPrevLogNumber = true
    edit.prevLogNumber = 0
    edit.hasLogNumber = true
    edit.logNumber = impl.logfileNumber
    s = impl.versions[].logAndApply(addr edit, addr impl.mutex)
  if s.ok:
    impl.deleteObsoleteFiles()
    impl.maybeScheduleCompaction()
  impl.mutex.unlock()
  if s.ok:
    dbptr[] = impl
  else:
    impl.destruct()
  destruct(edit)
  s
