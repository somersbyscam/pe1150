import api
import statushelpers

proc construct(self: LeveldbWritableFileEncrypted, file: LeveldbWritableFile, contentId: string, key: string) {.impl: "leveldbwritablefileencrypted_construct".} =
  self.file = file
  self.cipher = newCryptoSymmetricSymmetric(CryptoSymmetricSystem(1), CryptoSymmetricOperationMode(2))
  let cipher = self.cipher
  let k = key.substr(0, int(cipher.getKeySize()) - 1)
  let iv = key.substr(0, int(self.cipher.getBlockSize()) - 1)
  cipher.init(k, iv)

  var header = newString(0x100)
  let magic = 0x9bcfb9fc'u32
  copyMem(addr header[4], unsafeAddr magic, 4)
  header[0x10] = char(contentId.len and 0xff)
  let n = min(contentId.len, 0x100 - 0x11)
  if n != 0:
    copyMem(addr header[0x11], unsafeAddr contentId[0], n)
  discard self.file.append(ldbSlice(header))

proc close(self: LeveldbWritableFileEncrypted): LevelDbStatus {.impl: "leveldbwritablefileencrypted_close".} =
  if self.file != nil:
    result = self.file.close()
    self.file = nil

proc destruct(self: LeveldbWritableFileEncrypted) {.impl: "leveldbwritablefileencrypted_destruct".} =
  if self.file != nil:
    discard self.file.close()
    self.file = nil
  self.cipher = nil
  LeveldbWritableFile_destruct(self)

proc append(self: LeveldbWritableFileEncrypted, data: LeveldbSlice): LevelDbStatus {.impl: "leveldbwritablefileencrypted_append".} =
  let encrypted = self.cipher.encrypt(ldbToString(data))
  self.file.append(ldbSlice(encrypted))

proc flush(self: LeveldbWritableFileEncrypted): LevelDbStatus {.impl: "leveldbwritablefileencrypted_flush".} =
  self.file.flush()

proc sync(self: LeveldbWritableFileEncrypted): LevelDbStatus {.impl: "leveldbwritablefileencrypted_sync".} =
  self.file.sync()
