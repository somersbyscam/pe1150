import api

proc getIncompleteScreenContext(T: typedesc[ScreenContextHelper], client: ClientInstance): ScreenContext {.impl: "screencontexthelper_getIncompleteScreenContext".} =
  client.getGameRenderer().getIncompleteScreenContext()
