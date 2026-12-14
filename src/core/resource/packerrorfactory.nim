import api

proc createPackError(T: typedesc[PackErrorFactory], errorType: PackErrorType): PackError {.impl: "packerrorfactory_createPackError".} =
  if int32(errorType) == 4: newUIPackError()
  elif int32(errorType) == 2: newPackDiscoveryError()
  else: nil
