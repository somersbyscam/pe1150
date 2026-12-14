import api

proc destruct(self: KeyManager) {.impl: "keymanager_destruct".} =
  discard

proc isValid(self: KeyManager): bool {.impl: "keymanager_isValid".} =
  self.publicKey != "" and self.asymmetric != nil

proc construct(self: KeyManager, publicKey: string, system: CryptoAsymmetricSystem) {.impl: "keymanager_construct".} =
  self.publicKey = ""
  self.asymmetric = newCryptoAsymmetricAsymmetric(system)
  self.publicKey = Util.base64_decode(publicKey)

proc verify(self: KeyManager, data: string, signature: string, hashType: CryptoHashHashType): bool {.impl: "keymanager_verify".} =
  self.asymmetric.verifyData(self.publicKey, signature, data, hashType)

proc getPublicKey(self: KeyManager): string {.impl: "keymanager_getPublicKey".} =
  Util.base64_encode(self.publicKey, true)
