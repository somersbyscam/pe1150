import api

proc initDefaultEnv(T: typedesc[Leveldb]) {.impl: "leveldbenvposix_initDefaultEnv".} =
  let env = LeveldbPosixEnv()
  env.startedBgthread = false
  construct(env.locksMu)
  construct(env.mmapLimitMu)
  env.mmapLimitAllowed = 0
  threadMutexInit(addr env.mu)
  threadCondInit(addr env.bgsignal)
  LeveldbEnv.defaultEnv = env

proc startThreadWrapper(T: typedesc[Leveldb], arg: pointer): pointer {.impl: "leveldbenvposix_startThreadWrapper".} =
  let state = cast[ptr LeveldbStartThreadState](arg)
  state.userFunction(state.arg)
  if state != nil:
    dealloc(state)
  nil
