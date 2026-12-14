import api

proc construct(self: var ComponentRenderBatch, key: BatchKey) {.impl: "componentrenderbatch_construct".} =
  construct(BatchKey(self), key)
  self.unk50 = false
  self.unk51 = false
  self.unk54 = 0
  self.customRenderInstances = @[]
  self.spriteInstances = @[]
  self.textInstances = @[]

proc getNumInstances(self: ComponentRenderBatch): int32 {.impl: "componentrenderbatch_getNumInstances".} =
  int32(self.textInstances.len + self.spriteInstances.len + self.customRenderInstances.len)

proc addCustomRenderInstance(self: var ComponentRenderBatch, component: CustomRenderComponent) {.impl: "componentrenderbatch_addCustomRenderInstance".} =
  self.customRenderInstances.add unowned(component)

proc addSpriteInstance(self: var ComponentRenderBatch, component: SpriteComponent) {.impl: "componentrenderbatch_addSpriteInstance".} =
  self.spriteInstances.add unowned(component)

proc addTextInstance(self: var ComponentRenderBatch, component: TextComponent) {.impl: "componentrenderbatch_addTextInstance".} =
  self.textInstances.add unowned(component)

proc begin(self: var ComponentRenderBatch, context: var UIRenderContext) {.impl: "componentrenderbatch_begin".} =
  if int32(self.batchType) == 1:
    context.beginSharedMeshBatch(self)

proc `end`(self: var ComponentRenderBatch, context: var UIRenderContext) {.impl: "componentrenderbatch_end".} =
  if int32(self.batchType) == 1:
    context.endSharedMeshBatch(self)

proc construct(self: var ComponentRenderBatch, other: ComponentRenderBatch) {.impl: "componentrenderbatch_constructV2".} =
  self = other
