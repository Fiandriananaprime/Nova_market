#!/usr/bin/env python3
"""Statically validate canonical HTTP, AsyncAPI and gRPC contracts.

Contracts are not copied into this repository. HTTP contracts are validated
from each owning repository's openapi.yaml (gateway in NovaApiGateway and the
public service contracts in their service repositories). gRPC contracts are
validated from nova_grpc/proto. This checks YAML syntax, OpenAPI structure,
local $ref targets, operation completeness, and protobuf imports, but does not
prove runtime behavior.
"""
from __future__ import annotations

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
PROTO_ROOT = WORKSPACE_ROOT / "nova_grpc" / "proto"
HTTP_SOURCES = [
    WORKSPACE_ROOT / "NovaApiGateway" / "openapi.yaml",
    WORKSPACE_ROOT / "nova_auth_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_user_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_product_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_store_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_order_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_payment_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_delivery_service" / "openapi.yaml",
    WORKSPACE_ROOT / "Nova_notification_service" / "openapi.yaml",
    WORKSPACE_ROOT / "nova_admin_service" / "openapi.yaml",
]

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
        errors.append(f"{path}: YAML parse failed: {exc}")
        return
    if not isinstance(doc, dict):
        errors.append(f"{path}: top-level document is not an object")
        return
    version = str(doc.get("openapi", ""))
    if not version.startswith("3."):
        errors.append(f"{path}: unsupported or missing openapi version: {version!r}")
    if not isinstance(doc.get("info"), dict) or not doc["info"].get("title"):
        errors.append(f"{path}: info.title is required")
    paths = doc.get("paths")
    if not isinstance(paths, dict) or not paths:
        errors.append(f"{path}: no paths declared")
        return
    operation_ids: dict[str, list[str]] = {}
    operation_count = 0
    missing_responses = 0
    http_methods = {"get", "put", "post", "delete", "options", "head", "patch", "trace"}
    for route, methods in paths.items():
        if not isinstance(methods, dict):
            errors.append(f"{path}: path {route} is not an object")
            continue
        for method, operation in methods.items():
            if method.lower() not in http_methods:
                continue
            operation_count += 1
            if not isinstance(operation, dict):
                errors.append(f"{path}: {method.upper()} {route} operation is not an object")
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
    print(f"OPENAPI {path}: version={version}, paths={len(paths)}, operations={operation_count}")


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


def validate_protos() -> int:
    proto_files = sorted(PROTO_ROOT.rglob("*.proto")) if PROTO_ROOT.exists() else []
    if not proto_files:
        errors.append(f"No .proto files found under {PROTO_ROOT}")
        return 0
    for path in proto_files:
        text = path.read_text(encoding="utf-8", errors="replace")
        rel = path.relative_to(PROTO_ROOT)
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
                warnings.append(f"{rel}:{line_no}: import not present in canonical proto directory: {imported}")
        services = len(re.findall(r"^\s*service\s+\w+", text, re.M))
        rpcs = len(re.findall(r"^\s*rpc\s+\w+", text, re.M))
        print(f"PROTO {rel}: services={services}, rpcs={rpcs}")
    return len(proto_files)


def main() -> int:
    openapi_files = [path for path in HTTP_SOURCES if path.exists()]
    if not openapi_files:
        errors.append("No canonical OpenAPI files found in the workspace")
    for path in openapi_files:
        validate_openapi(path)
    asyncapi_file = INFRA_ROOT / "novamarket-asyncapi.yaml"
    if asyncapi_file.exists():
        validate_asyncapi(asyncapi_file)
    else:
        errors.append("novamarket-asyncapi.yaml is missing")
    proto_count = validate_protos()
    for warning in warnings:
        print(f"WARNING: {warning}", file=sys.stderr)
    for error_item in errors:
        print(f"ERROR: {error_item}", file=sys.stderr)
    print(f"Specification validation: {len(openapi_files)} OpenAPI files, 1 AsyncAPI file, {proto_count} proto files; {len(errors)} error(s), {len(warnings)} warning(s).")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
