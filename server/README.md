# solomonar.server

A SOAP 1.1 and 1.2 server. It finds the operation, checks the message and writes replies and faults; the
operations are yours, and may use files, the network or a database.

It is new: of clients made by others, zeep and Apache CXF have called it. For a server that tests a client, take [soapserver](../tools/soapserver/README.md).

Blood cannot fetch it from Git as a dependency, because it depends on the package at the root of this repository. Use it in
a workspace next to a clone of solomonar, [as shown here](../tools/wsdl2blood/README.md#a-service-of-your-own).

The operations are a layer of `solomonar.server.Operations`:

```blood
pub layer FromFile(file: str): solomonar.server.Operations needs { std.sys.Fs } {
    fn offered() -> Vec<solomonar.server.Operation> {
        [solomonar.server.Operation { name: "ReadMeter", request: solomonar.Message.element<ReadMeter>(), action: ACTION }]
    }
    fn perform(call: solomonar.server.Call) -> solomonar.server.Done fails { solomonar.server.Refusal } {
        let asked = call.read<ReadMeter>()?
        let text = std.sys.Fs.read_text(file) catch { _ => fail solomonar.server.refuse(.Receiver, "the readings are not available") }
        call.reply<ReadMeterResponse>(find(text, asked.serial)?)?
    }
}
```

`bind` takes the address and gives a handle that stops the server; `Server.run` answers until then, and
`Server.run_on_signals` also stops on SIGTERM and the like. [readings](../examples/readings/README.md) is the complete program.

With a WSDL, [wsdl2blood](../tools/wsdl2blood/README.md#a-service-of-your-own) writes all of this but what the operations do.

- `call.reply(value, headers)` takes blocks for the reply's Header too, each made with `as_header`.
- `call.accept()` is for an operation that has no reply: the client gets an empty 202.

## The WSDL

`Settings.wsdl` has the server send it to those who ask for the service's address with `?wsdl`:

```blood
wsdl: .Some(solomonar.server.Wsdl {
    file: std.sys.Fs.read("service.wsdl")?,
    imports: [("types/a.xsd", std.sys.Fs.read("types/a.xsd")?)],
})
```

- **Anybody can read it**, as no login protects it. Without the setting nothing is sent.
- **It is sent as it is.** Put the address that clients are to use in its `soap:address`; the server does not change it.
- `imports` are the files that it imports with a relative `schemaLocation`, and those that they import, each with its path from
  where the WSDL is. For a service at `/meters`, `types/a.xsd` is at `/types/a.xsd`, so a proxy has to let that through as well.
  A path with `..` is refused: put the files at or below the WSDL's place.
- `bind` fails with `BadWsdl` for a file that is no WSDL 1.1 or schema, so that a wrong one is not published by mistake.

## Logins

`Operation.login` says what the operation wants, and a layer of `solomonar.server.Logins` who may come in:

```blood
pub layer UsersFromFile(file: str): solomonar.server.Logins needs { std.sys.Fs } {
    fn check(attempt: solomonar.server.Attempt) -> bool fails { solomonar.server.Unavailable } { .. }
}
```

- `.Basic` is HTTP Basic. `.Token { kind: .Text }` and `.Token { kind: .Digest }` are a WS-Security UsernameToken, with a
  Timestamp in both directions unless `timestamp` is `false`. `.Open` is none, and `Logins.Nobody` the layer to provide
  when all are.
- `attempt.matches(password)` compares with the right password. `attempt.password()` gives the one sent, to compare with a
  hash; a digest has none, so it needs the passwords themselves kept.
- `call.user` tells the operation who it is. What that user may do is for the operation to say.
- **A nonce works once.** It is remembered for ten minutes, longer than any token with it is let in, and then forgotten. The
  memory is of one run of one server: after a restart, or on a second server, a token can be used again while it is fresh.
- **A password as text can be sent again by whoever sees it**, as can Basic. Only TLS helps against that.
- **Wrong passwords are limited**, to 20 for a user in 15 minutes (`Settings.wrong_passwords`). Then no login of that user
  works until the 15 minutes are over, not even a right one.
  - So whoever knows a user's name can lock that user out, and so can a client that still has the old password. If that is
    worse for you than the guesses, set a higher number, or 0 for no limit.
  - It counts by user and not by address, which Blood's HTTP server does not tell. One who tries a single password on many
    users is not stopped; a proxy in front can do that.
  - The count is of one run of one server, as with nonces.
  - Capitals make no other user for the count. A layer of `Logins` that takes still other spellings for the same user gives
    each of them guesses of its own, so compare names exactly.
- A login in a header of the service's own: name it in `Operation.headers`, read it with `call.header`, check it in the
  operation.

`Settings.certificate` turns TLS on. It is 1.3 only, and Blood calls it unaudited; without it, put a proxy with TLS in front.

## Limits

All in `Settings`:

| Setting | Default | What happens beyond it |
|---|---|---|
| `limits.max_bytes`, one message | 1 MiB | 413 |
| `workers`, operations at once | 16 | the next wait |
| `waiting`, requests that wait | 64 | 503 with `Retry-After`, as plain text |
| `connections` | 1000 | the next is closed without an answer |
| `request_ms`, for a request to arrive | 30 s, and no pause over 10 s | 408 |
| `drain_ms`, for answers after a stop | 10 s | the callers are cut off |
| `wrong_passwords` of a user in 15 minutes | 20 | 429 with `Retry-After` for Basic, a fault for a token |
| `nonces` remembered | 100,000 | a fault `Server` or `Receiver` |

Blood's HTTP server adds its own: 32 header lines and 8 KiB for all of them, and 16 MiB for a reply.

## What to know

- **Operations run on several threads**, 16 unless `Settings.workers` says otherwise. So their layer can need only what is
  `shareable`, which the compiler checks. `sql.Db` is not: open it inside the operation.
- **A trap in an operation ends the program**, and nothing stops an operation that hangs: a stop waits for it too. Give what it
  calls a time limit.
- **The caller sees all of a `Refusal`.** Put no secret and no detail of the inside in it.
- **The element in the Body says which operation is meant.** The action has to agree with it: in 1.1 it must be there,
  in 1.2 it may be left out.

## What it answers

| Request | Answer |
|---|---|
| another path, or not a POST | 404 or 405, from Blood's HTTP server |
| a GET with `?wsdl`, if `Settings.wsdl` is set | the WSDL |
| a body over `Settings.limits.max_bytes` (1 MiB) | 413, from the same |
| a content type that is not the envelope's | 415 |
| not well-formed, any DOCTYPE, or not an envelope | fault `Client` or `Sender` |
| an unknown element or action, or a request that does not fit its type | fault `Client` or `Sender` |
| the other SOAP version than the operation's | fault `VersionMismatch`, in the version that it knows |
| a header that must be understood | fault `MustUnderstand` |
| no login, or a wrong one, with Basic | 401 |
| too many wrong passwords for the user, with Basic | 429 |
| no login, or a wrong, old or repeated one, with a token | fault with a code of WS-Security, such as `FailedAuthentication` |

Faults have the status 500, but 400 for a `Sender` or a login in SOAP 1.2, as the specifications say.

**Some clients do not read a fault that comes with 400.** Apache CXF gives its caller only the status, unless
`org.apache.cxf.transport.process_fault_on_http_400` is `true` in its request context. The source of Microsoft's WCF client
takes no fault but with 500 either. SOAP 1.1 does not have this problem.
