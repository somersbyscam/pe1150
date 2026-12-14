import api

proc construct(self: CategoryButton, id: int32, selectedButton: ptr ImageButton, unselectedLayer: NinePatchLayer, selectedLayer: NinePatchLayer) {.impl: "categorybutton_construct".} =
  construct(ImageButton(self), id, "")
  self.selectedButton = selectedButton
  self.unselectedLayer = unselectedLayer
  self.selectedLayer = selectedLayer

proc destruct(self: CategoryButton) {.impl: "categorybutton_destruct".} =
  ImageButton_destruct(self)

proc renderBg(self: CategoryButton, game: MinecraftGame, x: int32, y: int32) {.impl: "categorybutton_renderBg".} =
  let hovered = self.active and self.pressed and x >= self.x and y >= self.y and x < self.x + self.width and y < self.y + self.height
  self.selectedLayer.setSize(float32(self.width), float32(self.height))
  self.unselectedLayer.setSize(float32(self.width), float32(self.height))
  var layer = self.unselectedLayer
  if hovered or self.selectedButton[] == self:
    layer = self.selectedLayer
  layer.draw(Tessellator.instance, float32(self.x), float32(self.y))

proc isSecondImage(self: CategoryButton, hovered: bool): bool {.impl: "categorybutton_isSecondImage".} =
  false
