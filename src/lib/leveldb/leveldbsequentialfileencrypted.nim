import api
import statushelpers

proc construct(self: LeveldbSequentialFileEncrypted, file: LeveldbSequentialFile, key: string) {.impl: "leveldbsequentialfileencrypted_construct".} =
  self.file = file
  self.cipher = newCryptoSymmetricSymmetric(CryptoSymmetricSystem(1), CryptoSymmetricOperationMode(2))
  let cipher = self.cipher
  let k = key.substr(0, int(cipher.getKeySize()) - 1)
  let iv = key.substr(0, int(self.cipher.getBlockSize()) - 1)
  cipher.init(k, iv)

proc init(self: LeveldbSequentialFileEncrypted, contentId: string): LevelDbStatus {.impl: "leveldbsequentialfileencrypted_init".} =
  var header: array[0x100, char]
  var res = ldbSlice(cast[LeveldbBuf](addr header[0]), 0x100)
  discard self.file.read(0x100, addr res, addr header[0])
  if res.size != 0x100:
    return statusIOError(ldbSlice("Failed encrypted file header size check"))
  var magic: uint32
  copyMem(addr magic, addr header[4], 4)
  if magic != 0x9bcfb9fc'u32:
    return statusIOError(ldbSlice("Failed encrypted file signature check"))
  if header[0] != '\0':
    return statusIOError(ldbSlice("Failed encrypted file header version"))
  var stored = ""
  for i in 0x11 ..< 0x100:
    if header[i] == '\0':
      break
    stored.add header[i]
  if contentId != stored:
    return statusIOError(ldbSlice("Failed encrypted file productId comparison"))

proc destruct(self: LeveldbSequentialFileEncrypted) {.impl: "leveldbsequentialfileencrypted_destruct".} =
  if self.file != nil:
    self.file.destruct()
  self.cipher = nil
  LeveldbSequentialFile_destruct(self)

proc read(self: LeveldbSequentialFileEncrypted, n: uint32, res: ptr LeveldbSlice, scratch: ptr char): LevelDbStatus {.impl: "leveldbsequentialfileencrypted_read".} =
  result = self.file.read(n, res, scratch)
  let plain = self.cipher.decrypt(ldbToString(res[]))
  if plain.len != 0:
    copyMem(scratch, unsafeAddr plain[0], plain.len)

proc skip(self: LeveldbSequentialFileEncrypted, n: uint64): LevelDbStatus {.impl: "leveldbsequentialfileencrypted_skip".} =
  self.file.skip(n)
