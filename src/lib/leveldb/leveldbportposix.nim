import api
import statushelpers

proc initOnce(T: typedesc[LeveldbPort], once: pointer, initializer: proc () {.nimcall, raises: [].}) {.impl: "leveldbportposix_initOnce".} =
  pthreadCall("once", threadOnce(once, initializer))
