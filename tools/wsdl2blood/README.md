# wsdl2blood

Writes the types and calls of a WSDL 1.1 file, ready to compile with solomonar:

```sh
blood run wsdl2blood.main -- service.wsdl my.namespace > codec.blood
blood run wsdl2blood.main -- service.wsdl my.namespace OneOperation Another
```

It reads document/literal over SOAP 1.1 or 1.2, and of XML Schema: sequences of elements (optional,
nillable, repeated, nested), the scalars solomonar has, enumerations, and other restrictions. A rule that
the code cannot check, such as a pattern, becomes a `Not checked:` comment on the field.

- **SOAP header:** an operation that takes one gets a `header` parameter.
- **Policy:** exactly one is known, HTTPS with a user name, a password and a timestamp. The comment on each
  call under it says how to set `auth`.
- **Schemas in other files** are read when the import is a relative path to an `.xsd`. Nothing is fetched.
- **Passwords:** a text named like one is a `std.Redacted<str>`, which is not printed. A type with one inside
  has no `==`.
- **`xs:integer`** is an `i64`; a longer number in a reply is an error.

Anything else stops it, with the place and the reason, and no code is written: rpc or encoded style, headers
in replies, `choice`, `all`, `any`, attributes, extensions, defaults, one-way calls, and any other WS-Policy
or WS-Addressing rule. Unused parts of a schema do not matter, and naming operations leaves out the rest.

- Declared faults are not turned into types. `Fault.detail` has their XML.
- A server may not keep to its own schema. Loosen the type by hand when a reply shows it.
