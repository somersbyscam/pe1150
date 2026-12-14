import api

proc construct(self: UIPackError) {.impl: "uipackerror_construct".} =
  self.errorParameters = @[]
  self.errorValue = 0
  self.packErrorType = PackErrorType(4)

proc construct(self: UIPackError, errorValue: UIPackErrorType, parameters: seq[string]) {.impl: "uipackerror_constructV2".} =
  self.errorParameters = parameters
  self.errorValue = int32(errorValue)
  self.packErrorType = PackErrorType(4)

proc getLocErrorMessageMap(self: UIPackError): HashMap[int32, string] {.impl: "uipackerror_getLocErrorMessageMap".} =
  UIPackError.sLocErrorMessages

proc getEventErrorMessageMap(self: UIPackError): HashMap[int32, string] {.impl: "uipackerror_getEventErrorMessageMap".} =
  UIPackError.sEventErrorMessages

proc destruct(self: UIPackError) {.impl: "uipackerror_destruct".} =
  discard
