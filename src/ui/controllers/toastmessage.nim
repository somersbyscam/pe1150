import api

proc construct(self: ToastMessage, kind: ToastMessageType, title: string, subtitle: string, data: string) {.impl: "toastmessage_construct".} =
  self.kind = kind
  self.title = title
  self.subtitle = subtitle
  self.data = data
