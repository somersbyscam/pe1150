import api
import statushelpers

proc archiveFile(self: var LeveldbRepairer, fname: string) {.impl: "leveldbrepairer_archiveFile".} =
  var cname = fname
  for i in 0 ..< cname.len:
    if cname[i] == '\0':
      cname.setLen(i)
      break
  var slash = -1
  for i in countdown(cname.len - 1, 0):
    if cname[i] == '/':
      slash = i
      break
  var newDir = ""
  if slash >= 0:
    newDir = fname[0 ..< slash]
  newDir.add "/lost"
  discard self.env.createDir(newDir)
  var newFile = newDir
  newFile.add "/"
  newFile.add(if slash < 0: cname else: cname[slash + 1 .. ^1])
  let s = self.env.renameFile(fname, newFile)
  Leveldb.log(self.options.infoLog, "Archiving %s: %s\n", [fmtArg(cname), fmtArg(s.toString())])

proc corruption(self: LeveldbRepairerLogReporter, bytes: uint32, s: LevelDbStatus) {.impl: "leveldbrepairer_corruption".} =
  Leveldb.log(self.infoLog, "Log #%llu: dropping %d bytes; %s", [
    fmtArg(self.lognum), fmtArg(cast[int32](bytes)), fmtArg(s.toString())])

proc destruct(self: LeveldbRepairerLogReporter) {.impl: "leveldbrepairer_destruct".} = discard
