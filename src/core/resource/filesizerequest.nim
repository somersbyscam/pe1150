import api

proc construct(self: FileSizeRequest, service: ServiceClient, url: string, callback: proc (a0: uint64) {.closure, raises: [].}) {.impl: "filesizerequest_construct".} =
  self.url = url
  self.callback = callback
  new(self.size)
  self.size[] = 0

proc send(self: FileSizeRequest) {.impl: "filesizerequest_send".} = todo()

proc onComplete(self: FileSizeRequest) {.impl: "filesizerequest_onComplete".} =
  if self.callback != nil:
    self.callback(self.size[])
    self.callback = nil

proc destruct(self: FileSizeRequest) {.impl: "filesizerequest_destruct".} =
  self.size = nil
  self.callback = nil
