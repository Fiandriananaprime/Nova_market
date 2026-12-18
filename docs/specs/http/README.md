# HTTP API Specifications

The canonical HTTP contracts live only in the owning repositories:

| API | Canonical source |
|---|---|
| Public API Gateway | `NovaApiGateway/openapi.yaml` |
| Authentication | `nova_auth_service/openapi.yaml` |
| User | `Nova_user_service/openapi.yaml` |
| Product | `Nova_product_service/openapi.yaml` |
| Store | `Nova_store_service/openapi.yaml` |
| Order | `Nova_order_service/openapi.yaml` |
| Payment | `Nova_payment_service/openapi.yaml` |
| Delivery | `Nova_delivery_service/openapi.yaml` |
| Notification | `Nova_notification_service/openapi.yaml` |
| Admin | `nova_admin_service/openapi.yaml` |

The gateway contract is the source used to generate the shared TypeScript
types in `@Fiandriananaprime/nova_api_type`. No OpenAPI snapshots are stored in
this repository. Validate the canonical contracts with:

```bash
python scripts/validation/validate_specs.py
```
