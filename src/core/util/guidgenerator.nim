import api

proc InitOnceImpl(T: typedesc[GUIDGenerator]) {.impl: "guidgenerator_InitOnceImpl".} =
  srand48(libcTime())
