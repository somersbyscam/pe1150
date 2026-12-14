import api

proc construct(self: PackLoadError) {.impl: "packloaderror_construct".} =
  self.errorParameters = @[]
  self.errorValue = 0
  self.packErrorType = PackErrorType(3)

proc construct(self: PackLoadError, errorValue: PackParseErrorType, parameters: seq[string]) {.impl: "packloaderror_constructV2".} =
  self.errorParameters = parameters
  self.errorValue = int32(errorValue)
  self.packErrorType = PackErrorType(3)

proc getLocErrorMessageMap(self: PackLoadError): HashMap[int32, string] {.impl: "packloaderror_getLocErrorMessageMap".} =
  PackDiscoveryError.sLocErrorMessages

proc getEventErrorMessageMap(self: PackLoadError): HashMap[int32, string] {.impl: "packloaderror_getEventErrorMessageMap".} =
  PackDiscoveryError.sEventErrorMessages

proc destruct(self: PackLoadError) {.impl: "packloaderror_destruct".} =
  discard
