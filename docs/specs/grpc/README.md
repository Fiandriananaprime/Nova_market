# gRPC Contracts

The canonical protobuf definitions live only in `nova_grpc/proto` and are
published through `@Fiandriananaprime/nova_grpc` (current version `0.6.1`,
with `proto-baseline.json` enforcing backwards compatibility).

TypeScript services resolve proto files from the shared package. They must not
keep local copies. The Java services (`Nova_order_service`,
`Nova_delivery_service`) generate their stubs from the canonical definitions;
their build-time copies must stay byte-identical with `nova_grpc/proto`.

No protobuf contract snapshots are stored in this repository. Validate the
canonical contracts with:

```bash
python scripts/validation/validate_specs.py
```

See the `nova_grpc` README for the list of services and messages.
