#!/usr/bin/env python3
"""Statically validate centralized HTTP, AsyncAPI and gRPC specification snapshots.

This does not prove runtime behavior. It checks YAML syntax, OpenAPI structure,
local $ref targets, basic OpenAPI operation completeness, protobuf syntax
markers/imports, and detects drift against local source repositories.
"""
from __future__ import annotations

import hashlib
import json
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    print("ERROR: PyYAML is required to validate YAML specifications.", file=sys.stderr)
    sys.exit(2)

INFRA_ROOT = Path(__file__).resolve().parents[2]
WORKSPACE_ROOT = INFRA_ROOT.parent
SPEC_ROOT = INFRA_ROOT / "docs" / "specs"

errors: list[str] = []
warnings: list[str] = []


def local_ref_target(document: dict, ref: str):
    if not ref.startswith("#/"):
        return True
    current = document
    for token in ref[2:].split("/"):
        token = token.replace("~1", "/").replace("~0", "~")
        if not isinstance(current, dict) or token not in current:
            return False
        current = current[token]
    return True


def validate_openapi(path: Path) -> None:
    try:
        doc = yaml.safe_load(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        errors.append(f"{path.name}: YAML parse failed: {exc}")
        return
    if not isinstance(doc, dict):
        errors.append(f"{path.name}: top-level document is not an object")
        return
    version = str(doc.get("openapi", ""))
    if not version.startswith("3."):
        errors.append(f"{path.name}: unsupported or missing openapi version: {version!r}")
    if not isinstance(doc.get("info"), dict) or not doc["info"].get("title"):
        errors.append(f"{path.name}: info.title is required")
    paths = doc.get("paths")
    if not isinstance(paths, dict) or not paths:
        errors.append(f"{path.name}: no paths declared")
        return
    operation_ids: dict[str, list[str]] = {}
    operation_count = 0
    missing_responses = 0
    http_methods = {"get", "put", "post", "delete", "options", "head", "patch", "trace"}
    for route, methods in paths.items():
        if not isinstance(methods, dict):
            errors.append(f"{path.name}: path {route} is not an object")
            continue
        for method, operation in methods.items():
            if method.lower() not in http_methods:
                continue
            operation_count += 1
            if not isinstance(operation, dict):
                errors.append(f"{path.name}: {method.upper()} {route} operation is not an object")
                continue
            if not operation.get("responses"):
                missing_responses += 1
            op_id = operation.get("operationId")
            if op_id:
                operation_ids.setdefault(op_id, []).append(f"{method.upper()} {route}")
    if missing_responses:
        warnings.append(f"{path.name}: {missing_responses} operation(s) without responses")

    def walk(node, trail="$"):
        if isinstance(node, dict):
            ref = node.get("$ref")
            if isinstance(ref, str) and not local_ref_target(doc, ref):
                errors.append(f"{path.name}: unresolved local $ref {ref} at {trail}")
            for key, value in node.items():
                walk(value, f"{trail}.{key}")
        elif isinstance(node, list):
            for index, value in enumerate(node):
                walk(value, f"{trail}[{index}]")

    walk(doc)
    duplicate_map = {k: v for k, v in operation_ids.items() if len(v) > 1}
    if duplicate_map:
        warnings.append(f"{path.name}: duplicate operationIds: {', '.join(sorted(duplicate_map))}")
    print(f"OPENAPI {path.name}: version={version}, paths={len(paths)}, operations={operation_count}")


def validate_asyncapi(path: Path) -> None:
    try:
        doc = yaml.safe_load(path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        errors.append(f"{path.name}: YAML parse failed: {exc}")
        return
    if not isinstance(doc, dict):
        errors.append(f"{path.name}: top-level document is not an object")
        return
    if "asyncapi" not in doc:
        warnings.append(f"{path.name}: no asyncapi version field")
    channels = doc.get("channels") or {}
    print(f"ASYNCAPI {path.name}: asyncapi={doc.get('asyncapi')}, channels={len(channels) if isinstance(channels, dict) else 'n/a'}")
    print("ASYNCAPI status: preserved user-supplied, NOT validated/implemented against services (by instruction).")


def validate_protos() -> None:
    proto_root = SPEC_ROOT / "grpc"
    proto_files = sorted(proto_root.rglob("*.proto"))
    if not proto_files:
        errors.append("No .proto files found under docs/specs/grpc")
        return
    for path in proto_files:
        text = path.read_text(encoding="utf-8", errors="replace")
        rel = path.relative_to(proto_root)
        if "syntax" not in text:
            warnings.append(f"{rel}: missing syntax declaration")
        if not re.search(r"^\s*(service|message|enum)\s+\w+", text, re.M):
            warnings.append(f"{rel}: no service/message/enum declarations found")
        for line_no, line in enumerate(text.splitlines(), 1):
            match = re.match(r'\s*import\s+(?:public\s+|weak\s+)?"([^"]+)";', line)
            if not match:
                continue
            imported = match.group(1)
            if imported.startswith("google/protobuf/"):
                continue
            target = path.parent / imported
            if not target.exists():
                warnings.append(f"{rel}:{line_no}: import not present in snapshot directory: {imported}")
        services = len(re.findall(r"^\s*service\s+\w+", text, re.M))
        rpcs = len(re.findall(r"^\s*rpc\s+\w+", text, re.M))
        print(f"PROTO {rel}: services={services}, rpcs={rpcs}")


def check_http_snapshot_sync() -> None:
    http_dir = SPEC_ROOT / "http"
    # Compare every snapshot whose owning repository exposes a local openapi.yaml.
    snapshot_to_repo = {
        "Nova-api-gateway-openapi.yaml": "NovaApiGateway",
        "nova-auth-service-openapi.yaml": "nova_auth_service",
        "Nova_user_service-openapi.yaml": "Nova_user_service",
        "Nova_product_service-openapi.yaml": "Nova_product_service",
        "Nova_store_service-openapi.yaml": "Nova_store_service",
        "Nova_order_service-openapi.yaml": "Nova_order_service",
        "Nova_payment_service-openapi.yaml": "Nova_payment_service",
        "Nova_delivery_service-openapi.yaml": "Nova_delivery_service",
        "Nova_notification_service-openapi.yaml": "Nova_notification_service",
        "nova_admin_service-openapi.yaml": "nova_admin_service",
    }
    for snapshot_name, repo_dir in snapshot_to_repo.items():
        snapshot = http_dir / snapshot_name
        source = WORKSPACE_ROOT / repo_dir / "openapi.yaml"
        if snapshot.exists() and source.exists():
            if snapshot.read_bytes() != source.read_bytes():
                warnings.append(f"HTTP snapshot drift: {snapshot_name} differs from {repo_dir}/openapi.yaml")


def check_proto_snapshot_sync() -> None:
    proto_root = SPEC_ROOT / "grpc"
    source_map = {
        "nova_grpc/proto": WORKSPACE_ROOT / "nova_grpc" / "proto",
        "Nova_store_service/src/client/grpc/proto": WORKSPACE_ROOT / "Nova_store_service" / "src" / "client" / "grpc" / "proto",
        "Nova_order_service/proto": WORKSPACE_ROOT / "Nova_order_service" / "proto",
        "nova_admin_service/src/grpc/proto": WORKSPACE_ROOT / "nova_admin_service" / "src" / "grpc" / "proto",
        "Nova_product_service/src/client/grpc/proto": WORKSPACE_ROOT / "Nova_product_service" / "src" / "client" / "grpc" / "proto",
        "Nova_user_service/src/client/grpc/proto": WORKSPACE_ROOT / "Nova_user_service" / "src" / "client" / "grpc" / "proto",
        "Nova_delivery_service/src/main/proto": WORKSPACE_ROOT / "Nova_delivery_service" / "src" / "main" / "proto",
    }
    for snapshot_rel, source_dir in source_map.items():
        snapshot_dir = proto_root / snapshot_rel
        if not snapshot_dir.exists():
            errors.append(f"Missing gRPC snapshot directory: {snapshot_rel}")
            continue
        if not source_dir.exists():
            warnings.append(f"Source proto directory absent for drift check: {source_dir}")
            continue
        for source in source_dir.rglob("*.proto"):
            relative = source.relative_to(source_dir)
            snapshot = snapshot_dir / relative
            if not snapshot.exists():
                warnings.append(f"gRPC snapshot missing {snapshot_rel}/{relative}")
            elif snapshot.read_bytes() != source.read_bytes():
                warnings.append(f"gRPC snapshot drift: {snapshot_rel}/{relative}")


def main() -> int:
    http_dir = SPEC_ROOT / "http"
    openapi_files = sorted(http_dir.glob("*.yaml")) + sorted(http_dir.glob("*.yml"))
    if not openapi_files:
        errors.append("No OpenAPI files found under docs/specs/http")
    for path in openapi_files:
        validate_openapi(path)
    asyncapi_file = INFRA_ROOT / "novamarket-asyncapi.yaml"
    if asyncapi_file.exists():
        validate_asyncapi(asyncapi_file)
    else:
        errors.append("novamarket-asyncapi.yaml is missing")
    validate_protos()
    check_http_snapshot_sync()
    check_proto_snapshot_sync()
    for warning in warnings:
        print(f"WARNING: {warning}", file=sys.stderr)
    for error_item in errors:
        print(f"ERROR: {error_item}", file=sys.stderr)
    print(f"Specification validation: {len(openapi_files)} OpenAPI files, 1 AsyncAPI file, {len(list((SPEC_ROOT / 'grpc').rglob('*.proto')))} proto files; {len(errors)} error(s), {len(warnings)} warning(s).")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
