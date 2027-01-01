# wsdl2blood

Writes the types and calls of a WSDL 1.1 file, ready to compile with solomonar:

```sh
blood run wsdl2blood.main -- service.wsdl my.namespace > codec.blood
blood run wsdl2blood.main -- service.wsdl my.namespace OneOperation Another
blood run wsdl2blood.main -- --list service.wsdl
```

`--list` shows the operations, and for each that cannot be written why not. Name the others to get those.

With `--server` it writes the other end, a [stand-in](#stand-ins).

It reads document/literal over SOAP 1.1 or 1.2, and of XML Schema: sequences of elements (optional,
nillable, repeated, nested), choices, references to elements and groups, attributes, types that extend others, the scalars
solomonar has, enumerations, and other restrictions. A rule that the code cannot check, such as a pattern, becomes a
`Not checked:` comment on the field.

- **SOAP headers:** an operation that takes one gets a `header` parameter. For several it is `headers`, a struct with a
  field for each.
- **Headers of a reply:** the function gives a `solomonar.Answer`, with the reply in `value`.
  `answer.headers.find_as<Session>()` reads one, and is `.None` if the server did not send it.
- **Policy:** exactly one is known, HTTPS with a user name, a password and a timestamp. The comment on each
  call under it says how to set `auth`.
- **Schemas in other files** are read when the import is a relative path to an `.xsd`. Nothing is fetched.
- **Passwords:** a text named like one is a `std.Redacted<str>`, which is not printed. A type with one inside
  has no `==`.
- **Extended types:** a struct has the fields of the types that its own extends, first. Where others extend the type of
  an element, they may take its place and say so with `xsi:type`. The field is an enum then, such as `AnyStop`, with a
  variant for each that is not abstract. One that cannot be written is left out, and the comment says why.
- **Anything at all:** an `xs:anyType`, or a type that is only an optional `xs:any`, such as .NET's time zones, is a
  `solomonar.Fragment`: the element as it came. `open()` gives its children, and `texts()` all the text in it, which is
  often enough to read the errors that a service found.
- **A choice** is an enum with the elements as variants, in a field called `choice`, then `choice2`. One that may come
  many times is a `Vec`, which keeps the order. Not read: a choice between whole sequences.
- **Attributes** are fields after the elements. One that has the name of an element gets `_attr` behind it. A default or
  fixed value is in the field's comment; an attribute that is missing is `.None`, not its default.
- **Text with attributes** (`<Weight unit="kg">7</Weight>`) is a struct with the text in `value`.
- **Left as text:** `xs:time`, `xs:duration`, `xs:token`, `xs:anyURI`, `xs:hexBinary` and the like are a `str`, and the
  field's comment says which. What is in it is for you to read.
- **Lists, unions and enumerations of numbers** are what they are made of, a list or union as a `str`, and the comment
  says what may be in it.
- **Defaults of elements** are in the comment. They stand for an element that is there but empty. In a `str` that is `""`;
  in any other type it is an error, so loosen the type by hand if a service sends it.
- **An operation without a reply** (one-way) is a function without a result, made with `solomonar.send`. That it does not
  fail means only that the server took the message.
- **An `xs:any` after other elements** is a `Vec<solomonar.Fragment>` called `others`, marked `rest: true`. So is the data
  of a .NET `DataSet`, whose schema is a `Fragment` too. Attributes that an `anyAttribute` allows are not read.
- **`xs:all`**, elements in any order, is a struct marked `any_order: true`.
- **`xs:integer`** is an `i64`; a longer number in a reply is an error.

Anything else stops it, with the place and the reason, and no code is written: rpc or encoded style, an `any` before other elements, attributes with a namespace by `form`, other restrictions of types, and any other WS-Policy or WS-Addressing rule. Unused parts of a schema do not matter, and naming operations leaves out the rest.

- **Declared faults** become types, named above the function. `fault.detail_as<ParcelRefused>()` reads one. It is an
  `Option`, as a server can always give another fault. A fault that cannot be written does not stand in the way of its
  operation; the comment says why.
- A server may not keep to its own schema. Loosen the type by hand when a reply shows it.

## Stand-ins

```bash
blood run wsdl2blood.main -- --server service.wsdl my.namespace > main.blood
```

This is a program on [soapserver](../soapserver/README.md) that knows every operation and answers each with a sample
of the right shape. [valves](../valves/main.blood) is one. Edit the `on_` functions to answer something else, or to
refuse. Writing it anew loses these edits.

- A login that the policy asks for is checked, with the made-up user `user` and password `password`. The policy's
  HTTPS is not insisted on.
- Samples keep to lengths, lowest values, enumerations and .NET's pattern for GUIDs. Where another pattern has to
  fit, a comment says so.
- It follows the WSDL, and a real service may not. It shares its types with the calls that wsdl2blood writes, so a
  wrong name there would go unnoticed between the two.

**For a WSDL that is not public**, keep everything outside this repository, so that none of it is committed by
accident. In a folder of your own, next to a clone of solomonar, put a `workspace.blood`:

```blood
Workspace {
    members: ["solomonar", "solomonar/tools/*", "standin"]
    toolchain: "0.0.28"
    grants: [Grant { via: ["http", "schedule"], source: .Blood, caps: [.Clock] }]
}
```

Then make the folder `standin`:

```bash
mkdir standin && sed 's/valves/standin/g' solomonar/tools/valves/package.blood > standin/package.blood
```

```bash
(cd solomonar && blood run wsdl2blood.main -- --server ../service.wsdl standin) > standin/main.blood
```

```bash
blood pkg lock && blood run standin.main -- 8080
```
