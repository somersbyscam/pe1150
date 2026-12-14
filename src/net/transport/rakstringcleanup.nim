import api

proc destruct(self: var RakStringCleanup) {.impl: "rakstringcleanup_destruct".} =
  RakNetRakString.freeMemoryNoMutex()
