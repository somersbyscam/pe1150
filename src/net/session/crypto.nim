import api

proc fromSystemString(T: typedesc[CryptoAsymmetric], name: string, system: var CryptoAsymmetricSystem): bool {.impl: "crypto_fromSystemString".} =
  let names = [CryptoAsymmetric.RSA_1024, CryptoAsymmetric.RSA_2048, CryptoAsymmetric.RSA_4096,
    CryptoAsymmetric.EC_prime256v1, CryptoAsymmetric.EC_secp256k1, CryptoAsymmetric.EC_secp384r1,
    CryptoAsymmetric.EC_secp521r1]
  for i in 0 ..< 7:
    if name == names[i]:
      system = CryptoAsymmetricSystem(int32(i))
      return true
  false

proc construct(self: CryptoAsymmetricAsymmetric, system: CryptoAsymmetricSystem) {.impl: "crypto_construct".} =
  self.system = system
  self.impl = nil
  Crypto.init()
  self.impl = newCryptoAsymmetricOpenSSLInterface(system)

proc getSystemIdentifier(self: CryptoAsymmetricAsymmetric): string {.impl: "crypto_getSystemIdentifier".} =
  case uint32(self.system)
  of 0: CryptoAsymmetric.RSA_1024
  of 1: CryptoAsymmetric.RSA_2048
  of 2: CryptoAsymmetric.RSA_4096
  of 3: CryptoAsymmetric.EC_prime256v1
  of 4: CryptoAsymmetric.EC_secp256k1
  of 5: CryptoAsymmetric.EC_secp384r1
  of 6: CryptoAsymmetric.EC_secp521r1
  else: ""

proc generateKeyPair(self: CryptoAsymmetricAsymmetric, privateKey: var string, publicKey: var string): bool {.impl: "crypto_generateKeyPair".} =
  self.impl.generateKeyPair(privateKey, publicKey)

proc encryptData(self: CryptoAsymmetricAsymmetric, key: string, data: string, padding: CryptoAsymmetricPadding): string {.impl: "crypto_encryptData".} =
  self.impl.encryptData(key, data, padding)

proc decryptData(self: CryptoAsymmetricAsymmetric, key: string, data: string, padding: CryptoAsymmetricPadding): string {.impl: "crypto_decryptData".} =
  self.impl.decryptData(key, data, padding)

proc computeSharedSecret(self: CryptoAsymmetricAsymmetric, privateKey: string, peerPublicKey: string): string {.impl: "crypto_computeSharedSecret".} =
  self.impl.computeSharedSecret(privateKey, peerPublicKey)

proc signData(self: CryptoAsymmetricAsymmetric, key: string, data: string, hashType: CryptoHashHashType): string {.impl: "crypto_signData".} =
  self.impl.signData(key, data, hashType)

proc verifyData(self: CryptoAsymmetricAsymmetric, key: string, signature: string, data: string, hashType: CryptoHashHashType): bool {.impl: "crypto_verifyData".} =
  self.impl.verifyData(key, signature, data, hashType)

proc canSign(self: CryptoAsymmetricAsymmetric): bool {.impl: "crypto_canSign".} =
  uint32(self.system) < 7

