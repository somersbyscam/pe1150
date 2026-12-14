import api

proc onNotifyChildAdded(self: UIComponent) {.impl: "uicomponent_onNotifyChildAdded".} = discard

proc onNotifyChildRemoved(self: UIComponent) {.impl: "uicomponent_onNotifyChildRemoved".} = discard

proc onRemoved(self: UIComponent) {.impl: "uicomponent_onRemoved".} = discard

proc onAdded(self: UIComponent) {.impl: "uicomponent_onAdded".} = discard

proc onVisibilityChanged(self: UIComponent, visible: bool) {.impl: "uicomponent_onVisibilityChanged".} = discard

proc onEnabledChanged(self: UIComponent, enabled: bool) {.impl: "uicomponent_onEnabledChanged".} = discard

proc construct(self: UIComponent, owner: UIControl) {.impl: "uicomponent_construct".} = self.owner = owner

proc destruct(self: UIComponent) {.impl: "uicomponent_destruct".} = discard

proc getOwner(self: UIComponent): UIControl {.impl: "uicomponent_getOwner".} = self.owner

proc getOwnerConst(self: UIComponent): UIControl {.impl: "uicomponent_getOwnerConst".} = self.owner

proc isLocked(self: UIComponent): bool {.impl: "uicomponent_isLocked".} = not self.owner.getEnabled() or not self.owner.areAllAncestorsEnabled()

proc isHidden(self: UIComponent): bool {.impl: "uicomponent_isHidden".} = not self.owner.getVisible() or not self.owner.isVisibleInTree()

proc receive(self: UIComponent, tree: VisualTree, inputContext: var ScreenInputContext, animationController: var AnimationController, event: ScreenEvent): ComponentReceiveActionType {.impl: "uicomponent_receive".} = ComponentReceiveActionType(0)

proc receive(self: UIComponent, event: ScreenEvent): ComponentReceiveActionType {.impl: "uicomponent_receiveV2".} = ComponentReceiveActionType(0)

proc isRenderableComponent(self: UIComponent): bool {.impl: "uicomponent_isRenderableComponent".} = false

proc onLayoutChange(self: UIComponent) {.impl: "uicomponent_onLayoutChange".} = discard
