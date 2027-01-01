# Findings

Checked on 2026-12-31 against Blood 0.0.28 (`#de7e0ab5`, tag commit `c3b7430d145e`), Linux x86-64.
0.0.28 was still the newest tag. The repository has since moved to 0.0.30 ([what was checked again](#the-move-to-blood-0030)).

"Test" means a test in this repository asserts it. "Run" means a throwaway program or test showed
it here. "Source" means read at the tag, not executed.

## The six facts

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| 1 | `xml` is a token scanner plus a writer | holds, and the list of gaps is longer (below) | test: `xml_facts_tests.blood` |
| 2 | `Token.named` and `Token.attr` match the local name only | holds | test: `<evil:Envelope>` is `named("Envelope")` |
| 3 | TLS is 1.3 only, no client certificates, `tls.awslc` too | holds | run for `tls.Unaudited`; source for `tls.awslc` (`tls_shim.c` sets min and max to `TLS1_3_VERSION`) |
| 4 | `http.Client` refuses `http://` and private addresses by default | holds; a loopback proxy over `http://` needs both flags | run against local servers |
| 5 | `http.Client.Stub` exists | holds; it serves a 500 with its body and records requests | run |
| 6 | A package can declare its own derive | holds | run: a package-defined `@deriver` compiled and its derived function returned the field count |

### Fact 3, as observed

Local `openssl s_server`, private CA, `http.Client.Reactor` with both flags on:

| Server | Result |
|---|---|
| TLS 1.3 | 200 |
| TLS 1.2 only | `RequestError.Tls`, alert 70 (`protocol_version`) in `Phase.ServerHello` |
| TLS 1.3 requiring a client certificate | `RequestError.Tls`, alert 116 (`certificate_required`) in `Phase.Connected` |

## More the scanner leaves to us

Beyond the gaps the plan listed, it also:

- passes undefined entities and forbidden character references through, and `xml.decode` returns
  them verbatim. Unchecked, `&nope;` would turn into the text `&nope;`;
- accepts `a:b:c`, `:a`, `a:` and `p:1` as names, splitting at the last colon;
- reports a DOCTYPE as an ordinary `Declaration` token;
- ignores the declared encoding, so `encoding="ISO-8859-2"` is read as UTF-8;
- rejects a repeated attribute only when the qualified names are equal, not when two prefixes
  share a URI.

And on the way out, `xml.escape_text` and `xml.escape_attr` silently drop characters XML cannot carry
(U+0000, U+FFFE and the like). `Writer` fails with `UnwritableText` instead of sending altered data.

`ns.blood` handles the reading side. The scanner itself does refuse bad UTF-8, `]]>` in text, `<` in
attribute values, and an XML declaration that is not at the start.

## What later milestones should know

- **"Was it sent?" has only a partial answer (M4).** `RequestError` `InvalidUrl`, `InvalidHeader`,
  `Insecure`, `PrivateAddress`, `Dns`, `Connect` and `Timeout { phase: .Connect }` mean nothing was
  sent. `Transport`, `BodyRead`, `Cancelled` and the other timeouts mean unknown. So does `Tls`: the missing client
  certificate above was reported after the handshake, when the request may already have gone out.
- **A TLS layer must be chosen (M4).** `http.Client.Reactor` and `.Live` need `tls.Tls`, which has
  no default. The choices are `tls.Unaudited` and `tls.awslc` (needs `allow_ffi`). Blood describes
  its own TLS as unaudited and not for production.
- **`http` widened the manifest (M4).** `caps` is a ceiling for dependencies too, so `package.blood`
  now lists `.Clock .Fs .Net .Process .Random .Scheduler`, and so must whoever depends on solomonar.
  Its own code uses only the `http.Client`, `Clock` and `Random` services of its caller.
- **The transport repeats only GET and HEAD (M4, source).** `Client.Reactor` redials after a stale
  pooled connection, but `fetch_retryable` leaves POST out.
- **`ClientError.is_retryable` is not for us (M4, source).** It says yes to a 500 without looking
  at the method, and SOAP faults arrive as 500 on a POST.
- **`max_response_bytes` defaults to 8 MiB**, and `Limits.max_bytes` uses the same number. An
  oversized body fails `ResponseError.BodyTooLarge`, which carries the status.

- **Decode long lists with `Fragment.reader`, not `Fragment.open` (M3).** `open` copies the namespace
  declarations in scope onto every child and stops after 8 MiB of copies.
- **`fails E` in a closure type is built in.** It is not a type parameter, and it cannot name a
  concrete failure type.

## Choices made in M2

No real server has confirmed these; the messages in `fixtures/synthetic/` are hand-written.

- A 1.1 fault must have unqualified `faultcode` and `faultstring`, as the specification says. A server
  that puts them in the SOAP namespace gets `Missing { path: "Envelope/Body/Fault/faultcode" }`. If
  one turns up, that becomes a named quirk.
- A fault code that is not a resolvable name (`Server`, `undeclared:Server`) does not hide the fault:
  its text is kept and its kind is `Other`.
- Unknown extra children of a fault are ignored; a repeated known child is refused.
- `mustUnderstand="true"` is accepted in 1.1 too, where only `0` and `1` are legal.
- Anything beside a `Fault` in the body is refused.

## How the envelope layer was checked

- 4,000 generated documents: every detached child equals the original subtree according to Python's
  ElementTree. A property test compares the event streams inside the repo as well.
- A written 1.2 envelope read by ElementTree gives back the names, attributes and text put in.
- Five hostile 3-8 MB envelopes (deep subcodes, 1.9 million body items, 600,000 headers, namespace
  amplification, one huge text) each ended within half a second and 81 MB of memory.
- Not checked: validation against the official SOAP schemas, and any real server.

## Choices made in M3

- **Blood refuses an impl for every type with a trait** (`blanket_impl`). So each scalar has a four-line
  `Xml` impl, and a caller's own enumeration needs `Scalar` plus the same four lines.
- `Option<R>` has no `Eq` when `R` is a refinement type, hence the small `Offset` struct.
- `decimal.Decimal.parse` accepts `1e5` and rounds what does not fit. xs:decimal has no exponent, and a
  reading must not change silently, so `Scalar` checks the characters and uses `parse_exact`.
- Narrower than the schema types: years 0001 to 9999, nine decimals of a second, decimals of 28-29
  digits. Anything beyond is a `BadValue`, never a rounded value.
- `DateTime` without an offset is not UTC: `to_timestamp` returns `None` for it.
- Children are read in schema order (`xs:sequence`), and leftovers are errors. `Cursor.skip_rest` is
  for types open to extension. Unknown attributes are ignored, `xsi:type` among them, but for
  an enum of types, which goes by it.
- `BadValue` carries the path and the schema type, not the text, which may be personal data.
- `f64` and `f32` refuse a number too large for them. Reading it as infinity would change it silently.
- Not there yet: xs:time, xs:duration, xs:QName and xs:hexBinary. Add one
  when an endpoint needs it.

## How scalars and codecs were checked

Against libxml2's schema validator: 1.2 million generated texts of 13 scalar types and 60,000 generated
`GetMeterReply` messages. Apart from the limits above, two differences are libxml2's own (it takes
base64 text such as `-`, and refuses dates with white space around them), and two are leniencies of
ours: `xsi:nil="false"` on an element that is not nillable, and white space inside a nil element.
Everything written back was valid, and booleans, numbers and base64 kept their value.

## Choices made in M4

- A reply whose first element is `Envelope` is reported as SOAP, broken or not; anything else is
  `NotSoap`. If the first element cannot be read, an XML content type decides, and an HTML doctype
  overrules it.
- A fault wins over the status, the version and headers that must be understood. An ordinary reply
  under a non-2xx status is `BadStatus`, not accepted.
- A reply in ISO-8859-1, ISO-8859-2, windows-1250 or windows-1252 is converted, going by the `charset` in the HTTP header
  or else by the XML declaration. ISO-8859-1 is read as windows-1252, as browsers do. Any other encoding is refused,
  unless the body is plain ASCII and only the HTTP header says so.
- Where the two name different encodings, or the bytes are good UTF-8 in spite of the name, the reply is refused. It is
  often only the name that is wrong, but a wrong guess would change letters without an error. The specification
  would have the HTTP header win. Requests are always in UTF-8.
- `mustUnderstand` headers in replies fail the call unless listed in `Endpoint.understood`. Servers with
  WS-Security may well send a `wsse:Security` header like that; nothing here verifies one.
- Errors never hold the URL, whose query may hold a key. Excerpts hide the password as sent, XML-escaped
  or in a Basic header. Other spellings (URL or JSON escaping) and the text of faults are not filtered.
- UsernameToken marks its header `mustUnderstand="1"`, sends a nonce and `Created` only with a digest,
  and writes times to the millisecond.
- `send` is for operations without a reply. It takes any 2xx with an empty body, and an envelope with an empty Body, as
  some servers send. Anything in the Body is an error: the WSDL would be wrong about the operation. For `call`, a 202
  with no body is still `NotSoap`.
- `Endpoint.headers` adds HTTP headers to each request. Their values count as secrets, also without a first word such as
  `Bearer`. A name that SOAP or HTTP itself needs, or one that is there already, is `BadHeader`, and nothing is sent.
- Not there yet: quirks, which wait for a real server to show one.

## How the call layer was checked

- Against `http.Client.Stub` in the tests. The digest and Basic values there come from `openssl`.
- Run: over loopback with `http.Client.Reactor` against a small Python server that recomputed each
  digest and checked for repeated nonces. Success in both versions, a fault, an HTML 502, a dropped
  connection, a header timeout, a redirect and a closed port each gave the expected result, and
  each request arrived once.
- Eleven deliberate defects in `call.blood` and `security.blood` each failed at least one test.
- Not checked: `call` over TLS, and any real server.

## What the first real server showed (M5)

Run on 2026-12-31 with `examples/numbers`, Caddy 2.11.9 as the TLS proxy, and a public test service.

- Both operations worked in both SOAP versions. The service's own schema accepts our requests and its
  replies. Its recorded faults, status 500 in both versions, are read as faults.
- **It speaks TLS 1.2 only.** `openssl s_client -tls1_3` is reset, `-tls1_2` connects and verifies. So
  the very first server tried already needs the TLS proxy.
- **The proxy must send the right `Host`.** With `host:443` the server answers 301 and an HTML page,
  which came back as `NotSoap` with that page in the excerpt. Caddy's `--change-host-header` does this.
- Its 1.2 fault has no `xml:lang`, which SOAP 1.2 requires. We read it with an empty `lang`.
- It answers nonsense for a number that is not one (`abc` gives "fifteen million..." with a 200), and
  puts "number too large" in an ordinary reply. Typed requests rule out the first, not the second.
- It drops requests whose `User-Agent` is curl's; Blood sends `User-Agent: blood`.
- No change to solomonar was needed, and no quirk.
- Not checked: `call` with Blood's own TLS, authentication and `mustUnderstand` against a real server.

The service's WSDL is not in the repository; `codec.blood` was written from it.

## What the awkward server showed (M6)

Run on 2026-12-31 with `examples/vies`, against the test version of the EU's VAT number check. It stands
in for an endpoint this library is really meant for, which may still ask for changes.

- **Every fault comes with status 200**, where SOAP 1.1 requires 500. `call` looks at the body before the
  status, so nothing had to change, and there is still no quirk on `Endpoint`.
- **It breaks its own schema**: `traderCompanyType` is `000` or `---`, which its pattern forbids. A field
  should be as strict as the server is, not as the WSDL is, so that one is a `str`.
- Error codes are the fault's message (`MS_UNAVAILABLE`), in more than one spelling: `INVALID_INPUT`,
  `Invalid_input`. `Fault.message()` is what to match on.
- An unknown operation is answered with an empty 404, and SOAP 1.2 with an empty 400. Both are `NotSoap`
  with an empty excerpt.
- **The API gained enumerations**: `@derive(solomonar.Scalar, solomonar.Xml)` on an enum. By hand, its
  `matchCode` took two impls that say nothing but the values.
- **Blood's own TLS 1.3 works against this server**, with its real certificate, and refuses a self-signed
  one for the same name before sending the request. The calls went through a tunnel that only passes
  bytes on, as the build machine has no direct way out.
- Its schema accepts our requests, non-ASCII text and `&` included.
- Not checked: a trusted certificate for another name (the servers tried hang up first). Nor, against a real
  server, Basic, UsernameToken and a `mustUnderstand` header in a reply.

## Choices made in M7

Done before M6. The four codecs of M5 held nothing but names and
types, which was the condition for it.

- `@derive(solomonar.Xml)` covers structs: attributes, required, optional and repeated elements. Choices
  and open types stay hand-written, and mix with derived ones. Enumerations were added in M6.
- XML names are taken letter for letter, from `name` or the field. There is no automatic casing, so each
  name on the wire can be searched for.
- Refused at compile time: no namespace given, two fields with one name, a name XML does not allow, a
  repeated attribute, enums with fields, generic types, unknown keys.
- **Blood takes only a literal in an attribute**, not a constant, so each struct repeats its namespace.
- `Message` is still one line by hand.

**How it was checked:** derived twins of the GetMeter types give the same bytes as the hand-written
codecs for 1,000 random replies, and the same result or error for some 1,600 made-up ones. Twelve
deliberate mistakes in the deriver were each caught by a test. The real service of M5 accepts the
derived requests, by its own schema too.

## Choices made for wsdl2blood

A separate program, so the library knows nothing of WSDL. It covers the schema features listed in
[ENDPOINTS.md](ENDPOINTS.md) and the scalars solomonar already had.

- It refuses what it does not know, rather than leaving it out. A policy may ask for a signature, and code
  that ignores one would look finished.
- A WSDL is someone else's text: names are cut to ASCII letters and digits, values are escaped, and
  documentation stays on one comment line.
- Enumeration values that are numbers become `V1`, `V2`, with the documentation as comment.

- One policy is known, and compared whole: a login with a timestamp, over HTTPS. Whatever differs from it
  by one element is refused as before.
- That policy puts a timestamp into replies too, in a `wsse:Security` header that servers mark as one to be
  understood. `call` takes it when `auth` is a `UsernameToken` and the header holds nothing else. It does
  not check the time. No real server has been tried.
- `std.Redacted<str>` in a message is hidden in errors as well, wherever a server's page repeats it.

**How it was checked:** the code for `fixtures/synthetic/meters.wsdl` and `valves.wsdl` is checked in and compiled with the
tests. libxml2 accepted 400 messages it wrote for `meters.wsdl`, against that file's schema. The code made from the real WSDLs
of `numbers` and `vies-test` got correct answers from both servers without an edit. Of 36 deliberate mistakes
in the generator, the headers and the floating point types, the tests caught 34; the other two change
nothing that can be seen.

## Our own server for tests

[soapserver](../tools/soapserver/README.md) checks logins and misbehaves on request. It was out of scope in the
plan, and is a program for tests: the library has nothing of it.

- **It closes the gap between the stub and a real service.** The tests go through sockets, `http.Client.Reactor`
  and TLS 1.3, so `call` over Blood's own TLS is now tested on every run.
- Its login checks are written from the WS-Security texts, not taken from the client. That alone would not
  show a text misread twice, hence the two outside checks below.
- A connection that ends inside the body is `BadReply`, and `sent()` says `Yes`; one that ends before the
  reply is `Transport`, and says `Maybe`. A certificate that is not trusted is `Transport` with `Tls`.
- Blood's TLS server refuses a certificate authority's certificate as its own, which is what `openssl req -x509`
  makes by default. The client then only sees a connection that does not open.
- `tls.Server` cannot be lent to another task, so `serve` opens it from the certificate itself.

**How it was checked:**

- **zeep 5.0.1**, a Python client: 68 calls over HTTP and TLS, in both SOAP versions. Good logins of every kind were
  accepted; wrong passwords, a Timestamp too old, too new or missing, and a repeated nonce were refused.
- **WSS4J 4.0.3**, with its Basic Security Profile rules on, read what solomonar sends: text and digest, in
  both versions. It accepted all four, refused them for another password, and saw the repeated nonce.
- The tests caught 26 of the first 28 deliberate mistakes in the server. With tests added for what was missing,
  they catch all 29 tried.
- Neither is in the repository. Not checked: any real service with a login.

## Choices made for the written servers

`wsdl2blood --server` writes a program that stands in for a service. [soapserver](../tools/soapserver/README.md)
became a library for it, and the made-up service moved to `tools/meters`.

- **Samples are made from the schema, optional parts included.** A type inside itself ends where it may be missing.
- **A stand-in of a private service gets a workspace of its own**, so that none of it is committed here by
  accident. Blood wants members to be real folders inside the workspace, so links and
  paths that lead out of it do not work, and a clone of this repository goes inside.
- A package with a `main` that provides the host cannot be a dependency, hence library and programs.
- A caller in a SOAP version that an operation does not have gets `VersionMismatch` in the version it does.

**How it was checked:** besides the tests, servers were written for real WSDL files, which are not in the
repository, and called by a Python client that knows nothing of solomonar, with messages made from the schemas.
libxml2 checked each reply against the schema of its file.
- 332 operations of 16 files, each with all optional parts and with none: 674 calls, 674 valid replies. The other
  67 operations are ones that `wsdl2blood` refuses, for a client too.
- At first 10 replies were wrong, all with a GUID that was none. .NET's pattern for these is known now.
- Written servers for made-up types inside themselves went round for ever where a part needs the whole that it is in.
  The whole is now made without the part.
- Of 28 deliberate mistakes in the new code the tests missed 7. Tests were added, and catch them all.
- Not checked: how a real service differs from its WSDL.

## Choices made for types that extend others

- **A struct has all fields, the base's first**, each in the namespace of the schema it comes from. Blood has no
  inheritance, and a copy of the base inside would not show that its elements are on the same level.
- **`solomonar.Unread` is for what may be anything.** Dropping it is a loss, so it is a type that one sees. Written, it
  is an empty element, which such a type allows.
- **A bug found on the way:** types of one name in two namespaces shared the types written inside them. Each has its
  own now.

**How it was checked:** as for the written servers, now with 333 operations, 676 calls and 676 valid replies. Of the
real files only one is left that `wsdl2blood` does not read. It is rpc/encoded, which is out of scope. Of 15 deliberate
mistakes the tests missed 2: one showed a missing test, the other a line that did nothing. Not checked: a real reply with such a type.

## Choices made for attributes and references

- **An element's own text is a field** marked `text: true`, next to which only attributes may stand. An optional one is
  refused, because an empty text and none look the same.
- **A default is not filled in.** A caller sees that the attribute was missing, and the comment says what that means.
- **Types left as text say so.** A wrong `xs:time` is passed on; guessing at a type for it seemed worse.
- **A leak found on the way:** a `std.Redacted` in an attribute was sent, but not hidden when a server's error page repeated
  it. Now what is hidden is decided where the text is made, for elements and attributes alike. A `Scalar` says with
  `is_secret` whether that goes for it.

**How it was checked:** `fixtures/synthetic/parcels.wsdl` is made up. Its code is checked in, and a request and a reply of
its stand-in were valid by libxml2. The code for WSDLs read before is the same to the byte. Not checked: a real service with such types.

## Choices made for `xs:choice`

- **An enum of its own, in a field of the struct.** Optional fields, one for each element, would let a caller fill in two,
  and lose the order where a choice comes many times.
- **`Choice` is a trait beside `Xml`**, because it is no element: it stands among the elements around it.
- **Left out:** a choice between sequences, and elements in a choice that may be missing or repeated. An enum could
  hold both, but none was needed yet.
- Blood passes a derive the annotations of its own trait only, so a variant's name is in `@solomonar.Choice(name: ..)`.

**How it was checked:** the made-up parcels got three choices. libxml2 found requests and replies valid.
Not checked: a real service with one.

## Choices made for an `xs:any` after other elements

- **Kept, not dropped**, as with an element that may hold anything. An extension that a service adds later shows up there.
- **Only at the end.** Before other elements, what belongs to the `any` would depend on what comes after it.
- **Other attributes are still ignored**, as everywhere, and the code says so where the schema allows them.

Not checked: a real reply with such elements, or with a .NET `DataSet`.

## Choices made for `xs:all`

- **The element is put in order, then read as any other**, so the errors are the same. It costs one more copy of each
  such element, and nothing for the others.
- **Written in the order of the fields**, which an `xs:all` allows.

## Choices made for declared faults

- **A type, not an error of its own.** A server may always give another fault, so `call` still fails with
  `CallError.Fault`, and `detail_as` gives `.None` if the detail has no such entry.
- **A detail that does not fit its type is an error**, not `.None`: it says what is wrong, and the fault is still there.
- **A declared fault that cannot be written is left out** with a comment, as its operation works without it.

Not checked: a real service with declared faults.

## Keeping what may be anything

`Unread` dropped the content, and with it, for example, the errors that a service lists in an untyped element. A
`Fragment` keeps it, cut out of the reply as it came.

- **Declarations around it are added to it**, so names and prefixes mean what they did. How much that may add is limited
  for a whole message, as thousands of small fragments could each get a long declaration.
- **Written**, it goes through the reader and the writer again, so text that is no XML is an error and never sent. The name is the field's.

**How it was checked:** a property test writes and reads 500 random elements. It found that an element which gives a prefix
another meaning could lose its own name, when the writer had taken that prefix for it. The declarations now count first.
Two real WSDLs, which are not in the repository, have such elements: 50 operations, 100 calls by a Python client, 100 valid replies. Not checked: a real reply with such an element.

## Can Blood's HTTP server run handlers that do I/O?

Yes, but the obvious way serves one request at a time. Run on 2027-01-01 with throwaway programs on
Blood 0.0.28, and again on 0.0.30 with the same results, and a Python client. They are not in the repository.

| Way in | I/O in the handler | While one handler waits |
|---|---|---|
| `http.Handler` | refused: "traits are strictly pure" | |
| `http.App` with `http.serve_with` | works: it is a service, so its layer may need any other | everybody waits |
| `http.Exchange`, routes with `BodyPlan.Worker`, `http.WorkerPool` | works, on worker threads | the others are answered |

- **`serve_with` runs `App.handle` on the thread that serves all connections.** Three requests at once that wait
  500 ms each took 0.5, 1.0 and 1.4 s, and a quick one sent after a slow one took 0.47 s.
- **With two workers** the quick one was answered at once, and the three took 0.5, 0.5 and 0.9 s. Files and
  `http.Client` worked in both. TLS 1.3, through `BoundServer.run_tls_on_signals`, gave the same results.
- **What a worker uses must be `shareable`**, and the compiler checks it. `Fs`, `Net`, `Clock`, `Random` and
  `http.Client` are, and so can a service of our own be. Its layer is where a caller puts the I/O.
- **`sql.Db` is not.** A layer that needs it is refused (`layer_service_mismatch`). One that opens it inside each
  operation is accepted: `sql.sqlite.Open(file)` ran on four tasks at once, and `sql.pg.Pooled(pool)`, which
  keeps its connections, compiles. No PostgreSQL server was tried. `sql.sqlite.Memory` would be empty each time.

Limits and shutdown, as observed with the worker pool:

- **Too many requests** (`OffloadOptions.max_in_flight`, running and waiting together): a 503 with
  `Retry-After`, as plain text and not as a SOAP fault.
- **Too many connections** (`max_conns`): the next one is closed without an answer. `Config.queue_at_cap` lets it
  wait instead (source).
- **SIGTERM:** new connections are refused, a running request gets its reply, and the program ends with status 0.
- **`drain_ms` limits the wait for clients, not for operations.** With a drain of 2 s and an operation of 4 s, the client
  was cut off after 2 s, but the program ended only after 4. Nothing stops a running operation, so one
  that can hang needs a time limit of its own.
- **A trap ends the whole program**, also on a worker, with status 101 and all connections lost. So no request may
  lead to one.
- **The address** is an IPv4 number, loopback by default. `http.ANY_ADDR` was reachable from outside loopback.

So `solomonar.server` should stand on `Exchange` and a `WorkerPool`, and its operations should be a `shareable` service.
`http.App` cannot give "many connections at once" as soon as one operation waits. Handing connections
to tasks ourselves, as `soapserver` would need, would repeat what the pool already does.

### The first operation on it

Run on 2027-01-01 with `examples/readings` on Blood 0.0.30, called by a Python client over HTTP:

- 32 connections with 200 requests each, every one reading a file, took 1.0 s. All 6400 replies were right.
- 5000 messages with one to six bytes changed: 4994 faults, and 6 where the change did no harm. The program went on.
- 200,000 elements inside each other are refused by the limit on depth.

And as tests: two operations that wait for each other both end, so they do run at once; a property test damages 3000
messages and finds neither a trap nor a reply that is not an envelope or a 415.

- **An `Exchange` gets what its routes do not take**, and answers it itself. `http.unmatched_response` makes the 404 or the
  405 with `Allow`; with a fixed 404 a GET looked like a wrong path.
- **A `BoundServer` cannot be moved into a `fork`**, as it is linear. The task that bound it has to run it, and others stop
  it through the `ServerHandle`.

### Logins, limits and a stop

Run on 2027-01-01 on Blood 0.0.30. "Test" and "run" as above; the Python client knows nothing of solomonar.

- **With Basic, over HTTP and over TLS 1.3** (run): 32 connections with 100 requests each, every fourth with a wrong password:
  2400 answers and 800 times 401, in 0.6 s both times. Users and readings came from files.
- **UsernameToken** (test): text and digest from our own client over TLS, in both versions, and messages written by hand
  with a digest from Python. For other clients, see zeep, CXF and .NET below.
- **A digest does not say where the nonce ends**, since it is made of nonce, time and password joined. A nonce that ends in a
  space could give it to the time, and a caught message would pass again as new. So no spaces are let in around the time
  (test). Nonces are compared as bytes, as base64 can spell one in several ways.
- **A client that stops in the middle of a request** gets a 408 after 10 s (run).
- **SIGTERM** ends the program with status 0 (run), after the running request has its answer (test).
- **A certificate that `openssl req -x509` makes by default is refused**, as it is a certificate authority's own (run). Add
  `basicConstraints=critical,CA:FALSE`.
- **A `service` with a `default` still has to be provided** by whoever calls a function that needs it (compiler).

- **Wrong passwords are counted by user**, as `http.RequestMeta` and `http.Request` have no address of the client (source of
  Blood 0.0.30). A right password does not set the count back: next to a client that calls all the time, guesses would never
  reach the limit (test). Of 1600 guesses over 32 connections, 20 were checked and 1580 got a 429 (run).

- **zeep 5.0.1, a Python client, used a service with only its `?wsdl` address** (run): it read the WSDL and two schemas that import
  each other, and got an answer, a fault, and the refusal of a wrong password, with a UsernameToken as text and a Timestamp. The
  service was written by `--handlers` from `valves.wsdl`, to which an address was added, and from which went two things that
  lead nowhere on purpose: an import, and a part of a message.
- **Apache CXF 4.2.5 with WSS4J 4.0.3, on Java 21** (run), with classes that its `wsdl2java` made from `?wsdl`. The services were
  written by `--handlers` from `valves.wsdl` and `parcels.wsdl`, with addresses, names for Java where two would clash, and a
  `xml.xsd` of their own.
  - Over TLS 1.3, it took the login from the policy in the WSDL by itself, and accepted the reply and its Timestamp.
  - In SOAP 1.2 with Basic, and with a digest by WSS4J: headers both ways, `xsi:type`, a one-way operation, a request of 200 kB
    in chunks, and a declared fault as its own exception. The same digest message sent again was refused.
  - 1600 calls from 32 threads were all answered right. After 20 wrong passwords came the 429.
  - **It does not read a fault with status 400**, which SOAP 1.2 has for the sender's mistakes, unless a property says so. Nor
    does .NET. So every fault has 500 now, and CXF reads them all.
  - SAML libraries were left out, as they are not on Maven Central.
- **The WCF client of .NET 10** (run): `System.ServiceModel.Http` 10.1.0, with classes that `dotnet-svcutil` 8.0.0 made from
  `?wsdl`, and the services of the test with CXF.
  - Over TLS 1.3, `dotnet-svcutil` made the binding from the policy in the WSDL. The caller sets only the name and password.
  - SOAP 1.2 worked with Basic, and with a UsernameToken over TLS. For both the binding was written by hand, as that WSDL asks no login.
    Headers both ways, `xsi:type`, 200 kB and a declared fault as its own exception came out right, and so did 1600 calls from
    32 threads. After 20 wrong passwords came the 429.
  - **It read no fault with status 400**: the server of v0.4.0 gave it `(400) Bad Request` and no reason.
  - **A 202 must have no Content-Type.** With one, even if its length is 0, WCF looks for an envelope and fails, though the
    operation was done. `http.Response.bytes` sets `application/octet-stream`; `http.Response.empty` sets none.
  - It has no login with a digest, so that was not tried.
- **A route for GET in Blood's router takes HEAD too**, and a second one for HEAD with the same id is a conflict (run).

### Code for it from a WSDL

- **`wsdl2blood --handlers` against the client that wsdl2blood writes** (test): `parcels.wsdl` and `valves.wsdl`, with one and
  several headers, headers in the reply, a declared fault, a one-way operation, and a login from the policy or in a header. The
  two share their types, so a wrong name in both would go unnoticed.
- **The example in the README of wsdl2blood** was built as it stands there, in a workspace of its own, and called from Python,
  which knows nothing of solomonar (run): a good call, a refused one, a wrong password, none, and a request without its fields.
- **`service` is a word of Blood**, so `valves.service` is no namespace (compiler).

## The move to Blood 0.0.30

Done on 2027-01-01, from 0.0.28 to 0.0.30 (`#b47e811c`, tag commit `c28f09053cb2`). No code had to change, and all tests pass.

- **Checked again:** the facts about `xml` (by the tests), the handlers with I/O (run), that only GET and HEAD are repeated, and
  the words that have a meaning in Blood (source). Six programs build. A program with the manifest from the README, which
  takes solomonar at `v0.3.0`, compiles with 0.0.30.
- **Not run again:** the comparisons with other programs (libxml2, expat, zeep, WSS4J) and the calls to real servers.
- `decimal.Decimal.parse` and `parse_exact` take bytes now. Text still fits, so our calls are as they were.
- `xml` has a strict `Writer` of its own now. Ours stays: it also takes care of namespaces.

## How the reader was checked

- Every document in the test corpus reads the same whole, cut in two at every byte, and fed one
  byte at a time; a property test does the same for random input.
- Compared with Python's expat on 1,000,000 generated documents (seeds 1-5; random fragments,
  well-formed trees and mutated trees): same events or both refuse. This
  found one bug, `&&amp;` being accepted, now fixed and tested. The harness is not in the repo.
- Five hostile 7-8 MB inputs (many small elements, 250 prefixes in scope, 250 attributes per tag,
  CRLF text, CDATA runs) each took under a second.

Deliberately stricter than XML 1.0: any DOCTYPE is refused, and only UTF-8 and US-ASCII are read.
An endpoint that answers in another encoding would need a decoder first.
