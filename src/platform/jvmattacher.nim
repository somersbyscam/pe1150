import api

proc forceDetach(self: var JVMAttacher) {.impl: "jvmattacher_forceDetach".} =
  if self.framePushed and self.env != nil:
    discard jniPopLocalFrame(self.env, nil)
  if self.attached and self.unka:
    discard jniDetachCurrentThread(self.vm)
    self.attached = false

proc getEnv(self: var JVMAttacher): pointer {.impl: "jvmattacher_getEnv".} =
  self.env

proc destruct(self: var JVMAttacher) {.impl: "jvmattacher_destruct".} =
  if self.framePushed and self.env != nil:
    discard jniPopLocalFrame(self.env, nil)
  if self.attached and self.unka:
    discard jniDetachCurrentThread(self.vm)
    self.attached = false

proc construct(self: var JVMAttacher, vm: pointer) {.impl: "jvmattacher_construct".} =
  self.vm = vm
  self.unka = false
  self.attached = false
  self.framePushed = false
  self.env = nil
  var failed = jniGetEnv(vm, self.env, 0x10004)
  if failed == 0:
    self.attached = true
    self.framePushed = jniPushLocalFrame(self.env, 0x80) == 0
    self.unka = false
  else:
    var args = JavaVMAttachArgs(version: 0x10004, name: nil, group: nil)
    failed = jniAttachCurrentThread(vm, self.env, addr args)
    self.attached = failed == 0
    if failed == 0:
      self.framePushed = jniPushLocalFrame(self.env, 0x80) == 0
      self.unka = threadSelf() != nbMainThreadId
    else:
      self.env = nil

proc isAttached(self: var JVMAttacher): bool {.impl: "jvmattacher_isAttached".} =
  self.attached
