# Changes

## Unreleased

- The MIT licence.
- `@solomonar.Xml(text: true)`, for an element that has text and attributes.
- `@derive(solomonar.Choice)`, for one of several elements (`xs:choice`), which wsdl2blood reads too.
- `Fragment` as the type of a field, for what may be anything: it is kept, and `Fragment.texts` gives the text in it.
  wsdl2blood writes it where it wrote `Unread`, which stays for what is to be dropped. `EncodeError` has one more case.
- A `std.Redacted<str>` in an attribute is hidden in errors too. Before, only one in an element was.
- Types that take the place of the one they extend (`xsi:type`): an enum with `@derive(solomonar.Xml)` whose variants are
  the types. `wsdl2blood` writes one where a schema allows it, which changes the field's type, and reads abstract types.
- `wsdl2blood --server`: a sample reply ends where a list must have one of its own type in it. It overflowed the stack.
- `wsdl2blood` refuses a type that has to contain itself, where it wrote code that could not compile.
- Several SOAP headers in a request: a struct whose `Message.element` has the name `""` is sent as its fields.
- `call_for_headers` gives the headers of the reply too. `wsdl2blood` and `soapserver` know both. In `soapserver`,
  `Operation.header` and the parameter `header` of `Service.reply` are now lists, called `headers`.
- `wsdl2blood` reads `xs:list`, `xs:union`, enumerations of other things than strings, elements that have to be there
  more than once, and defaults of elements, and says in comments what the code does not check.
- Replies and WSDL files in ISO-8859-1, ISO-8859-2, windows-1250 and windows-1252 are read. `to_utf8` does it, and
  leaves alone what contradicts its own name.
- `Endpoint.headers`, for HTTP headers of the caller's own, such as a gateway's key. `CallError` has a new case,
  `BadHeader`.
- `@solomonar.Xml(rest: true)` keeps the elements after the known ones. wsdl2blood writes it for an `xs:any`, and reads
  `anyAttribute` and the `DataSet` of .NET.
- `@solomonar.Xml(any_order: true)` reads elements in any order, and wsdl2blood writes it for `xs:all`.
- `send` and `send_with_header`, for operations without a reply. wsdl2blood writes them, and stand-ins answer with a 202.
- `Fault.detail_as<T>()` reads an entry of a fault's detail, and wsdl2blood writes the types for declared faults.
  Stand-ins answer them with `soapserver.refuse`.
- `wsdl2blood --list` shows which operations of a WSDL it can write, and why not the others. One that it cannot no longer
  stands in the way of those that are named.
- wsdl2blood reads attributes, text with attributes, references to elements, groups, and more of the types that are
  text, such as `xs:time`.

## 0.2.0

The first version with a tag.

**Library**

- `call_with_header` sends a header block of the service's own, such as a login outside WS-Security.
- `std.Redacted<str>` in messages, for passwords. One that a reply repeats is hidden in errors too.
- `xs:double` and `xs:float`, as `f64` and `f32`.
- `Unread`, for an element that may hold anything. What is in it is dropped.
- A reply's `wsse:Security` header with only a Timestamp in it counts as understood, when the login is a
  UsernameToken. Before, such a reply was an error. Any other content still is one.

Nothing was taken out or renamed since 0.1.

**Programs and tests**

- [wsdl2blood](tools/wsdl2blood/README.md) writes the types and calls from a WSDL, or with `--server` a stand-in to try
  them against.
- [soapserver](tools/soapserver/README.md), a SOAP server for tests, with logins and bad behaviour.
- GitHub runs the checks for every pull request.

**Not done or not known**

- No real service with a login has been called. Logins are checked by our own server, and WSS4J accepts them.
- TLS 1.3 only, without client certificates, and Blood calls its own TLS unaudited. For TLS 1.2, or not to rely on it,
  put a proxy on the same machine, as [numbers](examples/numbers/README.md) does.
- rpc/encoded, MTOM, signatures, encryption and WS-Addressing are not supported.

## 0.1.0

Not tagged. SOAP 1.1 and 1.2 envelopes and faults, HTTP Basic and UsernameToken, and `@derive(solomonar.Xml)`.
