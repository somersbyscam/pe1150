import api

proc construct(self: EncryptedNetworkPeer, peer: NetworkPeer) {.impl: "encryptednetworkpeer_construct".} =
  self.peer = peer

proc destruct(self: EncryptedNetworkPeer) {.impl: "encryptednetworkpeer_destruct".} =
  self.hmac = nil
  self.cipher = nil

proc sendPacket(self: EncryptedNetworkPeer, data: string, reliability: NetworkPeerReliability, a2: int32) {.impl: "encryptednetworkpeer_sendPacket".} =
  if self.cipher.isNil:
    self.peer.sendPacket(data, NetworkPeerReliability(1), 0)
    return
  let counter = self.sendCounter
  self.sendCounter = counter + 1
  var message = data
  message.add self.hmac[].sign(message, counter)
  self.peer.sendPacket(self.cipher.encrypt(message), NetworkPeerReliability(1), 0)

proc receivePacket(self: EncryptedNetworkPeer, data: var string): int32 {.impl: "encryptednetworkpeer_receivePacket".} =
  var packet = ""
  result = self.peer.receivePacket(packet)
  if result == 0:
    if self.cipher.isNil:
      data = packet
    else:
      let decrypted = self.cipher.decrypt(packet)
      let pos = uint32(decrypted.len) - uint32(self.hmac[].resultSize())
      if pos > uint32(decrypted.len):
        raiseAssert("basic_string::substr")
      let signature = decrypted[int(pos) ..< decrypted.len]
      data = decrypted[0 ..< int(pos)]
      let counter = self.receiveCounter
      self.receiveCounter = counter + 1
      let expected = self.hmac[].sign(data, counter)
      result = if expected == signature: 0 else: 2

proc getNetworkStatus(self: EncryptedNetworkPeer): NetworkPeerNetworkStatus {.impl: "encryptednetworkpeer_getNetworkStatus".} =
  self.peer.getNetworkStatus()

proc enableEncryption(self: EncryptedNetworkPeer, key: string) {.impl: "encryptednetworkpeer_enableEncryption".} =
  self.cipher = newCryptoSymmetricSymmetric(CryptoSymmetricSystem(1), CryptoSymmetricOperationMode(2))
  let keySize = int(self.cipher.getKeySize())
  let blockSize = int(self.cipher.getBlockSize())
  self.cipher.init(key[0 ..< min(key.len, keySize)], key[0 ..< min(key.len, blockSize)])
  self.hmac = create(CryptoHashHMAC)
  construct(self.hmac[], CryptoHashHashType(2), key, 8)
