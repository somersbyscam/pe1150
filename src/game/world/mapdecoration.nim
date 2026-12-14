import api

proc construct(self: var MapDecoration) {.impl: "mapdecoration_construct".} =
  self.label = ""
  self.color = Color.WHITE

proc construct(self: var MapDecoration, img: MapDecorationType, x: int8, y: int8, rot: int8, label: string, color: Color) {.impl: "mapdecoration_constructV2".} =
  self.label = label
  self.img = cast[int8](int32(img))
  self.x = x
  self.y = y
  self.rot = rot
  self.color = color

proc getImg(self: MapDecoration): MapDecorationType {.impl: "mapdecoration_getImg".} =
  MapDecorationType(self.img)

proc setImg(self: var MapDecoration, img: MapDecorationType) {.impl: "mapdecoration_setImg".} =
  self.img = cast[int8](int32(img))

proc getX(self: MapDecoration): int8 {.impl: "mapdecoration_getX".} =
  self.x

proc setX(self: var MapDecoration, x: int8) {.impl: "mapdecoration_setX".} =
  self.x = x

proc getY(self: MapDecoration): int8 {.impl: "mapdecoration_getY".} =
  self.y

proc setY(self: var MapDecoration, y: int8) {.impl: "mapdecoration_setY".} =
  self.y = y

proc getRot(self: MapDecoration): int8 {.impl: "mapdecoration_getRot".} =
  self.rot

proc setRot(self: var MapDecoration, rot: int8) {.impl: "mapdecoration_setRot".} =
  self.rot = rot

proc equals(self: MapDecoration, other: MapDecoration): bool {.impl: "mapdecoration_equals".} =
  self.img == other.img and self.x == other.x and self.y == other.y and self.rot == other.rot

proc isRenderedOnFrame(self: MapDecoration): bool {.impl: "mapdecoration_isRenderedOnFrame".} =
  let i = cast[uint8](self.img - 1)
  if i < 0xf:
    return ((0x6001'u32 shr (uint32(i) and 0x1f)) and 1) != 0
  false

proc hashCode(self: var MapDecoration): int32 {.impl: "mapdecoration_hashCode".} =
  int32(self.rot) + (int32(self.y) + (int32(self.x) + int32(self.img) * 0x1f) * 0x1f) * 0x1f

proc getLabel(self: MapDecoration): string {.impl: "mapdecoration_getLabel".} =
  self.label

proc setLabel(self: var MapDecoration, label: string) {.impl: "mapdecoration_setLabel".} =
  self.label = label

proc save(self: var MapDecoration, tag: CompoundTag) {.impl: "mapdecoration_save".} =
  tag.putInt("type", int32(self.img))
  tag.putInt("x", int32(self.x))
  tag.putInt("y", int32(self.y))
  tag.putInt("rot", int32(self.rot))

proc load(self: var MapDecoration, tag: CompoundTag) {.impl: "mapdecoration_load".} =
  self.img = cast[int8](tag.getInt("type"))
  self.x = cast[int8](tag.getInt("x"))
  self.y = cast[int8](tag.getInt("y"))
  self.rot = cast[int8](tag.getInt("rot"))

proc getColor(self: MapDecoration): Color {.impl: "mapdecoration_getColor".} =
  self.color

proc setColor(self: var MapDecoration, color: Color) {.impl: "mapdecoration_setColor".} =
  self.color = color
