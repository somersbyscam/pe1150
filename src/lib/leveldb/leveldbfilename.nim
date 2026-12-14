import api

proc makeFileName(name: string, number: uint64, suffix: string): string =
  var digits = $number
  while digits.len < 6:
    digits = "0" & digits
  name & "/" & digits & "." & suffix

proc logFileName(T: typedesc[Leveldb], a0: string, a1: uint64): string {.impl: "leveldbfilename_logFileName".} =
  makeFileName(a0, a1, "log")

proc tableFileName(T: typedesc[Leveldb], a0: string, a1: uint64): string {.impl: "leveldbfilename_tableFileName".} =
  makeFileName(a0, a1, "ldb")

proc sstTableFileName(T: typedesc[Leveldb], a0: string, a1: uint64): string {.impl: "leveldbfilename_sstTableFileName".} =
  makeFileName(a0, a1, "sst")

proc descriptorFileName(T: typedesc[Leveldb], a0: string, a1: uint64): string {.impl: "leveldbfilename_descriptorFileName".} =
  var digits = $a1
  while digits.len < 6:
    digits = "0" & digits
  a0 & "/MANIFEST-" & digits

proc currentFileName(T: typedesc[Leveldb], a0: string): string {.impl: "leveldbfilename_currentFileName".} =
  a0 & "/CURRENT"

proc lockFileName(T: typedesc[Leveldb], a0: string): string {.impl: "leveldbfilename_lockFileName".} =
  a0 & "/LOCK"

proc tempFileName(T: typedesc[Leveldb], a0: string, a1: uint64): string {.impl: "leveldbfilename_tempFileName".} =
  makeFileName(a0, a1, "dbtmp")

proc infoLogFileName(T: typedesc[Leveldb], a0: string): string {.impl: "leveldbfilename_infoLogFileName".} =
  a0 & "/LOG"

proc oldInfoLogFileName(T: typedesc[Leveldb], a0: string): string {.impl: "leveldbfilename_oldInfoLogFileName".} =
  a0 & "/LOG.old"

proc parseFileName(T: typedesc[Leveldb], a0: string, a1: ptr uint64, a2: ptr LeveldbFileType): bool {.impl: "leveldbfilename_parseFileName".} =
  var rest = ldbSlice(a0)
  if ldbEquals(rest, ldbSlice("CURRENT")):
    a1[] = 0
    a2[] = ldbCurrentFile
  elif ldbEquals(rest, ldbSlice("LOCK")):
    a1[] = 0
    a2[] = ldbDBLockFile
  elif ldbEquals(rest, ldbSlice("LOG")) or ldbEquals(rest, ldbSlice("LOG.old")):
    a1[] = 0
    a2[] = ldbInfoLogFile
  elif ldbStartsWith(rest, ldbSlice("MANIFEST-")):
    ldbRemovePrefix(rest, 9)
    var num: uint64
    if not Leveldb.consumeDecimalNumber(addr rest, addr num):
      return false
    if rest.size != 0:
      return false
    a2[] = ldbDescriptorFile
    a1[] = num
  else:

    var num: uint64
    if not Leveldb.consumeDecimalNumber(addr rest, addr num):
      return false
    let suffix = rest
    if ldbEquals(suffix, ldbSlice(".log")):
      a2[] = ldbLogFile
    elif ldbEquals(suffix, ldbSlice(".sst")) or ldbEquals(suffix, ldbSlice(".ldb")):
      a2[] = ldbTableFile
    elif ldbEquals(suffix, ldbSlice(".dbtmp")):
      a2[] = ldbTempFile
    else:
      return false
    a1[] = num
  true

proc setCurrentFile(T: typedesc[Leveldb], a0: LeveldbEnv, a1: string, a2: uint64): LevelDbStatus {.impl: "leveldbfilename_setCurrentFile".} =
  let manifest = Leveldb.descriptorFileName(a1, a2)
  let contents = manifest[a1.len + 1 .. ^1] & "\n"
  let tmp = Leveldb.tempFileName(a1, a2)
  result = Leveldb.writeStringToFileSync(a0, ldbSlice(contents), tmp)
  if not result.failed:
    result = a0.renameFile(tmp, a1 & "/CURRENT")
  if result.failed:
    discard a0.deleteFile(tmp)
