# solomonar

A generic SOAP 1.1 and 1.2 client library in [Blood](https://blood-lang.org), meant to serve
unrelated endpoints from one small runtime.

In Romanian folklore the solomonar is a wandering scholar who carries a book of spells and rides
the balaur, a dragon. Here the balaur is SOAP.

**Status:** v0.4 ([changes](CHANGELOG.md)). The API can still change in 0.x. `call` sends a
typed request over SOAP 1.1 or 1.2, with HTTP Basic or a WS-Security UsernameToken, and returns a typed
reply or an error that says what went wrong and whether the server may have acted. It has worked
against two real servers, both public test services: [numbers](examples/numbers/README.md) and
[vies](examples/vies/README.md). Neither has a login. Logins are tested against
[our own server](tools/soapserver/README.md), and WSS4J, the Java library for WS-Security, accepts them; no real
service has been asked yet.

```blood
let endpoint = solomonar.Endpoint { url: "https://meters.example/soap", version: .V11 }
let reply = solomonar.call<GetMeter, GetMeterReply>(endpoint, "urn:GetMeter", request)?
```

[wsdl2blood](tools/wsdl2blood/README.md) writes the types and calls from a WSDL, or a server to try
them against. By hand, most message types need only their names in XML:

```blood
@derive(solomonar.Xml)
@solomonar.Xml(ns: "urn:example:meters")
pub struct GetMeter {
    @solomonar.Xml(name: "Serial") pub serial: str
    @solomonar.Xml(name: "Since") pub since: Option<solomonar.DateTime>
}

impl solomonar.Message for GetMeter {
    fn element() -> solomonar.Name { solomonar.Name { uri: "urn:example:meters", local: "GetMeter" } }
}
```

[solomonar.server](server/README.md), which is new, is the other side: it answers SOAP calls with operations of your
own, with logins, limits and TLS.

The caller provides `http.Client`; [vies](examples/vies/main.blood) is a small complete program.

## Using it

In the `package.blood` of a program. Blood wants each package's access to the system allowed by name, also that of
the HTTP client's own dependencies:

```blood
Package {
    name: "app"
    entry: "app.main"
    toolchain: "0.0.30"
    caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler, .Stdio]
    deps: [
        Dep {
            name: "solomonar"
            source: .Git { url: "https://github.com/aoprisan/solomonar.git", tag: "v0.4.2" }
            caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler]
        }
        Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Dep { name: "tls", source: .Blood, caps: [.Fs] }
    ]
    grants: [
        Grant { via: ["http", "schedule"], source: .Blood, caps: [.Clock] }
        Grant { via: ["http", "tls.io"], source: .Blood, caps: [.Fs, .Net] }
    ]
}
```

Then run `blood pkg lock`. Types with an `xs:decimal` also need `Dep { name: "decimal", source: .Blood }`.

**To try it against a server on your own machine**, let Blood's HTTP client use plain HTTP and private addresses. It refuses
both unless told, with `RequestError.Insecure` or `RequestError.PrivateAddress`. Only for tests, as a password would go out
unprotected:

```blood
http.Client.Reactor(http.ClientReactorConfig.default().with_allow_http(true).with_allow_private_ips(true))
```

## Working on it

Needs Blood 0.0.30 (pinned in `workspace.blood`), Clang 16+ (18+ on Linux arm64), `openssl` for the tests, and [just](https://just.systems).
`just ci` runs `check`, `test` and `lint`; a change is done when all three pass.
GitHub runs the same for every pull request.

- [docs/FINDINGS.md](docs/FINDINGS.md): what the toolchain really does, and how it was checked
- [docs/ENDPOINTS.md](docs/ENDPOINTS.md): the endpoint inventory
- [fixtures/](fixtures/README.md): what to add, and what to redact first

## Licence

[MIT](LICENSE)
