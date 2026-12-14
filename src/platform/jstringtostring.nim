import api

proc construct(self: var JStringToString, env: pointer, jstr: pointer) {.impl: "jstringtostring_construct".} =
  self.value = ""
  discard jniGetStringUtf(env, jstr, self.value)
