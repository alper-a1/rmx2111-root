# mtkclient preloader handshake patch

Applies to [bkerler/mtkclient](https://github.com/bkerler/mtkclient) at commit
`f591dcffa90684ea6e6973c373dd06a8a0a5c640` (v2.1.4).

The OPLUS/Realme preloader (`22d9:0006`) does **not** speak the BROM lockstep
handshake that stock mtkclient expects:

- it emits an ASCII `READY` banner on connect;
- it answers an unexpected byte with `byte + 1` and resyncs to position 0;
- it needs the `A0 0A 50 05` burst sent as one pipeline, not byte-by-byte;
- the reply is the inverted burst `5F F5 AF FA`, which may not start at the
  expected offset.

The patch:

1. polls for the device every 50 ms instead of 2 s;
2. dispatches on PID in `run_handshake()` (so `22d9:0006` uses the preloader
   path);
3. adds `run_preloader_handshake()`: drains the banner with 512-byte reads,
   sends the burst, and searches the returned stream for `5F F5 AF FA`;
4. makes `handshake()` run the handshake even when the DA has already claimed
   the USB interface (`self.cdc.connected`).

Apply from the mtkclient repository root:

```sh
git apply /path/to/mtkclient-preloader-handshake.patch
```

The patched `mtkclient/Library/Port.py` SHA-256 on the tested unit is
`4c0c862635e6264aab14f82d979b330798b257b6685b527fb70d549971d73ace`.

License: **GPL-3.0**, as a derivative of mtkclient. The rest of this
repository's original scripts are MIT; the guide text is CC BY-SA 4.0.
