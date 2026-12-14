import api

proc isVersion(T: typedesc[SharedConstants], major: int32, minor: int32, patch: int32, revision: int32): bool {.impl: "sharedconstants_isVersion".} =
  revision == 0 and patch == 5 and minor == 1 and major == 1

proc getVersionCode(T: typedesc[SharedConstants]): int32 {.impl: "sharedconstants_getVersionCode".} =
  0x9a30a8

proc getVersionCode(T: typedesc[SharedConstants], major: int32, minor: int32, patch: int32, revision: int32): int32 {.impl: "sharedconstants_getVersionCodeV2".} =
  patch *% 1000 +% minor *% 100000 +% major *% 10000000 +% revision
