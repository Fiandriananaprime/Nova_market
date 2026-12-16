# AsyncAPI Specification Status

`novamarket-asyncapi.yaml` is present in the infrastructure repository as a
user-supplied specification. It has deliberately been left unchanged. This
infrastructure change does not claim that its exchanges,
queues, routing keys, producers, consumers, retry behavior, or dead-letter
handling have been verified against every service.

The contract must remain marked as unimplemented until each declared
communication path is checked against its owning service. Do not treat
presence of the file as proof that the ecosystem has a fully implemented or
validated AsyncAPI contract.
