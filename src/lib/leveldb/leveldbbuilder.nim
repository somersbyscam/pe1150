import api
import statushelpers

proc buildTable(T: typedesc[Leveldb], dbname: string, env: LeveldbEnv, options: LeveldbOptions, tableCache: ptr LeveldbTableCache, iter: LeveldbIterator, meta: ptr LeveldbFileMetaData): LevelDbStatus {.impl: "leveldbbuilder_buildTable".} =
  var s: LevelDbStatus
  meta.fileSize = 0
  iter.seekToFirst()
  let fname = Leveldb.tableFileName(dbname, meta.number)
  if iter.valid():
    var file: LeveldbWritableFile
    s = env.newWritableFile(fname, addr file)
    if not s.ok:
      return s
    let builder = ldbNew(LeveldbTableBuilder)
    construct(builder[], options, file)
    meta.smallest.decodeFrom(iter.key())
    while iter.valid():
      let key = iter.key()
      meta.largest.decodeFrom(key)
      builder[].add(key, iter.value())
      iter.next()

    if s.ok:
      s = builder[].finish()
      if s.ok:
        meta.fileSize = builder[].fileSize()
    else:
      builder[].abandon()
    destruct(builder[])
    ldbDelete(builder)

    if s.ok:
      s = file.sync()
    if s.ok:
      s = file.close()
    if file != nil:
      file.destruct()
    file = nil
    if s.ok:

      let it = tableCache[].newIterator(ldbReadOptions(), meta.number, meta.fileSize, nil)
      s = it.status()
      if it != nil:
        it.destruct()

  if not iter.status().ok:
    s = iter.status()
  if s.ok and meta.fileSize > 0:
    discard
  else:
    discard env.deleteFile(fname)
  s
