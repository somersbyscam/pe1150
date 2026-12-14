import api
when defined(windows):
  import win/winbase

  const nbOpenssl {.strdefine.} = ""

  when nbOpenssl.len == 0:
    {.error: "pass -d:nbOpenssl=<directory of a static openssl for mingw64>".}

  {.passL: "\"" & nbOpenssl & "/lib/libcrypto.a\" -lssp -lws2_32 -lcrypt32 -lbcrypt -luser32 -ladvapi32 -lgdi32".}

when defined(linux) and not defined(android):
  {.passL: "-lcrypto".}

proc OPENSSL_init_crypto(options: uint64, settings: pointer): cint {.importc, cdecl.}
proc d2i_AutoPrivateKey(a: pointer, pp: ptr pointer, length: clong): pointer {.importc, cdecl.}
proc d2i_PUBKEY(a: pointer, pp: ptr pointer, length: clong): pointer {.importc, cdecl.}
proc d2i_EC_PUBKEY(a: pointer, pp: ptr pointer, length: clong): pointer {.importc, cdecl.}
proc i2d_PUBKEY(pkey: pointer, pp: ptr pointer): cint {.importc, cdecl.}
proc i2d_EC_PUBKEY(eckey: pointer, pp: ptr pointer): cint {.importc, cdecl.}
proc i2d_PrivateKey(pkey: pointer, pp: ptr pointer): cint {.importc, cdecl.}
proc EVP_PKEY_new(): pointer {.importc, cdecl.}
proc EVP_PKEY_free(pkey: pointer) {.importc, cdecl.}
proc EVP_PKEY_assign(pkey: pointer, keyType: cint, key: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_get1_EC_KEY(pkey: pointer): pointer {.importc, cdecl.}
proc EC_KEY_set_asn1_flag(eckey: pointer, flag: cint) {.importc, cdecl.}
proc EC_KEY_free(eckey: pointer) {.importc, cdecl.}
proc EVP_PKEY_CTX_new(pkey: pointer, engine: pointer): pointer {.importc, cdecl.}
proc EVP_PKEY_CTX_new_id(id: cint, engine: pointer): pointer {.importc, cdecl.}
proc EVP_PKEY_CTX_free(ctx: pointer) {.importc, cdecl.}
proc EVP_PKEY_CTX_ctrl(ctx: pointer, keyType, opType, cmd, p1: cint, p2: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_encrypt_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_encrypt(ctx: pointer, output: pointer, outLen: ptr csize_t, input: pointer, inLen: csize_t): cint {.importc, cdecl.}
proc EVP_PKEY_decrypt_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_decrypt(ctx: pointer, output: pointer, outLen: ptr csize_t, input: pointer, inLen: csize_t): cint {.importc, cdecl.}
proc EVP_PKEY_paramgen_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_paramgen(ctx: pointer, ppkey: ptr pointer): cint {.importc, cdecl.}
proc EVP_PKEY_keygen_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_keygen(ctx: pointer, ppkey: ptr pointer): cint {.importc, cdecl.}
proc EVP_PKEY_derive_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_derive_set_peer(ctx: pointer, peer: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_derive(ctx: pointer, key: pointer, keyLen: ptr csize_t): cint {.importc, cdecl.}
proc EVP_PKEY_sign_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_sign(ctx: pointer, sig: pointer, sigLen: ptr csize_t, tbs: pointer, tbsLen: csize_t): cint {.importc, cdecl.}
proc EVP_PKEY_verify_init(ctx: pointer): cint {.importc, cdecl.}
proc EVP_PKEY_verify(ctx: pointer, sig: pointer, sigLen: csize_t, tbs: pointer, tbsLen: csize_t): cint {.importc, cdecl.}
proc EVP_md5(): pointer {.importc, cdecl.}
proc EVP_sha1(): pointer {.importc, cdecl.}
proc EVP_sha256(): pointer {.importc, cdecl.}
proc EVP_sha384(): pointer {.importc, cdecl.}
proc EVP_sha512(): pointer {.importc, cdecl.}
proc OBJ_nid2sn(n: cint): cstring {.importc, cdecl.}
proc EVP_get_digestbyname(name: cstring): pointer {.importc, cdecl.}
proc EVP_MD_CTX_new(): pointer {.importc, cdecl.}
proc EVP_MD_CTX_free(ctx: pointer) {.importc, cdecl.}
proc EVP_DigestInit_ex(ctx: pointer, md: pointer, engine: pointer): cint {.importc, cdecl.}
proc EVP_DigestUpdate(ctx: pointer, data: pointer, count: csize_t): cint {.importc, cdecl.}
proc EVP_MD_CTX_get0_md(ctx: pointer): pointer {.importc, cdecl.}
proc EVP_MD_get_size(md: pointer): cint {.importc, cdecl.}
proc EVP_DigestFinal_ex(ctx: pointer, md: pointer, size: ptr cuint): cint {.importc, cdecl.}
proc EVP_CIPHER_CTX_new(): pointer {.importc, cdecl.}
proc EVP_CIPHER_CTX_free(ctx: pointer) {.importc, cdecl.}
proc EVP_aes_128_ecb(): pointer {.importc, cdecl.}
proc EVP_aes_128_cbc(): pointer {.importc, cdecl.}
proc EVP_aes_128_cfb8(): pointer {.importc, cdecl.}
proc EVP_aes_128_ofb(): pointer {.importc, cdecl.}
proc EVP_aes_256_ecb(): pointer {.importc, cdecl.}
proc EVP_aes_256_cbc(): pointer {.importc, cdecl.}
proc EVP_aes_256_cfb8(): pointer {.importc, cdecl.}
proc EVP_aes_256_ofb(): pointer {.importc, cdecl.}
proc EVP_EncryptInit_ex(ctx, cipher, engine, key, iv: pointer): cint {.importc, cdecl.}
proc EVP_DecryptInit_ex(ctx, cipher, engine, key, iv: pointer): cint {.importc, cdecl.}
proc EVP_EncryptUpdate(ctx: pointer, output: pointer, outLen: ptr cint, input: pointer, inLen: cint): cint {.importc, cdecl.}
proc EVP_EncryptFinal(ctx: pointer, output: pointer, outLen: ptr cint): cint {.importc, cdecl.}
proc EVP_DecryptUpdate(ctx: pointer, output: pointer, outLen: ptr cint, input: pointer, inLen: cint): cint {.importc, cdecl.}
proc EVP_DecryptFinal(ctx: pointer, output: pointer, outLen: ptr cint): cint {.importc, cdecl.}
proc BIO_s_mem(): pointer {.importc, cdecl.}
proc BIO_new(bioType: pointer): pointer {.importc, cdecl.}
proc BIO_puts(bio: pointer, text: cstring): cint {.importc, cdecl.}
proc ERR_get_error(): culong {.importc, cdecl.}
proc ERR_error_string(code: culong, buf: cstring): cstring {.importc, cdecl.}
proc PEM_read_bio_PKCS7(bio, x, cb, u: pointer): pointer {.importc, cdecl.}
proc PKCS7_verify(p7, certs, store, indata, output: pointer, flags: cint): cint {.importc, cdecl.}
proc OBJ_obj2nid(obj: pointer): cint {.importc, cdecl.}
proc RAND_bytes(buf: pointer, num: cint): cint {.importc, cdecl.}

template sized(call: untyped, len: var uint32): int32 =
  var n {.inject.} = csize_t(len)
  let code = call
  len = uint32(n)
  code

proc installCryptoHooks*() =
  nbOpensslAddAllAlgorithmsNoconfHook = proc () {.nimcall, raises: [].} = discard OPENSSL_init_crypto(0x8c, nil)
  nbOpensslAddAllDigestsHook = proc () {.nimcall, raises: [].} = discard OPENSSL_init_crypto(0x8, nil)
  nbOpensslErrLoadEvpStringsHook = proc () {.nimcall, raises: [].} = discard OPENSSL_init_crypto(0x2, nil)
  nbOpensslErrLoadCryptoStringsHook = proc () {.nimcall, raises: [].} = discard OPENSSL_init_crypto(0x2, nil)
  nbOpensslErrLoadPKCS7StringsHook = proc () {.nimcall, raises: [].} = discard OPENSSL_init_crypto(0x2, nil)
  nbOpensslEvpCleanupHook = proc () {.nimcall, raises: [].} = discard
  nbOpensslD2iAutoPrivateKeyHook = proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].} = d2i_AutoPrivateKey(a, addr pp, length)
  nbOpensslD2iPubkeyHook = proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].} = d2i_PUBKEY(a, addr pp, length)
  nbOpensslD2iEcPubkeyHook = proc (a: pointer, pp: var pointer, length: int32): pointer {.nimcall, raises: [].} = d2i_EC_PUBKEY(a, addr pp, length)
  nbOpensslI2dPubkeyHook = proc (pkey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].} = i2d_PUBKEY(pkey, pp)
  nbOpensslI2dEcPubkeyHook = proc (eckey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].} = i2d_EC_PUBKEY(eckey, pp)
  nbOpensslI2dPrivateKeyHook = proc (pkey: pointer, pp: ptr pointer): int32 {.nimcall, raises: [].} = i2d_PrivateKey(pkey, pp)
  nbOpensslEvpPkeyNewHook = proc (): pointer {.nimcall, raises: [].} = EVP_PKEY_new()
  nbOpensslEvpPkeyFreeHook = proc (pkey: pointer) {.nimcall, raises: [].} = EVP_PKEY_free(pkey)
  nbOpensslEvpPkeyAssignHook = proc (pkey: pointer, keyType: int32, key: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_assign(pkey, keyType, key)
  nbOpensslEvpPkeyGet1EcKeyHook = proc (pkey: pointer): pointer {.nimcall, raises: [].} = EVP_PKEY_get1_EC_KEY(pkey)
  nbOpensslEcKeySetAsn1FlagHook = proc (eckey: pointer, flag: int32) {.nimcall, raises: [].} = EC_KEY_set_asn1_flag(eckey, flag)
  nbOpensslEcKeyFreeHook = proc (eckey: pointer) {.nimcall, raises: [].} = EC_KEY_free(eckey)
  nbOpensslEvpPkeyCtxNewHook = proc (pkey: pointer, engine: pointer): pointer {.nimcall, raises: [].} = EVP_PKEY_CTX_new(pkey, engine)
  nbOpensslEvpPkeyCtxNewIdHook = proc (id: int32, engine: pointer): pointer {.nimcall, raises: [].} = EVP_PKEY_CTX_new_id(id, engine)
  nbOpensslEvpPkeyCtxFreeHook = proc (ctx: pointer) {.nimcall, raises: [].} = EVP_PKEY_CTX_free(ctx)
  nbOpensslEvpPkeyCtxCtrlHook = proc (ctx: pointer, keyType: int32, opType: int32, cmd: int32, p1: int32, p2: pointer): int32 {.nimcall, raises: [].} =
    EVP_PKEY_CTX_ctrl(ctx, keyType, opType, cmd, p1, p2)
  nbOpensslEvpPkeyEncryptInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_encrypt_init(ctx)
  nbOpensslEvpPkeyEncryptHook = proc (ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.nimcall, raises: [].} =
    sized(EVP_PKEY_encrypt(ctx, output, addr n, input, csize_t(inLen)), outLen)
  nbOpensslEvpPkeyDecryptInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_decrypt_init(ctx)
  nbOpensslEvpPkeyDecryptHook = proc (ctx: pointer, output: pointer, outLen: var uint32, input: pointer, inLen: uint32): int32 {.nimcall, raises: [].} =
    sized(EVP_PKEY_decrypt(ctx, output, addr n, input, csize_t(inLen)), outLen)
  nbOpensslEvpPkeyParamgenInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_paramgen_init(ctx)
  nbOpensslEvpPkeyParamgenHook = proc (ctx: pointer, ppkey: var pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_paramgen(ctx, addr ppkey)
  nbOpensslEvpPkeyKeygenInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_keygen_init(ctx)
  nbOpensslEvpPkeyKeygenHook = proc (ctx: pointer, ppkey: var pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_keygen(ctx, addr ppkey)
  nbOpensslEvpPkeyDeriveInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_derive_init(ctx)
  nbOpensslEvpPkeyDeriveSetPeerHook = proc (ctx: pointer, peer: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_derive_set_peer(ctx, peer)
  nbOpensslEvpPkeyDeriveHook = proc (ctx: pointer, key: pointer, keyLen: var uint32): int32 {.nimcall, raises: [].} =
    sized(EVP_PKEY_derive(ctx, key, addr n), keyLen)
  nbOpensslEvpPkeySignInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_sign_init(ctx)
  nbOpensslEvpPkeySignHook = proc (ctx: pointer, sig: pointer, sigLen: var uint32, tbs: pointer, tbsLen: uint32): int32 {.nimcall, raises: [].} =
    sized(EVP_PKEY_sign(ctx, sig, addr n, tbs, csize_t(tbsLen)), sigLen)
  nbOpensslEvpPkeyVerifyInitHook = proc (ctx: pointer): int32 {.nimcall, raises: [].} = EVP_PKEY_verify_init(ctx)
  nbOpensslEvpPkeyVerifyHook = proc (ctx: pointer, sig: pointer, sigLen: uint32, tbs: pointer, tbsLen: uint32): int32 {.nimcall, raises: [].} =
    EVP_PKEY_verify(ctx, sig, csize_t(sigLen), tbs, csize_t(tbsLen))
  nbOpensslEvpMd5Hook = proc (): pointer {.nimcall, raises: [].} = EVP_md5()
  nbOpensslEvpSha1Hook = proc (): pointer {.nimcall, raises: [].} = EVP_sha1()
  nbOpensslEvpSha256Hook = proc (): pointer {.nimcall, raises: [].} = EVP_sha256()
  nbOpensslEvpSha384Hook = proc (): pointer {.nimcall, raises: [].} = EVP_sha384()
  nbOpensslEvpSha512Hook = proc (): pointer {.nimcall, raises: [].} = EVP_sha512()
  nbOpensslObjNid2snHook = proc (n: int32): cstring {.nimcall, raises: [].} = OBJ_nid2sn(n)
  nbOpensslEvpGetDigestbynameHook = proc (name: cstring): pointer {.nimcall, raises: [].} = EVP_get_digestbyname(name)
  nbOpensslEvpMdCtxCreateHook = proc (): pointer {.nimcall, raises: [].} = EVP_MD_CTX_new()
  nbOpensslEvpMdCtxDestroyHook = proc (ctx: pointer) {.nimcall, raises: [].} = EVP_MD_CTX_free(ctx)
  nbOpensslEvpDigestInitExHook = proc (ctx: pointer, md: pointer, engine: pointer): int32 {.nimcall, raises: [].} = EVP_DigestInit_ex(ctx, md, engine)
  nbOpensslEvpDigestUpdateHook = proc (ctx: pointer, data: pointer, count: uint32): int32 {.nimcall, raises: [].} = EVP_DigestUpdate(ctx, data, csize_t(count))
  nbOpensslEvpMdCtxMdHook = proc (ctx: pointer): pointer {.nimcall, raises: [].} = EVP_MD_CTX_get0_md(ctx)
  nbOpensslEvpMdSizeHook = proc (md: pointer): int32 {.nimcall, raises: [].} = EVP_MD_get_size(md)
  nbOpensslEvpDigestFinalExHook = proc (ctx: pointer, md: pointer, size: var uint32): int32 {.nimcall, raises: [].} =
    var n: cuint
    result = EVP_DigestFinal_ex(ctx, md, addr n)
    size = n
  nbOpensslEvpCipherCtxNewHook = proc (): pointer {.nimcall, raises: [].} = EVP_CIPHER_CTX_new()
  nbOpensslEvpCipherCtxFreeHook = proc (ctx: pointer) {.nimcall, raises: [].} = EVP_CIPHER_CTX_free(ctx)
  nbOpensslEvpAes128EcbHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_128_ecb()
  nbOpensslEvpAes128CbcHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_128_cbc()
  nbOpensslEvpAes128Cfb8Hook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_128_cfb8()
  nbOpensslEvpAes128OfbHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_128_ofb()
  nbOpensslEvpAes256EcbHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_256_ecb()
  nbOpensslEvpAes256CbcHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_256_cbc()
  nbOpensslEvpAes256Cfb8Hook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_256_cfb8()
  nbOpensslEvpAes256OfbHook = proc (): pointer {.nimcall, raises: [].} = EVP_aes_256_ofb()
  nbOpensslEvpEncryptInitExHook = proc (ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.nimcall, raises: [].} =
    EVP_EncryptInit_ex(ctx, cipher, engine, key, iv)
  nbOpensslEvpDecryptInitExHook = proc (ctx: pointer, cipher: pointer, engine: pointer, key: pointer, iv: pointer): int32 {.nimcall, raises: [].} =
    EVP_DecryptInit_ex(ctx, cipher, engine, key, iv)
  nbOpensslEvpEncryptUpdateHook = proc (ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.nimcall, raises: [].} =
    EVP_EncryptUpdate(ctx, output, addr outLen, input, inLen)
  nbOpensslEvpEncryptFinalHook = proc (ctx: pointer, output: pointer, outLen: var int32): int32 {.nimcall, raises: [].} =
    EVP_EncryptFinal(ctx, output, addr outLen)
  nbOpensslEvpDecryptUpdateHook = proc (ctx: pointer, output: pointer, outLen: var int32, input: pointer, inLen: int32): int32 {.nimcall, raises: [].} =
    EVP_DecryptUpdate(ctx, output, addr outLen, input, inLen)
  nbOpensslEvpDecryptFinalHook = proc (ctx: pointer, output: pointer, outLen: var int32): int32 {.nimcall, raises: [].} =
    EVP_DecryptFinal(ctx, output, addr outLen)
  nbOpensslBioSMemHook = proc (): pointer {.nimcall, raises: [].} = BIO_s_mem()
  nbOpensslBioNewHook = proc (bioType: pointer): pointer {.nimcall, raises: [].} = BIO_new(bioType)
  nbOpensslBioPutsHook = proc (bio: pointer, text: cstring): int32 {.nimcall, raises: [].} = BIO_puts(bio, text)
  nbOpensslErrGetErrorHook = proc (): uint32 {.nimcall, raises: [].} = uint32(ERR_get_error())
  nbOpensslErrErrorStringHook = proc (code: uint32, buf: cstring): cstring {.nimcall, raises: [].} = ERR_error_string(culong(code), buf)
  nbOpensslPemReadBioPKCS7Hook = proc (bio: pointer, x: pointer, cb: pointer, u: pointer): pointer {.nimcall, raises: [].} = PEM_read_bio_PKCS7(bio, x, cb, u)
  nbOpensslPKCS7VerifyHook = proc (p7: pointer, certs: pointer, store: pointer, indata: pointer, output: pointer, flags: int32): int32 {.nimcall, raises: [].} =
    PKCS7_verify(p7, certs, store, indata, output, flags)
  nbOpensslObjObj2nidHook = proc (obj: pointer): int32 {.nimcall, raises: [].} = OBJ_obj2nid(obj)

  nbRandomDeviceHook = proc (): uint32 {.nimcall, raises: [].} =
    discard RAND_bytes(addr result, 4)
  nbLevelRandomDeviceHook = nbRandomDeviceHook
