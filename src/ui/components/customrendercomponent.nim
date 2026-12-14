import api

proc construct(self: CustomRenderComponent, owner: UIControl) {.impl: "customrendercomponent_construct".} =
  construct(RenderableComponent(self), owner)
  self.renderer = nil

proc destruct(self: CustomRenderComponent) {.impl: "customrendercomponent_destruct".} = discard

proc clone(self: CustomRenderComponent, owner: UIControl): UIComponent {.impl: "customrendercomponent_clone".} =
  let copy = newCustomRenderComponent(owner)
  copy.renderer = self.renderer.clone()
  copy

proc update(self: CustomRenderComponent, ctx: UIRenderContext): bool {.impl: "customrendercomponent_update".} =
  ctx.updateCustom(self)

proc update(self: CustomRenderComponent, measure: UIMeasureStrategy): bool {.impl: "customrendercomponent_updateV2".} = false

proc overridesLayoutAxisOffset(self: CustomRenderComponent, variableType: LayoutVariableType): bool {.impl: "customrendercomponent_overridesLayoutAxisOffset".} = false

proc getLayoutAxisOffsetOverride(self: CustomRenderComponent, variableType: LayoutVariableType): float32 {.impl: "customrendercomponent_getLayoutAxisOffsetOverride".} = 0.0'f32

proc updateCustom(self: CustomRenderComponent, client: ClientInstance): bool {.impl: "customrendercomponent_updateCustom".} =
  if self.renderer == nil:
    return true
  self.renderer.update(client, self.getOwner())

proc render(self: CustomRenderComponent, ctx: UIRenderContext, pass: int32, renderAabb: var RectangleArea) {.impl: "customrendercomponent_render".} =
  ctx.renderCustom(self, pass, renderAabb)

proc renderCustom(self: CustomRenderComponent, client: ClientInstance, pass: int32, renderAabb: var RectangleArea) {.impl: "customrendercomponent_renderCustom".} =
  if self.renderer != nil:
    self.renderer.render(client, self.getOwner(), pass, renderAabb)

proc setRenderer(self: CustomRenderComponent, renderer: UICustomRenderer) {.impl: "customrendercomponent_setRenderer".} = self.renderer = renderer

proc preRenderSetup(self: CustomRenderComponent) {.impl: "customrendercomponent_preRenderSetup".} =
  if self.renderer != nil:
    self.renderer.preRenderSetup()

proc getInvalidCustomId(T: typedesc[CustomRenderComponent]): int32 {.impl: "customrendercomponent_getInvalidCustomId".} = -1'i32

proc getBatchType(self: CustomRenderComponent): int32 {.impl: "customrendercomponent_getBatchType".} =
  if self.renderer == nil:
    return 0
  self.renderer.getBatchType()

proc getCustomId(self: CustomRenderComponent): int32 {.impl: "customrendercomponent_getCustomId".} =
  if self.renderer == nil:
    return -1
  self.renderer.getCustomId()

proc getNumRenderPasses(self: CustomRenderComponent): int32 {.impl: "customrendercomponent_getNumRenderPasses".} =
  if self.renderer == nil:
    return 1
  self.renderer.getNumRenderPasses()

proc getMaterialName(self: CustomRenderComponent, pass: int32): string {.impl: "customrendercomponent_getMaterialName".} =
  if self.renderer == nil:
    return ""
  self.renderer.getMaterialName(pass)

proc getResourceLocation(self: CustomRenderComponent, pass: int32, a1: int32): ResourceLocation {.impl: "customrendercomponent_getResourceLocation".} =
  if self.renderer == nil:
    return ResourceLocation(path: "", fileSystem: ResourceFileSystem(0))
  self.renderer.getResourceLocation(pass, a1)

proc getRequiresPreRenderSetup(self: CustomRenderComponent, pass: int32): bool {.impl: "customrendercomponent_getRequiresPreRenderSetup".} =
  if self.renderer == nil:
    return false
  self.renderer.getRequiresPreRenderSetup(pass)
