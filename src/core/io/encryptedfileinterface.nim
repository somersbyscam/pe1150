import api
from std/strutils import find

proc seekStream(stream: var EncryptedStream, offset: int64, direction: int32) =
  stream.state = stream.state and not 2'i32
  if (stream.state and 5) != 0:
    return
  var target = offset
  case direction
  of 1: target = int64(stream.position) + offset
  of 2: target = int64(stream.data.len) + offset
  else: discard
  if target < 0 or target > int64(stream.data.len):
    stream.state = stream.state or 4
  else:
    stream.position = int32(target)

proc isEncryptedZip(T: typedesc[EncryptedFileInterface], path: string, contentId: var string, fileSystem: ResourceFileSystem): bool {.impl: "encryptedfileinterface_isEncryptedZip".} =
  let cleaned = McFile.cleanPath(path)
  if McFile.isDirectory(cleaned) or not McFile.exists(cleaned):
    return false
  let files = AppPlatform.singleton().getFileInterface(fileSystem)
  let handle = files.fopen(cleaned, "rb")
  if handle == nil:
    return false
  var header: array[0x100, uint8]
  let n = files.fread(addr header[0], 1, 0x100, handle)
  discard files.fclose(handle)
  var good = false
  if n == 0x100:
    var magic: uint32
    copyMem(addr magic, addr header[4], 4)
    if magic == 0x9bcfb9fc'u32:
      good = header[0] == 0
  var id = ""
  var i = 0x11
  while i < header.len and header[i] != 0:
    id.add char(header[i])
    inc i
  contentId = id
  good and contentId.len == int(header[0x10])

proc construct(self: EncryptedFileInterface, key: string, fileSystem: ResourceFileSystem) {.impl: "encryptedfileinterface_construct".} =
  self.key = key
  self.fileInterface = AppPlatform.singleton().getFileInterface(fileSystem)
  self.path = ""
  self.mode = ""

proc destruct(self: EncryptedFileInterface) {.impl: "encryptedfileinterface_destruct".} =
  discard

proc fopen(self: EncryptedFileInterface, path: string, mode: string): pointer {.impl: "encryptedfileinterface_fopen".} =
  if mode.find('w') >= 0:
    return nil
  let handle = cast[pointer](addr self.stream)
  if self.stream.state == 0 and self.path == path and self.mode == mode:
    seekStream(self.stream, 0, 0)
    return handle
  self.stream.state = 0
  self.path = path
  self.mode = mode
  let file = self.fileInterface.fopen(path, mode)
  var header: array[0x100, uint8]
  let got = self.fileInterface.fread(addr header[0], 1, 0x100, file)
  var magic = 0'u32
  copyMem(addr magic, addr header[4], 4)
  if got != 0x100 or header[0] != 0 or magic != 0x9bcfb9fc'u32:
    discard self.fileInterface.fclose(file)
    return nil
  var cipher = ""
  var chunk: array[0x4000, uint8]
  while true:
    let count = self.fileInterface.fread(addr chunk[0], 1, 0x4000, file)
    if count == 0:
      break
    let old = cipher.len
    cipher.setLen(old + int(count))
    copyMem(addr cipher[old], addr chunk[0], int(count))
  discard self.fileInterface.fclose(file)

  let cipherEngine = newCryptoSymmetricSymmetric(CryptoSymmetricSystem(1), CryptoSymmetricOperationMode(2))
  let keySize = int(cipherEngine.getKeySize())
  let blockSize = int(cipherEngine.getBlockSize())
  cipherEngine.init(self.key[0 ..< min(keySize, self.key.len)], self.key[0 ..< min(blockSize, self.key.len)])
  self.stream.data = cipherEngine.decrypt(cipher)
  self.stream.position = 0
  handle

proc fclose(self: EncryptedFileInterface, handle: pointer): int32 {.impl: "encryptedfileinterface_fclose".} =
  seekStream(cast[ptr EncryptedStream](handle)[], 0, 0)
  0

proc fseek(self: EncryptedFileInterface, handle: pointer, offset: int64, origin: int32): int32 {.impl: "encryptedfileinterface_fseek".} =
  let stream = cast[ptr EncryptedStream](handle)
  seekStream(stream[], offset, if origin == 1: 1 elif origin == 2: 2 else: 0)
  if (stream.state and 5) != 0: -1 else: 0

proc ftell(self: EncryptedFileInterface, handle: pointer): int64 {.impl: "encryptedfileinterface_ftell".} =
  let stream = cast[ptr EncryptedStream](handle)
  if (stream.state and 5) != 0: -1 else: int64(stream.position)

proc fread(self: EncryptedFileInterface, dst: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "encryptedfileinterface_fread".} =
  let remaining = self.stream.data.len - int(self.stream.position)
  let n = min(int(count), remaining)
  if n > 0:
    copyMem(dst, addr self.stream.data[self.stream.position], n)
    self.stream.position = self.stream.position + int32(n)
  uint32(max(n, 0))

proc fwrite(self: EncryptedFileInterface, src: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "encryptedfileinterface_fwrite".} =
  0

proc getFileType(self: EncryptedFileInterface, path: string, fileSystem: ResourceFileSystem): uint8 {.impl: "encryptedfileinterface_getFileType".} =
  0
