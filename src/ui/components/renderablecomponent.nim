import api

proc construct(self: RenderableComponent, owner: UIControl) {.impl: "renderablecomponent_construct".} = construct(UIComponent(self), owner)

proc destruct(self: RenderableComponent) {.impl: "renderablecomponent_destruct".} = discard

proc isRenderableComponent(self: RenderableComponent): bool {.impl: "renderablecomponent_isRenderableComponent".} = true
