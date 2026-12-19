import json
import os
import boto3
from decimal import Decimal

ddb = boto3.resource("dynamodb")
table = ddb.Table(os.environ["PRODUCTS_TABLE"])


def json_default(value):
    if isinstance(value, Decimal):
        return int(value) if value % 1 == 0 else float(value)
    raise TypeError(f"Unsupported type: {type(value)}")


def response(status, body):
    return {"statusCode": status, "headers": {"content-type": "application/json"}, "body": json.dumps(body, default=json_default)}


def lambda_handler(event, context):
    try:
        result = table.scan(Limit=100)
        return response(200, {"items": result.get("Items", []), "count": result.get("Count", 0)})
    except Exception as exc:
        print(f"products error: {exc}")
        return response(500, {"message": "Unable to load products"})
