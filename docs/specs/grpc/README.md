# gRPC Contract Snapshots

Proto files were copied from the owning local repositories on **2026-12-16**,
preserving their source paths. The snapshot layout intentionally keeps
same-named files from different services separate because some definitions
differ.

| Source | Snapshot directory |
|---|---|
| `nova_grpc/proto` | [nova_grpc/proto](./nova_grpc/proto/) |
| `Nova_store_service/src/client/grpc/proto` | [Nova_store_service](./Nova_store_service/src/client/grpc/proto/) |
| `Nova_order_service/proto` | [Nova_order_service](./Nova_order_service/proto/) |
| `nova_admin_service/src/grpc/proto` | [nova_admin_service](./nova_admin_service/src/grpc/proto/) |
| `Nova_product_service/src/client/grpc/proto` | [Nova_product_service](./Nova_product_service/src/client/grpc/proto/) |
| `Nova_user_service/src/client/grpc/proto` | [Nova_user_service](./Nova_user_service/src/client/grpc/proto/) |
| `Nova_delivery_service/src/main/proto` | [Nova_delivery_service](./Nova_delivery_service/src/main/proto/) |

`seller.proto` in the Store and Admin services and `category-spec.proto` in
the Store and Product services were byte-identical at synchronization time.
The `user-details.proto` files were not identical across services. No
canonical replacement or compatibility change was made; service owners remain
authoritative for their copies.
