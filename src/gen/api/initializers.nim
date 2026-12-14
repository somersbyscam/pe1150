proc nbsi_16*() {.importc: "nbsi_16", nimcall.}
proc nbsi_75*() {.importc: "nbsi_75", nimcall.}
proc nbsi_183*() {.importc: "nbsi_183", nimcall.}
proc nbsi_335*() {.importc: "nbsi_335", nimcall.}
proc nbsi_463*() {.importc: "nbsi_463", nimcall.}
proc nbsi_465*() {.importc: "nbsi_465", nimcall.}
proc nbsi_815*() {.importc: "nbsi_815", nimcall.}
proc nbsi_826*() {.importc: "nbsi_826", nimcall.}
proc nbsi_827*() {.importc: "nbsi_827", nimcall.}
proc nbsi_853*() {.importc: "nbsi_853", nimcall.}
proc nbsi_971*() {.importc: "nbsi_971", nimcall.}
proc nbsi_981*() {.importc: "nbsi_981", nimcall.}
proc nbsi_1034*() {.importc: "nbsi_1034", nimcall.}
proc nbsi_1045*() {.importc: "nbsi_1045", nimcall.}
proc nbsi_1272*() {.importc: "nbsi_1272", nimcall.}
proc nbsi_1283*() {.importc: "nbsi_1283", nimcall.}
proc nbsi_1349*() {.importc: "nbsi_1349", nimcall.}
proc nbsi_1753*() {.importc: "nbsi_1753", nimcall.}
proc nbsi_1770*() {.importc: "nbsi_1770", nimcall.}
proc nbStaticInit*() =
  nbsi_16()
  nbsi_75()
  nbsi_183()
  nbsi_335()
  nbsi_463()
  nbsi_465()
  nbsi_815()
  nbsi_826()
  nbsi_827()
  nbsi_853()
  nbsi_971()
  nbsi_981()
  nbsi_1034()
  nbsi_1045()
  nbsi_1272()
  nbsi_1283()
  nbsi_1349()
  nbsi_1753()
  nbsi_1770()
  discard