proc canEncrypt(self: CryptoAsymmetricAsymmetric): bool {.impl: "crypto_canEncrypt".} =
  if uint32(self.system) < 7:
    return ((7'u32 shr uint32(self.system)) and 1) != 0
  false

proc canComputeSecret(self: CryptoAsymmetricAsymmetric): bool {.impl: "crypto_canComputeSecret".} =
  if uint32(self.system) < 7:
    return ((0x78'u32 shr uint32(self.system)) and 1) != 0
  false

proc destruct(self: CryptoAsymmetricAsymmetric) {.impl: "crypto_destruct".} =
  if self.impl != nil:
    self.impl.destruct()
  self.impl = nil

proc construct(self: CryptoAsymmetricOpenSSLInterface, system: CryptoAsymmetricSystem) {.impl: "crypto_constructV2".} =
  self.system = system
  case int32(system)
  of 0:
    self.kind = 0
    self.keyBits = 0x400
    self.exponent = 0x10001
  of 1:
    self.kind = 0
    self.keyBits = 0x800
    self.exponent = 0x10001
  of 2:
    self.kind = 0
    self.keyBits = 0x1000
    self.exponent = 0x10001
  of 3, 4, 5, 6:
    self.kind = 1
  else:
    discard

proc rsaCrypt(self: CryptoAsymmetricOpenSSLInterface, key: string, data: string, padding: CryptoAsymmetricPadding, decrypt: bool): string =
  if self.kind != 0:
    return ""
  var keyPtr = cast[pointer](cstring(key))
  let pkey = if decrypt: opensslD2iAutoPrivateKey(nil, keyPtr, int32(key.len)) else: opensslD2iPubkey(nil, keyPtr, int32(key.len))
  if pkey == nil:
    return ""
  let ctx = opensslEvpPkeyCtxNew(pkey, nil)
  if ctx == nil:
    opensslEvpPkeyFree(pkey)
    return ""
  let initRes = if decrypt: opensslEvpPkeyDecryptInit(ctx) else: opensslEvpPkeyEncryptInit(ctx)
  if initRes < 1:
    opensslEvpPkeyCtxFree(ctx)
    opensslEvpPkeyFree(pkey)
    return ""
  var rsaPadding = 1'i32
  if int32(padding) != 0:
    if int32(padding) != 1:
      opensslEvpPkeyCtxFree(ctx)
      opensslEvpPkeyFree(pkey)
      return ""
    rsaPadding = 4
  if opensslEvpPkeyCtxCtrl(ctx, 6, -1, 0x1001, rsaPadding, nil) < 1:
    opensslEvpPkeyCtxFree(ctx)
    opensslEvpPkeyFree(pkey)
    return ""
  let input = cast[pointer](cstring(data))
  var outLen = 0'u32
  let sizeRes = if decrypt: opensslEvpPkeyDecrypt(ctx, nil, outLen, input, uint32(data.len)) else: opensslEvpPkeyEncrypt(ctx, nil, outLen, input, uint32(data.len))
  if sizeRes < 1:
    opensslEvpPkeyCtxFree(ctx)
    opensslEvpPkeyFree(pkey)
    return ""
  var output = newString(int(outLen))
  let outPtr = cast[pointer](cstring(output))
  let res = if decrypt: opensslEvpPkeyDecrypt(ctx, outPtr, outLen, input, uint32(data.len)) else: opensslEvpPkeyEncrypt(ctx, outPtr, outLen, input, uint32(data.len))
  opensslEvpPkeyCtxFree(ctx)
  opensslEvpPkeyFree(pkey)
  if res < 1:
    return ""

  output

proc decryptData(self: CryptoAsymmetricOpenSSLInterface, key: string, data: string, padding: CryptoAsymmetricPadding): string {.impl: "crypto_decryptDataV2".} =
  self.rsaCrypt(key, data, padding, true)

proc encryptData(self: CryptoAsymmetricOpenSSLInterface, key: string, data: string, padding: CryptoAsymmetricPadding): string {.impl: "crypto_encryptDataV2".} =
  self.rsaCrypt(key, data, padding, false)

proc generateKeyPair(self: CryptoAsymmetricOpenSSLInterface, privateKey: var string, publicKey: var string): bool {.impl: "crypto_generateKeyPairV2".} =
  var p: pointer = nil
  if self.kind == 1:
    var params: pointer = nil
    let ctx = opensslEvpPkeyCtxNewId(0x198, nil)
    if ctx == nil:
      return false
    if opensslEvpPkeyParamgenInit(ctx) > 0:
      var nid = 0'i32
      if uint32(int32(self.system)) - 3'u32 < 4'u32:
        nid = CryptoAsymmetric.ecCurveNids[int(self.system)]
      if opensslEvpPkeyCtxCtrl(ctx, 0x198, 6, 0x1001, nid, nil) > 0 and opensslEvpPkeyParamgen(ctx, params) > 0:
        var key: pointer = nil
        let ctx2 = opensslEvpPkeyCtxNew(params, nil)
        if ctx2 != nil:
          if opensslEvpPkeyKeygenInit(ctx2) > 0 and opensslEvpPkeyKeygen(ctx2, key) > 0:
            let eckey = opensslEvpPkeyGet1EcKey(key)
            opensslEcKeySetAsn1Flag(eckey, 1)
            var n = opensslI2dEcPubkey(eckey, nil)
            publicKey.setLen(int(n))
            p = cast[pointer](cstring(publicKey))
            discard opensslI2dEcPubkey(eckey, addr p)
            opensslEcKeyFree(eckey)
            n = opensslI2dPrivateKey(key, nil)
            privateKey.setLen(int(n))
            p = cast[pointer](cstring(privateKey))
            discard opensslI2dPrivateKey(key, addr p)
            opensslEvpPkeyFree(key)
            opensslEvpPkeyCtxFree(ctx2)
            opensslEvpPkeyFree(params)
            opensslEvpPkeyCtxFree(ctx)
            return true
          opensslEvpPkeyCtxFree(ctx2)
        opensslEvpPkeyFree(params)
    opensslEvpPkeyCtxFree(ctx)
    return false
  if self.kind != 0:
    return false
  var pkey: pointer = nil
  let ctx = opensslEvpPkeyCtxNewId(6, nil)
  if ctx == nil:
    return false
  if opensslEvpPkeyKeygenInit(ctx) > 0 and opensslEvpPkeyCtxCtrl(ctx, 6, 4, 0x1003, self.keyBits, nil) > 0 and opensslEvpPkeyKeygen(ctx, pkey) > 0:
    var n = opensslI2dPubkey(pkey, nil)
    publicKey.setLen(int(n))
    p = cast[pointer](cstring(publicKey))
    discard opensslI2dPubkey(pkey, addr p)
    n = opensslI2dPrivateKey(pkey, nil)
    privateKey.setLen(int(n))
    p = cast[pointer](cstring(privateKey))
    discard opensslI2dPrivateKey(pkey, addr p)
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyCtxFree(ctx)
    return true
  opensslEvpPkeyCtxFree(ctx)
  false

proc computeSharedSecret(self: CryptoAsymmetricOpenSSLInterface, privateKey: string, peerPublicKey: string): string {.impl: "crypto_computeSharedSecretV2".} =
  if self.kind != 1:
    return ""
  var keyPtr = cast[pointer](cstring(privateKey))
  let pkey = opensslD2iAutoPrivateKey(nil, keyPtr, int32(privateKey.len))
  if pkey == nil:
    return ""
  keyPtr = cast[pointer](cstring(peerPublicKey))
  let peer = opensslD2iPubkey(nil, keyPtr, int32(peerPublicKey.len))
  if peer == nil:
    opensslEvpPkeyFree(pkey)
    return ""
  let ctx = opensslEvpPkeyCtxNew(pkey, nil)
  if ctx == nil:
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyFree(peer)
    return ""
  var secretLen = 0'u32
  if opensslEvpPkeyDeriveInit(ctx) < 1 or opensslEvpPkeyDeriveSetPeer(ctx, peer) < 1 or opensslEvpPkeyDerive(ctx, nil, secretLen) < 1 or secretLen == 0:
    opensslEvpPkeyCtxFree(ctx)
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyFree(peer)
    return ""
  var secret = newString(int(secretLen))
  let res = opensslEvpPkeyDerive(ctx, cast[pointer](cstring(secret)), secretLen)
  opensslEvpPkeyCtxFree(ctx)
  opensslEvpPkeyFree(pkey)
  opensslEvpPkeyFree(peer)
  if res > 0:

    return secret
  ""

proc digestOf(hashType: CryptoHashHashType): pointer =
  case int32(hashType)
  of 0: opensslEvpMd5()
  of 1: opensslEvpSha1()
  of 2: opensslEvpSha256()
  of 3: opensslEvpSha384()
  of 4: opensslEvpSha512()
  else: nil

proc signData(self: CryptoAsymmetricOpenSSLInterface, key: string, data: string, hashType: CryptoHashHashType): string {.impl: "crypto_signDataV2".} =
  var keyPtr = cast[pointer](cstring(key))
  let pkey = opensslD2iAutoPrivateKey(nil, keyPtr, int32(key.len))
  if pkey == nil:
    return ""
  let ctx = opensslEvpPkeyCtxNew(pkey, nil)
  if ctx == nil:
    opensslEvpPkeyFree(pkey)
    return ""
  if opensslEvpPkeySignInit(ctx) < 1:
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyCtxFree(ctx)
    return ""
  if self.kind == 0:
    if opensslEvpPkeyCtxCtrl(ctx, 6, -1, 0x1001, 1, nil) < 1:
      opensslEvpPkeyFree(pkey)
      opensslEvpPkeyCtxFree(ctx)
      return ""
    if opensslEvpPkeyCtxCtrl(ctx, -1, 0xf8, 1, 0, digestOf(hashType)) < 1:
      opensslEvpPkeyFree(pkey)
      opensslEvpPkeyCtxFree(ctx)
      return ""
  let digest = CryptoHash.hash(hashType, data)
  let digestPtr = cast[pointer](cstring(digest))
  var sigLen = 0'u32
  if opensslEvpPkeySign(ctx, nil, sigLen, digestPtr, uint32(digest.len)) < 1:
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyCtxFree(ctx)
    return ""
  var sig = newString(int(sigLen))
  if opensslEvpPkeySign(ctx, cast[pointer](cstring(sig)), sigLen, digestPtr, uint32(digest.len)) < 1:
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyCtxFree(ctx)
    return ""
  sig.setLen(int(sigLen))
  opensslEvpPkeyFree(pkey)
  opensslEvpPkeyCtxFree(ctx)
  sig

proc verifyData(self: CryptoAsymmetricOpenSSLInterface, key: string, signature: string, data: string, hashType: CryptoHashHashType): bool {.impl: "crypto_verifyDataV2".} =
  var keyPtr = cast[pointer](cstring(key))
  var pkey: pointer = nil
  if self.kind == 1:
    pkey = opensslEvpPkeyNew()
    if pkey == nil:
      return false
    let eckey = opensslD2iEcPubkey(nil, keyPtr, int32(key.len))
    if eckey == nil:
      return false
    if opensslEvpPkeyAssign(pkey, 0x198, eckey) == 0:
      opensslEcKeyFree(eckey)
  else:
    pkey = opensslD2iPubkey(nil, keyPtr, int32(key.len))
    if pkey == nil:
      return false
  let ctx = opensslEvpPkeyCtxNew(pkey, nil)
  if ctx == nil:
    opensslEvpPkeyFree(pkey)
    return false
  if opensslEvpPkeyVerifyInit(ctx) < 1:
    opensslEvpPkeyFree(pkey)
    opensslEvpPkeyCtxFree(ctx)
    return false
  if self.kind == 0:
    if opensslEvpPkeyCtxCtrl(ctx, 6, -1, 0x1001, 1, nil) < 1:
      opensslEvpPkeyFree(pkey)
      opensslEvpPkeyCtxFree(ctx)
      return false
    if opensslEvpPkeyCtxCtrl(ctx, -1, 0xf8, 1, 0, digestOf(hashType)) < 1:
      opensslEvpPkeyFree(pkey)
      opensslEvpPkeyCtxFree(ctx)
      return false
  let digest = CryptoHash.hash(hashType, data)
  let res = opensslEvpPkeyVerify(ctx, cast[pointer](cstring(signature)), uint32(signature.len), cast[pointer](cstring(digest)), uint32(digest.len))
  opensslEvpPkeyFree(pkey)
  opensslEvpPkeyCtxFree(ctx)
  res == 1

proc destruct(self: CryptoAsymmetricOpenSSLInterface) {.impl: "crypto_destructV2".} =
  discard

proc init(T: typedesc[Crypto]) {.impl: "crypto_init".} =
  if not Crypto.initialized:
    opensslAddAllAlgorithmsNoconf()
    opensslAddAllDigests()
    opensslErrLoadEvpStrings()
    opensslErrLoadCryptoStrings()
    opensslErrLoadPKCS7Strings()
    Crypto.initialized = true

proc destroy(T: typedesc[Crypto]) {.impl: "crypto_destroy".} =
  opensslEvpCleanup()
  Crypto.initialized = false

proc makeHashImpl(hashType: CryptoHashHashType): CryptoHashIHash =
  if uint32(hashType) - 1'u32 < 4'u32:
    return newCryptoHashOpenSSLHashInterface(hashType)
  if uint32(hashType) == 0:
    let md5 = CryptoHashMd5()
    md5.init()
    return md5
  nil

proc construct(self: CryptoHashHash, hashType: CryptoHashHashType) {.impl: "crypto_constructV3".} =
  self.impl = nil
  self.version = 0
  Crypto.init()
  if uint32(hashType) - 2'u32 > 2'u32:
    if uint32(hashType) != 1:
      if uint32(hashType) != 0:
        return
      let md5 = CryptoHashMd5()
      md5.init()
      self.impl = md5
      self.version = 3
      return
    self.version = 5
  self.impl = newCryptoHashOpenSSLHashInterface(hashType)

proc destruct(self: CryptoHashHash) {.impl: "crypto_destructV3".} =
  if self.impl != nil:
    self.impl.destruct()
  self.impl = nil

proc reset(self: CryptoHashHash) {.impl: "crypto_reset".} =
  self.impl.reset()

proc update(self: CryptoHashHash, data: pointer, size: uint32) {.impl: "crypto_update".} =
  self.impl.update(data, size)

proc final(self: CryptoHashHash, output: ptr uint8) {.impl: "crypto_final".} =
  self.impl.final(output)

proc final(self: CryptoHashHash): string {.impl: "crypto_finalV2".} =
  result = newString(int(self.resultSize()))
  self.final(cast[ptr uint8](cstring(result)))

proc resultSize(self: CryptoHashHash): int32 {.impl: "crypto_resultSize".} =
  self.impl.resultSize()

proc uuidFromDigest(version: int32, digest: seq[uint64]): MceUUID =
  let hi = uint64(int64(cast[int32](cast[uint32](version) shl 12))) or (digest[0] and 0xffffffffffff0fff'u64)
  let lo = digest[1] and 0x3fffffffffffffff'u64
  MceUUID(hi: hi, lo: lo or 0x8000000000000000'u64)

proc getUUID(self: CryptoHashHash): MceUUID {.impl: "crypto_getUUID".} =
  var digest = newSeq[uint64](int(self.resultSize() shr 3))
  self.final(cast[ptr uint8](addr digest[0]))
  uuidFromDigest(self.version, digest)

proc generateUUID(T: typedesc[CryptoHash], data: pointer, size: uint32, hashType: CryptoHashHashType): MceUUID {.impl: "crypto_generateUUID".} =
  var version = 0'i32
  var impl: CryptoHashIHash = nil
  Crypto.init()
  if uint32(hashType) - 2'u32 > 2'u32:
    if uint32(hashType) != 1:
      if uint32(hashType) == 0:
        let md5 = CryptoHashMd5()
        md5.init()
        version = 3
        impl = md5
    else:
      version = 5
      impl = newCryptoHashOpenSSLHashInterface(hashType)
  else:
    impl = newCryptoHashOpenSSLHashInterface(hashType)
  impl.update(data, size)
  var digest = newSeq[uint64](int(impl.resultSize() shr 3))
  impl.final(cast[ptr uint8](addr digest[0]))
  uuidFromDigest(version, digest)

proc hash(T: typedesc[CryptoHash], hashType: CryptoHashHashType, data: pointer, size: uint32): string {.impl: "crypto_hash".} =
  Crypto.init()
  let impl = makeHashImpl(hashType)
  impl.update(data, size)
  result = newString(int(impl.resultSize()))
  impl.final(cast[ptr uint8](cstring(result)))

proc hash(T: typedesc[CryptoHash], hashType: CryptoHashHashType, data: string): string {.impl: "crypto_hashV2".} =
  CryptoHash.hash(hashType, cast[pointer](cstring(data)), uint32(data.len))

proc construct(self: var CryptoHashHMAC, hashType: CryptoHashHashType, key: string, a2: int32) {.impl: "crypto_constructV4".} =
  self.impl = nil
  self.key = key
  self.size = a2
  Crypto.init()
  if uint32(hashType) - 1'u32 >= 4'u32 and uint32(hashType) != 0:
    return
  self.impl = makeHashImpl(hashType)
  if a2 < 0 or self.impl.resultSize() < a2:
    self.size = self.impl.resultSize()

proc destruct(self: var CryptoHashHMAC) {.impl: "crypto_destructV4".} =
  self.key = ""
  self.impl = nil

proc sign(self: var CryptoHashHMAC, data: string, a1: uint64): string {.impl: "crypto_sign".} =
  var counter = a1
  self.impl.reset()
  self.impl.update(cast[pointer](addr counter), 8)
  self.impl.update(cast[pointer](cstring(data)), uint32(data.len))
  self.impl.update(cast[pointer](cstring(self.key)), uint32(self.key.len))
  var digest = newString(int(self.impl.resultSize()))
  self.impl.final(cast[ptr uint8](cstring(digest)))
  digest[0 ..< min(digest.len, int(self.size))]

proc final(self: var CryptoHashHMAC): string {.impl: "crypto_finalV3".} =
  var digest = newString(int(self.impl.resultSize()))
  self.impl.final(cast[ptr uint8](cstring(digest)))
  digest[0 ..< min(digest.len, int(self.size))]

proc resultSize(self: CryptoHashHMAC): int32 {.impl: "crypto_resultSizeV2".} =
  self.size

const md5K = [
  0xd76aa478'u32, 0xe8c7b756'u32, 0x242070db'u32, 0xc1bdceee'u32, 0xf57c0faf'u32, 0x4787c62a'u32,
  0xa8304613'u32, 0xfd469501'u32, 0x698098d8'u32, 0x8b44f7af'u32, 0xffff5bb1'u32, 0x895cd7be'u32,
  0x6b901122'u32, 0xfd987193'u32, 0xa679438e'u32, 0x49b40821'u32, 0xf61e2562'u32, 0xc040b340'u32,
  0x265e5a51'u32, 0xe9b6c7aa'u32, 0xd62f105d'u32, 0x02441453'u32, 0xd8a1e681'u32, 0xe7d3fbc8'u32,
  0x21e1cde6'u32, 0xc33707d6'u32, 0xf4d50d87'u32, 0x455a14ed'u32, 0xa9e3e905'u32, 0xfcefa3f8'u32,
  0x676f02d9'u32, 0x8d2a4c8a'u32, 0xfffa3942'u32, 0x8771f681'u32, 0x6d9d6122'u32, 0xfde5380c'u32,
  0xa4beea44'u32, 0x4bdecfa9'u32, 0xf6bb4b60'u32, 0xbebfbc70'u32, 0x289b7ec6'u32, 0xeaa127fa'u32,
  0xd4ef3085'u32, 0x04881d05'u32, 0xd9d4d039'u32, 0xe6db99e5'u32, 0x1fa27cf8'u32, 0xc4ac5665'u32,
  0xf4292244'u32, 0x432aff97'u32, 0xab9423a7'u32, 0xfc93a039'u32, 0x655b59c3'u32, 0x8f0ccc92'u32,
  0xffeff47d'u32, 0x85845dd1'u32, 0x6fa87e4f'u32, 0xfe2ce6e0'u32, 0xa3014314'u32, 0x4e0811a1'u32,
  0xf7537e82'u32, 0xbd3af235'u32, 0x2ad7d2bb'u32, 0xeb86d391'u32]

const md5S = [7'u32, 12, 17, 22, 5, 9, 14, 20, 4, 11, 16, 23, 6, 10, 15, 21]

proc rol32(x: uint32, n: uint32): uint32 =
  (x shl n) or (x shr (32'u32 - n))

proc body(self: CryptoHashMd5, data: pointer, size: uint32): pointer {.impl: "crypto_body".} =
  var a = self.a
  var b = self.b
  var c = self.c
  var d = self.d
  var p = cast[uint](data)
  var left = size
  while true:
    let aa = a
    let bb = b
    let cc = c
    let dd = d
    var w: array[16, uint32]
    copyMem(addr w[0], cast[pointer](p), 64)
    for i in 0 ..< 64:
      var f: uint32
      var g: int
      if i < 16:
        f = d xor (b and (c xor d))
        g = i
      elif i < 32:
        f = c xor (d and (b xor c))
        g = (5 * i + 1) and 15
      elif i < 48:
        f = b xor c xor d
        g = (3 * i + 5) and 15
      else:
        f = c xor (b or (not d))
        g = (7 * i) and 15
      let t = a + f + md5K[i] + w[g]
      a = d
      d = c
      c = b
      b = b + rol32(t, md5S[(i shr 4) * 4 + (i and 3)])
    a = a + aa
    b = b + bb
    c = c + cc
    d = d + dd
    p += 64
    left = left - 64
    if left == 0:
      break
  self.a = a
  self.b = b
  self.c = c
  self.d = d
  cast[pointer](p)

proc reset(self: CryptoHashMd5) {.impl: "crypto_resetV2".} =
  self.a = 0x67452301'u32
  self.b = 0xefcdab89'u32
  self.c = 0x98badcfe'u32
  self.d = 0x10325476'u32
  self.lo = 0
  self.hi = 0

proc init(self: CryptoHashMd5) {.impl: "crypto_initV2".} =
  self.a = 0x67452301'u32
  self.b = 0xefcdab89'u32
  self.c = 0x98badcfe'u32
  self.d = 0x10325476'u32
  self.lo = 0
  self.hi = 0

proc resultSize(self: CryptoHashMd5): int32 {.impl: "crypto_resultSizeV3".} =
  0x10

proc update(self: CryptoHashMd5, data: pointer, size: uint32) {.impl: "crypto_updateV2".} =
  var size = size
  var p = cast[uint](data)
  let saved = self.lo
  self.lo = (saved + size) and 0x1fffffff'u32
  if self.lo < saved:
    self.hi = self.hi + 1
  self.hi = self.hi + (size shr 29)
  let used = saved and 0x3f'u32
  if used != 0:
    let avail = 0x40'u32 - used
    if size < avail:
      copyMem(addr self.buffer[int(used)], cast[pointer](p), int(size))
      return
    copyMem(addr self.buffer[int(used)], cast[pointer](p), int(avail))
    p += uint(avail)
    size -= avail
    discard self.body(addr self.buffer[0], 0x40)
  if size > 0x3f:
    p = cast[uint](self.body(cast[pointer](p), size and 0xffffffc0'u32))
    size = size and 0x3f
  copyMem(addr self.buffer[0], cast[pointer](p), int(size))

proc final(self: CryptoHashMd5, output: ptr uint8) {.impl: "crypto_finalV4".} =
  let used = self.lo and 0x3f'u32
  self.buffer[int(used)] = 0x80
  var pos = int(used) + 1
  let avail = used xor 0x3f'u32
  var padLen: int
  if avail < 8:
    zeroMem(cast[pointer](cast[uint](addr self.buffer[0]) + uint(used) + 1), int(avail))
    discard self.body(addr self.buffer[0], 0x40)
    padLen = 0x38
    pos = 0
  else:
    padLen = int(avail) - 8
  zeroMem(addr self.buffer[pos], padLen)
  let lo = self.lo
  self.lo = lo * 8
  self.buffer[0x38] = uint8((lo * 8) and 0xff)
  self.buffer[0x39] = uint8((lo shr 5) and 0xff)
  self.buffer[0x3a] = uint8((lo shr 13) and 0xff)
  self.buffer[0x3b] = uint8((lo shr 21) and 0xff)
  let hi = self.hi
  self.buffer[0x3c] = uint8(hi and 0xff)
  self.buffer[0x3d] = uint8((hi shr 8) and 0xff)
  self.buffer[0x3e] = uint8((hi shr 16) and 0xff)
  self.buffer[0x3f] = uint8((hi shr 24) and 0xff)
  discard self.body(addr self.buffer[0], 0x40)
  let state = [self.a, self.b, self.c, self.d]
  for i in 0 ..< 4:
    for j in 0 ..< 4:
      cast[ptr uint8](cast[uint](output) + uint(i * 4 + j))[] = uint8((state[i] shr uint32(j * 8)) and 0xff)

proc destruct(self: CryptoHashIHash) {.impl: "crypto_destructV5".} =
  discard

proc destruct(self: CryptoHashMd5) {.impl: "crypto_destructV6".} =
  discard

proc digestNid(hashType: CryptoHashHashType): int32 =
  case int32(hashType)
  of 1: 0x40
  of 2: 0x2a0
  of 3: 0x2a1
  of 4: 0x2a2
  else: 4

proc construct(self: CryptoHashOpenSSLHashInterface, hashType: CryptoHashHashType) {.impl: "crypto_constructV5".} =
  self.hashType = hashType
  self.ctx = nil
  let md = opensslEvpGetDigestbyname(opensslObjNid2sn(digestNid(hashType)))
  self.ctx = opensslEvpMdCtxCreate()
  discard opensslEvpDigestInitEx(self.ctx, md, nil)

proc destruct(self: CryptoHashOpenSSLHashInterface) {.impl: "crypto_destructV7".} =
  if self.ctx != nil:
    opensslEvpMdCtxDestroy(self.ctx)

proc reset(self: CryptoHashOpenSSLHashInterface) {.impl: "crypto_resetV3".} =
  let md = opensslEvpGetDigestbyname(opensslObjNid2sn(digestNid(self.hashType)))
  discard opensslEvpDigestInitEx(self.ctx, md, nil)

proc update(self: CryptoHashOpenSSLHashInterface, data: pointer, size: uint32) {.impl: "crypto_updateV3".} =
  discard opensslEvpDigestUpdate(self.ctx, data, size)

proc resultSize(self: CryptoHashOpenSSLHashInterface): int32 {.impl: "crypto_resultSizeV4".} =
  opensslEvpMdSize(opensslEvpMdCtxMd(self.ctx))

proc final(self: CryptoHashOpenSSLHashInterface, output: ptr uint8) {.impl: "crypto_finalV5".} =
  var written = 0'u32
  discard opensslEvpDigestFinalEx(self.ctx, cast[pointer](output), written)

proc construct(self: CryptoPkcs7Pkcs7Verifier) {.impl: "crypto_constructV6".} =
  self.impl = nil
  Crypto.init()
  self.impl = newCryptoPkcs7OpenSSLpkcs7Interface()

proc verifyAndReadPKCS7Data(self: CryptoPkcs7Pkcs7Verifier, data: string): seq[uint8] {.impl: "crypto_verifyAndReadPKCS7Data".} =
  self.impl.verifyAndReadPKCS7Data(data)

proc destruct(self: CryptoPkcs7Pkcs7Verifier) {.impl: "crypto_destructV8".} =
  if self.impl != nil:
    self.impl.destruct()
  self.impl = nil

proc construct(self: var CryptoRandomRandom) {.impl: "crypto_constructV7".} =
  discard

proc destruct(self: var CryptoRandomRandom) {.impl: "crypto_destructV9".} =
  discard

proc randomFill(buffer: pointer, count: uint32) =
  let base = cast[uint](buffer)
  var left = count
  while left > 3:
    let w = randomDeviceNext()
    cast[ptr uint8](base + uint(left) - 1)[] = uint8(w shr 24)
    cast[ptr uint8](base + uint(left) - 2)[] = uint8((w shr 16) and 0xff)
    cast[ptr uint8](base + uint(left) - 3)[] = uint8((w shr 8) and 0xff)
    cast[ptr uint8](base + uint(left) - 4)[] = uint8(w and 0xff)
    left -= 4
  if left != 0:
    let w = randomDeviceNext()
    var shift = left * 8
    while left != 0:

      cast[ptr uint8](base + uint(left) - 1)[] = uint8((w shr (shift and 0x1f)) and 0xff)
      shift -= 8
      left -= 1

proc getBytes(self: var CryptoRandomRandom, count: uint32): string {.impl: "crypto_getBytes".} =
  result = newString(int(count))
  randomFill(cast[pointer](cstring(result)), count)

proc fillData(self: var CryptoRandomRandom, data: ptr char, size: uint32) {.impl: "crypto_fillData".} =
  randomFill(cast[pointer](data), size)

proc fillType(self: var CryptoRandomRandom, data: pointer, size: uint32) {.impl: "crypto_fillType".} =
  randomFill(data, size)

proc generateUUID(T: typedesc[CryptoRandom]): MceUUID {.impl: "crypto_generateUUIDV2".} =
  let r1 = randomDeviceNext()
  let r2 = randomDeviceNext()
  let r3 = randomDeviceNext()
  let r4 = randomDeviceNext()
  let w0 = (r4 and 0xffff0fff'u32) or 0x4000'u32
  let w1 = (r3 and 0xffffffff'u32) or 0'u32
  let w2 = (r2 and 0xffffffff'u32) or 0'u32
  let w3 = (r1 and 0x3fffffff'u32) or 0x80000000'u32
  MceUUID(hi: uint64(w0) or (uint64(w1) shl 32), lo: uint64(w2) or (uint64(w3) shl 32))

proc construct(self: CryptoSymmetricSymmetric, system: CryptoSymmetricSystem, mode: CryptoSymmetricOperationMode) {.impl: "crypto_constructV8".} =
  self.impl = nil
  Crypto.init()
  self.impl = newCryptoSymmetricOpenSSLSymmetricInterface(system, mode)

proc init(self: CryptoSymmetricSymmetric, key: string, iv: string) {.impl: "crypto_initV3".} =
  self.impl.init(key, iv)

proc encrypt(self: CryptoSymmetricSymmetric, data: string): string {.impl: "crypto_encrypt".} =
  self.impl.encrypt(data)

proc decrypt(self: CryptoSymmetricSymmetric, data: string): string {.impl: "crypto_decrypt".} =
  self.impl.decrypt(data)

proc getBlockSize(self: CryptoSymmetricSymmetric): int32 {.impl: "crypto_getBlockSize".} =
  self.impl.getBlockSize()

proc getKeySize(self: CryptoSymmetricSymmetric): int32 {.impl: "crypto_getKeySize".} =
  self.impl.getKeySize()

proc destruct(self: CryptoSymmetricSymmetric) {.impl: "crypto_destructV10".} =
  if self.impl != nil:
    self.impl.destruct()
  self.impl = nil

proc construct(self: CryptoPkcs7OpenSSLpkcs7Interface) {.impl: "crypto_constructV9".} =
  discard

proc destruct(self: CryptoPkcs7OpenSSLpkcs7Interface) {.impl: "crypto_destructV11".} =
  discard

proc verifyAndReadPKCS7Data(self: CryptoPkcs7OpenSSLpkcs7Interface, data: string): seq[uint8] {.impl: "crypto_verifyAndReadPKCS7DataV2".} =
  var text = data
  var kept = 0
  for i in 0 ..< text.len:
    if text[i] != '\r':
      text[kept] = text[i]
      inc kept
  text.setLen(kept)

  let bio = opensslBioNew(opensslBioSMem())
  discard opensslBioPuts(bio, cstring(text))
  var err = opensslErrGetError()
  if err == 0:
    let p7 = opensslPemReadBioPKCS7(bio, nil, nil, nil)
    err = opensslErrGetError()
    if err == 0:
      let verified = opensslPKCS7Verify(p7, nil, nil, nil, nil, 0x20)
      err = opensslErrGetError()
      if err != 0:
        discard opensslErrErrorString(err, nil)
        return
      if verified != 1:
        return
      var size = 0'i32
      var content: pointer = nil
      if opensslObjObj2nid(opensslPkcs7Type(p7)) == 0x16:
        opensslPkcs7Content(p7, false, size, content)
      elif opensslObjObj2nid(opensslPkcs7Type(p7)) == 0x18:

        opensslPkcs7Content(p7, true, size, content)
      else:
        raiseAssert("operator new(0xffffffff)")
      if size == 0:
        return
      result = newSeq[uint8](int(size))
      copyMem(addr result[0], content, int(size))
      return
  discard opensslErrErrorString(err, nil)

proc construct(self: CryptoSymmetricOpenSSLSymmetricInterface, system: CryptoSymmetricSystem, mode: CryptoSymmetricOperationMode) {.impl: "crypto_constructV10".} =
  self.system = system
  self.mode = mode
  self.padded = false
  self.encryptCtx = nil
  self.decryptCtx = nil

proc destruct(self: CryptoSymmetricOpenSSLSymmetricInterface) {.impl: "crypto_destructV12".} =
  opensslEvpCipherCtxFree(self.encryptCtx)
  opensslEvpCipherCtxFree(self.decryptCtx)

proc init(self: CryptoSymmetricOpenSSLSymmetricInterface, key: string, iv: string) {.impl: "crypto_initV4".} =
  self.encryptCtx = opensslEvpCipherCtxNew()
  self.decryptCtx = opensslEvpCipherCtxNew()
  var cipher: pointer = nil
  if int32(self.system) == 1:
    case int32(self.mode)
    of 0:
      cipher = opensslEvpAes256Ecb()
      self.padded = true
    of 1:
      cipher = opensslEvpAes256Cbc()
      self.padded = true
    of 2: cipher = opensslEvpAes256Cfb8()
    of 3: cipher = opensslEvpAes256Ofb()
    else: discard
  elif int32(self.system) == 0:
    case int32(self.mode)
    of 0:
      cipher = opensslEvpAes128Ecb()
      self.padded = true
    of 1:
      cipher = opensslEvpAes128Cbc()
      self.padded = true
    of 2: cipher = opensslEvpAes128Cfb8()
    of 3: cipher = opensslEvpAes128Ofb()
    else: discard
  let keyPtr = cast[pointer](cstring(key))
  let ivPtr = cast[pointer](cstring(iv))
  if opensslEvpEncryptInitEx(self.encryptCtx, cipher, nil, keyPtr, ivPtr) > 0:
    discard opensslEvpDecryptInitEx(self.decryptCtx, cipher, nil, keyPtr, ivPtr)

proc cipherBufferSize(self: CryptoSymmetricOpenSSLSymmetricInterface, inputLen: uint32): uint32 =
  if not self.padded:
    return inputLen
  var padded = uint32(self.getBlockSize()) + inputLen
  let blockSize = uint32(self.getBlockSize())
  if padded mod blockSize != 0:
    padded = (padded - padded mod blockSize) + uint32(self.getBlockSize())
  padded

proc encrypt(self: CryptoSymmetricOpenSSLSymmetricInterface, data: string): string {.impl: "crypto_encryptV2".} =
  var output = newString(int(self.cipherBufferSize(uint32(data.len))))
  let outPtr = cast[pointer](cstring(output))
  var outLen = 0'i32
  if not self.padded or data.len != 0:
    if opensslEvpEncryptUpdate(self.encryptCtx, outPtr, outLen, cast[pointer](cstring(data)), int32(data.len)) <= 0:
      return ""
  else:

    if opensslEvpEncryptFinal(self.decryptCtx, outPtr, outLen) <= 0:
      return ""
  output.setLen(int(outLen))
  output

proc decrypt(self: CryptoSymmetricOpenSSLSymmetricInterface, data: string): string {.impl: "crypto_decryptV2".} =
  var output = newString(int(self.cipherBufferSize(uint32(data.len))))
  let outPtr = cast[pointer](cstring(output))
  var outLen = 0'i32
  if not self.padded or data.len != 0:
    if opensslEvpDecryptUpdate(self.decryptCtx, outPtr, outLen, cast[pointer](cstring(data)), int32(data.len)) <= 0:
      return ""
  else:
    if opensslEvpDecryptFinal(self.decryptCtx, outPtr, outLen) <= 0:
      return ""
  output.setLen(int(outLen))
  output

proc getKeySize(self: CryptoSymmetricOpenSSLSymmetricInterface): int32 {.impl: "crypto_getKeySizeV2".} =
  if int32(self.system) == 0:
    return 0x10
  int32(ord(int32(self.system) == 1)) shl 5

proc getBlockSize(self: CryptoSymmetricOpenSSLSymmetricInterface): int32 {.impl: "crypto_getBlockSizeV2".} =
  if uint32(self.system) > 1: 0'i32 else: 0x10'i32
