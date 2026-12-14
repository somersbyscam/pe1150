import api

proc construct(self: SystemFilePicker) {.impl: "systemfilepicker_construct".} =
  discard

proc destruct(self: SystemFilePicker) {.impl: "systemfilepicker_destruct".} =
  discard

proc initFilePick(self: SystemFilePicker, path: string, callback: proc (a0: bool, a1: FileInfo) {.closure, raises: [].}) {.impl: "systemfilepicker_initFilePick".} =
  if path.len == 0 or not McFile.exists(path):
    callback(false, FileInfo())
  else:
    callback(true, SystemFilePicker.fillFileInfo(path))

proc fillFileInfo(T: typedesc[SystemFilePicker], path: string): FileInfo {.impl: "systemfilepicker_fillFileInfo".} =
  if path.len != 0 and McFile.exists(path):
    let stat = McFile.getFileStat(path)
    result.unk0 = path

    result.size = cast[uint64](int64(cast[int32](stat.sizeLow)))
    result.unkc = CryptoUtils.getFileChecksum(path)

proc readBytes(self: SystemFilePicker, file: FileInfo, offset: uint64, size: uint64, dest: var seq[uint8]): int64 {.impl: "systemfilepicker_readBytes".} =
  if file.unk0.len != 0 and McFile.exists(file.unk0):
    return McFile.getFileData(file.unk0, offset, size, dest)
  -1

proc writeBytes(self: SystemFilePicker, file: FileInfo, offset: uint64, size: uint64, data: seq[uint8]): bool {.impl: "systemfilepicker_writeBytes".} =
  if file.unk0.len == 0 or not McFile.exists(file.unk0):
    return false
  McFile.writeFileData(file.unk0, offset, size, data, "a+b")
