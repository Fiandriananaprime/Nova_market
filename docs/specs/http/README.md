# HTTP API Specification Snapshots

The following service OpenAPI files were copied from their owning repositories
on **2026-12-16**. Their source declarations are OpenAPI **3.0.3**, not 3.1.
They are snapshots, not a merged or validated guarantee of runtime behavior.
No version conversion was performed because that could change schema meaning.

| API | Source repository | Snapshot |
|---|---|---|
| Public API Gateway | [Nova-api-gateway](https://github.com/Fiandriananaprime/Nova-api-gateway) | [openapi.yaml](./Nova-api-gateway-openapi.yaml) |
| Authentication | [nova-auth-service](https://github.com/Fiandriananaprime/nova-auth-service) | [openapi.yaml](./nova-auth-service-openapi.yaml) |
| User | [Nova_user_service](https://github.com/Fiandriananaprime/Nova_user_service) | [openapi.yaml](./Nova_user_service-openapi.yaml) |
| Product | [Nova_product_service](https://github.com/Fiandriananaprime/Nova_product_service) | [openapi.yaml](./Nova_product_service-openapi.yaml) |
| Store | [Nova_store_service](https://github.com/Fiandriananaprime/Nova_store_service) | [openapi.yaml](./Nova_store_service-openapi.yaml) |
| Order | [Nova_order_service](https://github.com/Fiandriananaprime/Nova_order_service) | [openapi.yaml](./Nova_order_service-openapi.yaml) |
| Payment | [Nova_payment_service](https://github.com/Fiandriananaprime/Nova_payment_service) | [openapi.yaml](./Nova_payment_service-openapi.yaml) |
| Delivery | [Nova_delivery_service](https://github.com/Fiandriananaprime/Nova_delivery_service) | [openapi.yaml](./Nova_delivery_service-openapi.yaml) |
| Notification | [Nova_notification_service](https://github.com/Fiandriananaprime/Nova_notification_service) | [openapi.yaml](./Nova_notification_service-openapi.yaml) |
| Admin | [nova_admin_service](https://github.com/Fiandriananaprime/nova_admin_service) | [openapi.yaml](./nova_admin_service-openapi.yaml) |

These specs have not been compared endpoint-by-endpoint with the gateway proxy
and executable handlers in this change. Treat service-internal paths as
internal unless the gateway exposes them.
