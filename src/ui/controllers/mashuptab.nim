import api

proc setToggle(self: MashupTab, toggle: bool) {.impl: "mashuptab_setToggle".} =
  self.toggle = toggle

proc setTabIconTexture(self: MashupTab, texture: string) {.impl: "mashuptab_setTabIconTexture".} =
  self.iconTexture = texture

proc construct(self: MashupTab, tabType: MashupTabType) {.impl: "mashuptab_construct".} =
  self.tabType = tabType
  self.toggle = false

proc buildTabCollection(T: typedesc[MashupTab], item: StoreCatalogItemModel, origin: StoreNavigationOrigin, a2: string): seq[MashupTab] {.impl: "mashuptab_buildTabCollection".} =
  @[]

proc getTabType(self: MashupTab): MashupTabType {.impl: "mashuptab_getTabType".} =
  self.tabType

proc getToggle(self: MashupTab): bool {.impl: "mashuptab_getToggle".} =
  self.toggle

proc getTabIconTexture(self: MashupTab): string {.impl: "mashuptab_getTabIconTexture".} =
  self.iconTexture

proc setTabName(self: MashupTab, name: string) {.impl: "mashuptab_setTabName".} =
  self.name = name

proc getTabName(self: MashupTab): string {.impl: "mashuptab_getTabName".} =
  self.name

proc destruct(self: MashupTab) {.impl: "mashuptab_destruct".} =
  discard

proc getSkinPackName(self: MashupTab): string {.impl: "mashuptab_getSkinPackName".} =
  ""
