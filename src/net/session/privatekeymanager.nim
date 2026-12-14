import api

proc destruct(self: PrivateKeyManager) {.impl: "privatekeymanager_destruct".} =
  discard

proc isValid(self: PrivateKeyManager): bool {.impl: "privatekeymanager_isValid".} =
  self.privateKey != "" and self.publicKey != "" and self.asymmetric != nil

proc construct(self: PrivateKeyManager, system: CryptoAsymmetricSystem) {.impl: "privatekeymanager_construct".} =
  construct(KeyManager(self), "", system)
  self.privateKey = ""
  discard self.asymmetric.generateKeyPair(self.privateKey, self.publicKey)

proc construct(self: PrivateKeyManager, publicKey: string, privateKey: string, system: CryptoAsymmetricSystem) {.impl: "privatekeymanager_constructV2".} =
  construct(KeyManager(self), publicKey, system)
  self.privateKey = ""
  self.privateKey = Util.base64_decode(privateKey)

proc sign(self: PrivateKeyManager, data: string, hashType: CryptoHashHashType): string {.impl: "privatekeymanager_sign".} =
  self.asymmetric.signData(self.privateKey, data, hashType)

proc computeSecret(self: PrivateKeyManager, peer: KeyManager): string {.impl: "privatekeymanager_computeSecret".} =
  if not self.asymmetric.canComputeSecret():
    return ""
  if not peer.isValid() or int32(peer.asymmetric.system) != int32(self.asymmetric.system):
    return ""
  self.asymmetric.computeSharedSecret(self.privateKey, Util.base64_decode(peer.getPublicKey()))
