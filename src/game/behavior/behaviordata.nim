import api

method cloneProxy(self: BehaviorDataDataProxy): BehaviorDataDataProxy {.base, raises: [].} =
  BehaviorDataDataProxy(name: self.name, kind: self.kind)

method cloneProxy(self: BehaviorDataBlockPosProxy): BehaviorDataDataProxy {.raises: [].} =
  BehaviorDataBlockPosProxy(name: self.name, kind: self.kind, value: self.value)

method cloneProxy(self: BehaviorDataBoolProxy): BehaviorDataDataProxy {.raises: [].} =
  BehaviorDataBoolProxy(name: self.name, kind: self.kind, value: self.value)

method cloneProxy(self: BehaviorDataIntProxy): BehaviorDataDataProxy {.raises: [].} =
  BehaviorDataIntProxy(name: self.name, kind: self.kind, value: self.value)

method cloneProxy(self: BehaviorDataStringProxy): BehaviorDataDataProxy {.raises: [].} =
  BehaviorDataStringProxy(name: self.name, kind: self.kind, value: self.value)

method cloneProxy(self: BehaviorDataVec3Proxy): BehaviorDataDataProxy {.raises: [].} =
  BehaviorDataVec3Proxy(name: self.name, kind: self.kind, value: self.value)

proc construct(self: BehaviorDataDataProxy, name: string, kind: BehaviorDataDataType) {.impl: "behaviordata_construct".} =
  self.name = name
  self.kind = kind

proc hasData(self: BehaviorData, name: string): bool {.impl: "behaviordata_hasData".} = name in self.data

proc hasDataOfType(self: BehaviorData, name: string, kind: BehaviorDataDataType): bool {.impl: "behaviordata_hasDataOfType".} =
  if self.data.len == 0:
    return false
  let proxy = self.data.getOrDefault(name)
  proxy != nil and int32(proxy.kind) == int32(kind)

proc reset(self: var BehaviorData) {.impl: "behaviordata_reset".} =
  self.data.clear()

proc copyData(self: var BehaviorData, src: string, dst: string, other: var BehaviorData) {.impl: "behaviordata_copyData".} =
  if other.data.len != 0 and src in other.data:
    let proxy = other.data.getOrDefault(src)
    if not proxy.isNil:
      self.data[dst] = proxy.cloneProxy()

proc pushToStack(self: var BehaviorData, proxy: BehaviorDataDataProxy) {.impl: "behaviordata_pushToStack".} =
  self.stack.add proxy

proc popFromStack(self: var BehaviorData, name: string): bool {.impl: "behaviordata_popFromStack".} =
  if self.stack.len == 0:
    return false
  let last = self.stack.pop()
  self.data[name] = last
  true

proc destruct(self: BehaviorDataDataProxy) {.impl: "behaviordata_destruct".} = discard
