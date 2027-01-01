# readings

A made-up service on [solomonar.server](../../server/README.md), written by hand: one operation, `ReadMeter`, that looks
a meter up in a file. Users are in another. Both files are read anew for each request.

```sh
printf 'A-1 1234.50\n' > readings.txt
printf 'ana made-up\n' > users.txt
blood run readings.main -- 127.0.0.1 8080 readings.txt users.txt
```

```sh
curl -u ana:made-up http://127.0.0.1:8080/readings -H 'Content-Type: text/xml' -H 'SOAPAction: "urn:example:readings:ReadMeter"' -d \
  '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>
     <ReadMeter xmlns="urn:example:readings"><Serial>A-1</Serial></ReadMeter></s:Body></s:Envelope>'
```

With a certificate, its key and the host name as three more arguments it speaks HTTPS. `0.0.0.0` instead of `127.0.0.1` lets
other machines in; do that only with HTTPS, or the password can be read on the way. Ctrl-C or SIGTERM stops it, once the
running requests have their answers.

The passwords are in the file as they are, to keep the example short. The test calls it with solomonar's own client, in
both SOAP versions.
