# readings

A made-up service on [solomonar.server](../../server/README.md), written by hand: one operation, `ReadMeter`, that looks
a meter up in a file. The file is read anew for each request.

```sh
printf 'A-1 1234.50\n' > readings.txt
blood run readings.main -- 127.0.0.1 8080 readings.txt
```

```sh
curl http://127.0.0.1:8080/readings -H 'Content-Type: text/xml' -H 'SOAPAction: "urn:example:readings:ReadMeter"' -d \
  '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>
     <ReadMeter xmlns="urn:example:readings"><Serial>A-1</Serial></ReadMeter></s:Body></s:Envelope>'
```

`0.0.0.0` instead of `127.0.0.1` lets other machines in. There is no login and no TLS, so only try that with made-up data.
The test calls it with solomonar's own client, in both SOAP versions.
