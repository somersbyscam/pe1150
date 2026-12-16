import api
from std/strutils import find

proc construct(self: var ZipUtilsUnzipSettings, other: ZipUtilsUnzipSettings) {.impl: "ziputils_construct".} =
  self = other

proc construct(self: var ZipUtilsZipFileRestrictions) {.impl: "ziputils_constructV2".} =
  discard

proc destruct(self: var ZipUtilsZipFileRestrictions) {.impl: "ziputils_destruct".} =
  discard

proc allowFile(self: ZipUtilsZipFileRestrictions, path: string): bool {.impl: "ziputils_allowFile".} =
  if self.forbiddenExtensions.len != 0:
    if Util.toLower(Util.getExtension(path)) in self.forbiddenExtensions:
      return false
  if self.restrictedExtensions.len == 0:
    return true
  Util.toLower(Util.getExtension(path)) in self.restrictedExtensions

proc addForbiddenExtensions(self: var ZipUtilsZipFileRestrictions, extensions: seq[string]) {.impl: "ziputils_addForbiddenExtensions".} =
  for e in extensions:
    self.forbiddenExtensions.incl e

proc addRestrictedExtensions(self: var ZipUtilsZipFileRestrictions, extensions: seq[string]) {.impl: "ziputils_addRestrictedExtensions".} =
  for e in extensions:
    self.restrictedExtensions.incl e

proc construct(self: var ZipUtilsZipSettings) {.impl: "ziputils_constructV3".} =
  self.restrictions = initZipUtilsZipFileRestrictions()
  self.unk30 = false
  self.compressionLevel = ZipUtilsZipCompressionLevel(-1)
  self.password = ""

proc destruct(self: var ZipUtilsZipSettings) {.impl: "ziputils_destructV2".} =
  discard

proc construct(self: var ZipUtilsZipSettings, level: ZipUtilsZipCompressionLevel) {.impl: "ziputils_constructV4".} =
  self.restrictions = initZipUtilsZipFileRestrictions()
  self.unk30 = false
  self.compressionLevel = level
  self.password = ""

proc construct(self: var ZipUtilsUnzipSettings) {.impl: "ziputils_constructV5".} =
  self.restrictions = initZipUtilsZipFileRestrictions()
  self.unk30 = false
  self.unk31 = false
  self.fileInterface = nil
  self.password = ""

proc destruct(self: var ZipUtilsUnzipSettings) {.impl: "ziputils_destructV3".} =
  discard

proc construct(self: ZipUtilsZipProgress) {.impl: "ziputils_constructV6".} =
  self.total = 0
  self.current = 0
  discard threadAtomicXchg32(addr self.total, 0)
  discard threadAtomicXchg32(addr self.current, 0)

proc clear(self: ZipUtilsZipProgress) {.impl: "ziputils_clear".} =
  discard threadAtomicXchg32(addr self.total, 0)
  discard threadAtomicXchg32(addr self.current, 0)

proc destruct(self: ZipUtilsZipProgress) {.impl: "ziputils_destructV4".} =
  discard

proc zip(T: typedesc[ZipUtils], source: string, dest: string, progress: ZipUtilsZipProgress, settings: ZipUtilsZipSettings): int32 {.impl: "ziputils_zip".} =
  var files: seq[string]
  discard threadAtomicXchg32(addr progress.total, 0)
  discard threadAtomicXchg32(addr progress.current, 0)
  if not McFile.exists(source):
    return -1
  if not McFile.isDirectory(source):
    files.add source
  else:
    var root = source
    while true:

      if root.len == 0 or root[^1] != '/':
        break
      root.setLen(root.len - 1)
    files = McFile.getDirectoryFilesRecursive(root)
    if files.len == 0:
      return -1
    for f in files.mitems:
      Util.stringReplace(f, "\\", "/", -1)
  var prefix = ""
  let parts = McFile.splitPath(source)
  if parts.len >= 2:

    prefix = parts[parts.len - (if settings.unk30: 1 else: 2)]
    if prefix.len == 0 or prefix[^1] != '/':
      prefix.add '/'
  let archive = zipOpen64(dest, 0)
  if archive == nil: return -1
  discard threadAtomicXchg32(addr progress.current, uint32(files.len))
  for index in 0 ..< files.len:
    if settings.restrictions.allowFile(files[index]):
      files[index] = McFile.cleanPath(files[index])
      var info = ZipFileInfo()
      let stat = McFile.getFileStat(files[index])
      var local = McFile.getLastModifiedDateAsLocalTime(stat)
      if local == nil:
        var now = LibcTm()
        discard libcLocaltime(libcTime(), now)
        McFile.localtimeBuffer = now
        local = addr McFile.localtimeBuffer
      info.sec = local.sec
      info.min = local.min
      info.hour = local.hour
      info.mday = local.mday
      info.mon = local.mon
      info.year = local.year
      var name = files[index]
      let pos = name.find(prefix)
      doAssert pos >= 0
      let erased = min(prefix.len, name.len - pos)
      name = name[0 ..< pos] & name[pos + erased .. ^1]
      result = zipOpenNewFileInZip364(archive, name, info, 8, int32(settings.compressionLevel), 0, -15, 8, 0, settings.password, 0, 1)
      if result != 0: break
      let input = stdioFopen(files[index], "rb")
      if input == nil:
        result = -1
      else:
        var buffer: array[1024, uint8]
        while result == 0:
          let got = stdioFread(addr buffer[0], 1, 0x400, input)
          if got < 0x400 and stdioFeof(input) == 0:
            result = -1
            break
          if got == 0: break
          result = zipWriteInFileInZip(archive, addr buffer[0], got)
      let closed = zipCloseFileInZip(archive)
      if result == 0: result = closed
      if input != nil and stdioFclose(input) != 0 and result == 0: result = -1
      if result != 0: break
    discard threadAtomicAdd(addr progress.total, 1)
  let closed = zipClose(archive)
  if result == 0: result = closed

