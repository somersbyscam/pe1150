import api

proc construct(self: var JavaEnv) {.impl: "javaenv_construct".} =
  self.env = nil
  self.valid = false
  self.framePushed = false
  if jniGetEnv(JavaUtil.getVM(), self.env, 0x10004) != 0:
    discard jniAttachCurrentThread(JavaUtil.getVM(), self.env, nil)
    self.valid = self.env != nil
    self.framePushed = jniPushLocalFrame(self.env, 0x80) == 0

proc destruct(self: var JavaEnv) {.impl: "javaenv_destruct".} =
  if self.framePushed and self.env != nil:
    discard jniPopLocalFrame(self.env, nil)
  if self.env != nil:
    if jniExceptionOccurred(self.env) != nil:
      jniExceptionClear(self.env)
  if self.valid:
    discard jniDetachCurrentThread(JavaUtil.getVM())
