# Changes

## 0.4.2

Lets .NET clients call operations of `solomonar.server` that have no reply. The client and wsdl2blood are the same.

- `solomonar.server` sends no Content-Type with the empty 202 for an operation without a reply. With one, the WCF client of .NET
  failed there, though the operation was done, so a program that tries again may have done it twice.
- The server was tried with the WCF client of .NET 10, and nothing else had to change: [what was tried](docs/FINDINGS.md#logins-limits-and-a-stop).

## 0.4.1

Lets Java clients read the faults of `solomonar.server` in SOAP 1.2. The client and wsdl2blood are the same.

- `solomonar.server` sends every fault with the status 500. In SOAP 1.2 the sender's mistakes had 400, as the specification
  says, but Apache CXF does not read a fault that comes with that.
  A log that counts 500 as the server's mistakes will count these too: the code of the fault says whose it was.
- The server was tried with Apache CXF and WSS4J on Java 21, and nothing else had to change:
  [what was tried](docs/FINDINGS.md#logins-limits-and-a-stop). Not tried: a .NET client.

## 0.4.0

Adds a SOAP server, `solomonar.server`. The client is the same.

- Developed and tested with Blood 0.0.30, where it was 0.0.28.
- [solomonar.server](server/README.md), a new package: a SOAP server whose operations can use files, the network or a
  database, many at once. Logins with HTTP Basic or a UsernameToken, checked by the caller, with each nonce used once; limits, also on wrong passwords; TLS 1.3;
  and a stop that lets running requests end. It can serve its WSDL at `?wsdl`. [readings](examples/readings/README.md) is a
  small program on it.
  Blood cannot fetch it from Git as a dependency: [use it in a workspace](server/README.md), next to a clone of solomonar.
- `wsdl2blood --handlers` writes the code for a service of your own on it. Your functions are in
  a file apart, so the code can be written anew when the WSDL changes.

## 0.3.0

Reads much more of what real schemas use, and fixes a password that could show in an error.

**Fixed since 0.2.0**

- A `std.Redacted<str>` in an attribute could show in an error, when a reply repeats it. It is hidden now, as in an
  element.

**What may need a change in your code**

- `EncodeError` has a new case, `Fragment`, and `CallError` has a new one, `BadHeader`.
- In `soapserver`, `Operation.header` and the parameter `header` of `Service.reply` are now lists, called `headers`.
- Code that `wsdl2blood` writes anew can differ: what may be anything is a `Fragment`, where it was an `Unread`, and a
  field of a type that others extend is an enum.

**Library**

- `@solomonar.Xml(text: true)`, for an element that has text and attributes.
- `@derive(solomonar.Choice)`, for one of several elements (`xs:choice`).
- `@derive(solomonar.Xml)` on an enum, for types that take the place of the one they extend (`xsi:type`).
- `@solomonar.Xml(any_order: true)` reads elements in any order (`xs:all`).
- `Fragment` as the type of a field, for what may be anything: it is kept, and `Fragment.texts` gives the text in it.
  `Unread` stays, for what is to be dropped.
- `@solomonar.Xml(rest: true)` keeps the elements after the known ones (`xs:any`).
- `Fault.detail_as<T>()` reads an entry of a fault's detail.
- `send` and `send_with_header`, for operations without a reply.
- Several SOAP headers in a request: a struct whose `Message.element` has the name `""` is sent as its fields.
  `call_for_headers` gives the headers of the reply too.
- `Endpoint.headers`, for HTTP headers of the caller's own, such as a gateway's key.
- Replies in ISO-8859-1, ISO-8859-2, windows-1250 and windows-1252 are read. `to_utf8` does it, and leaves alone what
  contradicts its own name.

**wsdl2blood**

- It writes code for all of the above but the HTTP headers, and reads WSDL files in those encodings.
- `--list` shows which operations of a WSDL it can write, and why not the others. One that it cannot no longer stands
  in the way of those that are named.
- It reads attributes, references to elements, groups, abstract types, `xs:list`, `xs:union`, `anyAttribute`, the
  `DataSet` of .NET, enumerations of other things than strings, elements that have to be there more than once, defaults
  of elements, and more of the types that are text, such as `xs:time`. Comments say what the code does not check.
- It refuses a type that has to contain itself, or an attribute twice, where it wrote code that could not compile.
- `--server`: a sample reply ends where a list must have one of its own type in it. It overflowed the stack.

**soapserver**

- It knows several headers, answers one-way operations with a 202, and gives typed faults with `soapserver.refuse`.

**Not done or not known**

- None of what is new has met a real service, and no real service with a login has been called. Logins are checked by
  our own server, and WSS4J accepts them.
- TLS 1.3 only, without client certificates, and Blood calls its own TLS unaudited. For TLS 1.2, or not to rely on it,
  put a proxy on the same machine, as [numbers](examples/numbers/README.md) does.
- rpc/encoded, MTOM, signatures, encryption and WS-Addressing are not supported.

solomonar is now under the MIT licence.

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
