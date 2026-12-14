import api

proc fclose(self: FileInterface, handle: pointer): int32 {.impl: "fileinterface_fclose".} =
  stdioFclose(cast[ptr SFILE](handle))

proc fopen(self: FileInterface, path: string, mode: string): pointer {.impl: "fileinterface_fopen".} =
  cast[pointer](stdioFopen(path, mode))

proc fseek(self: FileInterface, handle: pointer, offset: int64, origin: int32): int32 {.impl: "fileinterface_fseek".} =
  stdioFseek(cast[ptr SFILE](handle), cast[int32](uint32(cast[uint64](offset) and 0xffffffff'u64)), origin)

proc ftell(self: FileInterface, handle: pointer): int64 {.impl: "fileinterface_ftell".} =
  int64(stdioFtell(cast[ptr SFILE](handle)))

proc fread(self: FileInterface, dst: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "fileinterface_fread".} =
  stdioFread(dst, size, count, cast[ptr SFILE](handle))

proc fwrite(self: FileInterface, src: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "fileinterface_fwrite".} =
  stdioFwrite(src, size, count, cast[ptr SFILE](handle))

proc getFileType(self: FileInterface, path: string, fileSystem: ResourceFileSystem): uint8 {.impl: "fileinterface_getFileType".} =
  let cleaned = McFile.cleanPath(path)
  if McFile.isDirectory(cleaned) or not McFile.exists(cleaned):
    return 0
  let handle = self.fopen(cleaned, "rb")
  if handle == nil:
    return 0
  var magic = 0'u32
  discard self.fread(addr magic, 1, 4, handle)
  discard self.fclose(handle)
  if magic == 0x4034b50'u32:
    return 1
  var contentId = ""
  if EncryptedFileInterface.isEncryptedZip(path, contentId, fileSystem): 2 else: 3

proc destruct(self: FileInterface) {.impl: "fileinterface_destruct".} =
  discard
