# solomonar.server

A SOAP 1.1 and 1.2 server. It finds the operation, checks the message and writes replies and faults; the
operations are yours, and may use files, the network or a database.

**Not finished.** There is no login, no TLS, and no limit but the size of a message and the number of workers. Keep it on
loopback until there is. For a server that tests a client, take [soapserver](../tools/soapserver/README.md).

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

`bind` takes the address and gives a handle that stops the server; `Server.run` answers until then.
[readings](../examples/readings/README.md) is the complete program.

## What to know

- **Operations run on several threads**, 16 unless `Settings.workers` says otherwise. So their layer can need only what is
  `shareable`, which the compiler checks. `sql.Db` is not: open it inside the operation.
- **A trap in an operation ends the program**, and nothing stops an operation that hangs.
- **The caller sees all of a `Refusal`.** Put no secret and no detail of the inside in it.
- **The element in the Body says which operation is meant.** The action has to agree with it: in 1.1 it must be there,
  in 1.2 it may be left out.

## What it answers

| Request | Answer |
|---|---|
| another path, or not a POST | 404 or 405, from Blood's HTTP server |
| a body over `Settings.limits.max_bytes` (1 MiB) | 413, from the same |
| a content type that is not the envelope's | 415 |
| not well-formed, any DOCTYPE, or not an envelope | fault `Client` or `Sender` |
| an unknown element or action, or a request that does not fit its type | fault `Client` or `Sender` |
| the other SOAP version than the operation's | fault `VersionMismatch`, in the version that it knows |
| a header that must be understood | fault `MustUnderstand` |
| more requests than can wait | 503 as plain text, from Blood's HTTP server |

Faults have the status 500, but 400 for a `Sender` in SOAP 1.2, as the specifications say.
