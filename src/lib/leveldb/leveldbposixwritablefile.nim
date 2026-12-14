import api
import statushelpers

proc destruct(self: LeveldbPosixWritableFile) {.impl: "leveldbposixwritablefile_destruct".} =
  if self.file != nil:
    discard stdioFclose(self.file)
  LeveldbWritableFile_destruct(self)

proc append(self: LeveldbPosixWritableFile, data: LeveldbSlice): LevelDbStatus {.impl: "leveldbposixwritablefile_append".} =
  let r = stdioFwrite(data.data, 1, data.size, self.file)
  if r != data.size:
    return posixError(self.filename, libcErrno())

proc close(self: LeveldbPosixWritableFile): LevelDbStatus {.impl: "leveldbposixwritablefile_close".} =
  if stdioFclose(self.file) != 0:
    result = posixError(self.filename, libcErrno())
  self.file = nil

proc flush(self: LeveldbPosixWritableFile): LevelDbStatus {.impl: "leveldbposixwritablefile_flush".} =
  if stdioFflush(self.file) != 0:
    return posixError(self.filename, libcErrno())

proc syncDirIfManifest(self: LeveldbPosixWritableFile): LevelDbStatus =
  var f = self.filename
  for i in 0 ..< f.len:
    if f[i] == '\0':
      f.setLen(i)
      break
  var sep = -1
  for i in countdown(f.len - 1, 0):
    if f[i] == '/':
      sep = i
      break
  var dir: string
  var basename: string
  if sep < 0:
    dir = "."
    basename = f
  else:
    dir = f[0 ..< sep]
    basename = f[sep + 1 .. ^1]
  if basename.len >= 8 and basename[0 ..< 8] == "MANIFEST":
    let fd = posixOpen(dir, 0, 0)
    if fd < 0:
      result = posixError(dir, libcErrno())
    else:
      if posixFsync(fd) < 0:
        result = posixError(dir, libcErrno())
      discard libcClose(fd)

proc sync(self: LeveldbPosixWritableFile): LevelDbStatus {.impl: "leveldbposixwritablefile_sync".} =
  var s = self.syncDirIfManifest()
  if not s.ok:
    return s
  if stdioFflush(self.file) != 0 or posixFdatasync(self.file) != 0:
    s = statusIOError(self.filename, libcStrerror(libcErrno()))
  s