proc unzip(T: typedesc[ZipUtils], source: string, dest: string, progress: ZipUtilsZipProgress, settings: ZipUtilsUnzipSettings): int32 {.impl: "ziputils_unzip".} =
  discard threadAtomicXchg32(addr progress.total, 0)
  discard threadAtomicXchg32(addr progress.current, 0)
  if not McFile.exists(dest) or not McFile.isDirectory(dest):
    return -1
  result = -1
  if not McFile.exists(source):
    return
  var wrapper: ZlibFileInterfaceWrapper
  wrapper.construct(settings.fileInterface)
  let archive = unzOpen(source, wrapper.getZipFunctions())
  if archive != nil:
    let base = McFile.cleanPath(dest) & "/"
    var entries = 0'u32
    if unzGetGlobalInfo(archive, entries) == 0:
      discard threadAtomicXchg32(addr progress.current, entries)
      var index = 0'u32
      var finished = true
      while index < entries:
        var rawName = ""
        if unzGetCurrentFileInfo(archive, rawName, 0x400) != 0:
          result = unzClose(archive)
          finished = false
          break
        var target = McFile.cleanPath(Util.cp437ToUTF8(base & rawName))
        if rawName.len != 0 and rawName[^1] == '/':
          target.add '/'
        var failed = false
        if settings.restrictions.allowFile(target):
          if target.len != 0 and target[^1] == '/':
            if not McFile.createFolder(target):
              discard unzClose(archive)
              result = -1
              failed = true
          elif not (settings.unk31 and McFile.exists(target)):
            let opened = if settings.password.len == 0: unzOpenCurrentFile(archive) else: unzOpenCurrentFilePassword(archive)
            if opened != 0:
              discard unzClose(archive)
              result = opened
              failed = true
            else:
              let parts = McFile.splitPath(target)
              var folderMade = true
              if parts.len >= 2:
                folderMade = McFile.createFolder(parts[parts.len - 2])
                if not folderMade:
                  discard unzCloseCurrentFile(archive)
                  discard unzClose(archive)
                  result = -1
                  failed = true
              if folderMade:
                let output = stdioFopen(target, "wb")
                if output == nil:
                  discard unzCloseCurrentFile(archive)
                  result = unzClose(archive)
                  failed = true
                else:
                  var buffer: array[1024, uint8]
                  while true:
                    let got = unzReadCurrentFile(archive, addr buffer[0], 0x400)
                    if got < 0:
                      discard unzCloseCurrentFile(archive)
                      result = unzClose(archive)
                      failed = true
                      break
                    if got < 1:
                      discard stdioFclose(output)
                      let closed = unzCloseCurrentFile(archive)
                      if closed != 0:
                        discard unzClose(archive)
                        failed = true
                        result = closed
                      break
                    discard stdioFwrite(addr buffer[0], uint32(got), 1, output)
        if not failed:
          if index + 1 < entries and unzGoToNextFile(archive) != 0:
            result = unzClose(archive)
            failed = true
          else:
            discard threadAtomicXchg32(addr progress.total, index + 1)
        if failed:
          finished = false
          break
        index = index + 1
      if finished:
        result = unzClose(archive)
        if result == 0 and settings.unk30:
          result = if McFile.deleteFile(source): 0 else: -1
    else:
      result = unzClose(archive)
  zlibFileFuncsFree(wrapper.getZipFunctions())

proc zipEncodedPathToUTF8(T: typedesc[ZipUtils], path: string): string {.impl: "ziputils_zipEncodedPathToUTF8".} =
  McFile.cleanPath(Util.cp437ToUTF8(path))

proc getFilenames(T: typedesc[ZipUtils], zipPath: string, dest: var seq[string], settings: ZipUtilsUnzipSettings): bool {.impl: "ziputils_getFilenames".} =
  var wrapper: ZlibFileInterfaceWrapper
  wrapper.construct(settings.fileInterface)
  let archive = unzOpen64(zipPath, wrapper.getZipFunctions())
  if archive != nil:
    var status = unzGoToFirstFile(archive)
    if status == 0:
      while true:
        var name = ""
        discard unzGetCurrentFileInfo(archive, name, 0x100)
        dest.add McFile.cleanPath(name)
        status = unzGoToNextFile(archive)
        if status != 0:
          break
    discard unzCloseCurrentFile(archive)
    discard unzClose(archive)
    result = status == -100
  zlibFileFuncsFree(wrapper.getZipFunctions())

proc exists(T: typedesc[ZipUtils], zipPath: string, entry: string): bool {.impl: "ziputils_exists".} =
  let archive = unzOpen64(zipPath, nil)
  if archive == nil:
    return false
  let located = unzLocateFile(archive, entry, 2)
  discard unzClose(archive)
  located == 0

proc getProgress(self: var ZipUtilsZipProgressList): float32 {.impl: "ziputils_getProgress".} =
  threadMutexLock(addr self.mutex)
  var done = 0'f32
  var count = 0'f32
  for p in self.progress:
    done = done + float32(p.total)
    count = count + float32(p.current)
  threadMutexUnlock(addr self.mutex)
  done / count

proc createProgress(self: var ZipUtilsZipProgressList): ZipUtilsZipProgress {.impl: "ziputils_createProgress".} =
  threadMutexLock(addr self.mutex)
  result = newZipUtilsZipProgress()
  self.progress.add result
  threadMutexUnlock(addr self.mutex)

proc construct(self: var ZipUtilsZipSettings, other: ZipUtilsZipSettings) {.impl: "ziputils_constructV7".} =
  self = other
