import api

proc destruct(self: AndroidPackageFileInterface) {.impl: "androidpackagefileinterface_destruct".} =
  discard

proc fopen(self: AndroidPackageFileInterface, path: string, mode: string): pointer {.impl: "androidpackagefileinterface_fopen".} =
  assetOpen(AppPlatform_android23.assetManager, path, 3)

proc fclose(self: AndroidPackageFileInterface, handle: pointer): int32 {.impl: "androidpackagefileinterface_fclose".} =
  assetClose(handle)
  0

proc fseek(self: AndroidPackageFileInterface, handle: pointer, offset: int64, origin: int32): int32 {.impl: "androidpackagefileinterface_fseek".} =
  if assetSeek64(handle, offset, origin) == -1'i64: -1 else: 0

proc ftell(self: AndroidPackageFileInterface, handle: pointer): int64 {.impl: "androidpackagefileinterface_ftell".} =
  let length = assetGetLength64(handle)
  length - assetGetRemainingLength64(handle)

proc fread(self: AndroidPackageFileInterface, dst: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "androidpackagefileinterface_fread".} =
  uint32(assetRead(handle, dst, count * size))

proc fwrite(self: AndroidPackageFileInterface, src: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "androidpackagefileinterface_fwrite".} =
  0
