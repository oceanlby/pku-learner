ObjC.import('Foundation')
// The only input is a freshly generated disposable test identity, supplied through stdin.
// Focus is checked by the caller while this process waits on the pipe.
function run(argv) {
  const data = $.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile
  const text = ObjC.unwrap($.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding))
  const keys = Application('System Events')
  if (argv[0] === 'return') {
    if (text !== 'confirm-test-identity') throw new Error('Invalid confirmation input')
    keys.keyCode(36)
  } else {
    if (!/^[a-zA-Z0-9_-]{8,100}$/.test(text)) throw new Error('Invalid disposable input')
    keys.keystroke('a', {using:['command down']})
    delay(0.12)
    keys.keystroke(text)
  }
  return 'sent'
}
