
import json
import os
import boto3
from boto3.dynamodb.conditions import Key
from decimal import Decimal

table = boto3.resource("dynamodb").Table(os.environ["CART_TABLE"])


def default(value):
    if isinstance(value, Decimal):
        return int(value) if value % 1 == 0 else float(value)
    raise TypeError()


def response(status, body):
    return {
        "statusCode": status,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body, default=default)
    }


def lambda_handler(event, context):
    claims = (
        event.get("requestContext", {})
        .get("authorizer", {})
        .get("jwt", {})
        .get("claims", {})
    )

    user_id = claims.get("sub")

    if not user_id:
        return response(401, {"message": "Unauthorized"})

    method = event.get("requestContext", {}).get("http", {}).get("method", "GET")

    try:
        if method == "GET":
            result = table.query(
                KeyConditionExpression=Key("user_id").eq(user_id)
            )
            return response(200, {"items": result.get("Items", [])})

        if method == "POST":
            body = json.loads(event.get("body") or "{}")
            product_id = str(body.get("product_id", "")).strip()
            quantity = int(body.get("quantity", 1))

            if not product_id or quantity < 1 or quantity > 99:
                return response(
                    400,
                    {"message": "Provide product_id and quantity between 1 and 99"}
                )

            table.put_item(
                Item={
                    "user_id": user_id,
                    "product_id": product_id,
                    "quantity": quantity
                }
            )

            return response(
                200,
                {
                    "message": "Cart updated",
                    "product_id": product_id,
                    "quantity": quantity
                }
            )

        if method == "DELETE":
            body = json.loads(event.get("body") or "{}")
            product_id = str(body.get("product_id", "")).strip()

            if not product_id:
                return response(400, {"message": "product_id is required"})

            table.delete_item(
                Key={
                    "user_id": user_id,
                    "product_id": product_id
                }
            )

            return response(
                200,
                {"message": "Product removed from cart"}
            )

        return response(405, {"message": "Method not allowed"})

    except Exception as exc:
        print(f"cart error: {exc}")
        return response(500, {"message": "Unable to process cart request"})
