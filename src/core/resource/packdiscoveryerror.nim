import api

proc construct(self: PackDiscoveryError) {.impl: "packdiscoveryerror_construct".} =
  self.errorParameters = @[]
  self.errorValue = 0
  self.packErrorType = PackErrorType(2)

proc construct(self: PackDiscoveryError, errorValue: PackParseErrorType, parameters: seq[string]) {.impl: "packdiscoveryerror_constructV2".} =
  self.errorParameters = parameters
  self.errorValue = int32(errorValue)
  self.packErrorType = PackErrorType(2)

proc getLocErrorMessageMap(self: PackDiscoveryError): HashMap[int32, string] {.impl: "packdiscoveryerror_getLocErrorMessageMap".} =
  PackDiscoveryError.sLocErrorMessages

proc getEventErrorMessageMap(self: PackDiscoveryError): HashMap[int32, string] {.impl: "packdiscoveryerror_getEventErrorMessageMap".} =
  PackDiscoveryError.sEventErrorMessages

proc destruct(self: PackDiscoveryError) {.impl: "packdiscoveryerror_destruct".} =
  discard
