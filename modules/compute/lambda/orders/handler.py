
import json
import os
import uuid
from datetime import datetime, timezone
from decimal import Decimal
import boto3
from boto3.dynamodb.conditions import Key

ddb = boto3.resource("dynamodb")
orders_table = ddb.Table(os.environ["ORDERS_TABLE"])
products_table = ddb.Table(os.environ["PRODUCTS_TABLE"])
sqs = boto3.client("sqs")


def json_default(value):
    if isinstance(value, Decimal):
        return int(value) if value % 1 == 0 else float(value)
    raise TypeError(f"Unsupported type: {type(value)}")


def response(status, body):
    return {
        "statusCode": status,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body, default=json_default)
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
            result = orders_table.query(
                IndexName="user-orders-index",
                KeyConditionExpression=Key("user_id").eq(user_id),
                ScanIndexForward=False
            )

            return response(200, {"items": result.get("Items", [])})

        if method == "POST":
            body = json.loads(event.get("body") or "{}")
            requested_items = body.get("items", [])

            if not isinstance(requested_items, list) or not requested_items:
                return response(400, {"message": "Order must contain items"})

            if len(requested_items) > 50:
                return response(400, {"message": "Too many items in one order"})

            order_items = []
            total = Decimal("0")

    
            for requested in requested_items:
                if not isinstance(requested, dict):
                    return response(400, {"message": "Invalid order item"})

                product_id = str(requested.get("product_id", "")).strip()

                try:
                    quantity = int(requested.get("quantity", 0))
                except (TypeError, ValueError):
                    return response(400, {"message": "Invalid product quantity"})

                if not product_id or quantity < 1 or quantity > 99:
                    return response(400, {"message": "Invalid product or quantity"})

                product_result = products_table.get_item(
                    Key={"product_id": product_id}
                )

                product = product_result.get("Item")

                if not product:
                    return response(
                        400,
                        {"message": f"Product {product_id} is unavailable"}
                    )

                price = Decimal(str(product.get("price", "0")))

                if price <= 0:
                    return response(400, {"message": "Invalid product price"})

                subtotal = price * quantity
                total += subtotal

                order_items.append({
                    "product_id": product_id,
                    "name": product.get("name", "Product"),
                    "quantity": quantity,
                    "price": price,
                    "subtotal": subtotal
                })

                

            order_id = str(uuid.uuid4())
            created_at = datetime.now(timezone.utc).isoformat()

            order = {
                "order_id": order_id,
                "user_id": user_id,
                "items": order_items,
                "total": total,
                "status": "PENDING",
                "created_at": created_at
            }

            orders_table.put_item(Item=order)

            sqs.send_message(
                QueueUrl=os.environ["ORDERS_QUEUE_URL"],
                MessageBody=json.dumps({
                    "order_id": order_id,
                    "user_id": user_id
                })
            )

            return response(
                202,
                {
                    "order_id": order_id,
                    "total": total,
                    "status": "PENDING",
                    "message": "Order accepted for processing"
                }
            )

        return response(405, {"message": "Method not allowed"})

    except Exception as exc:
        print(f"order error: {exc}")
        return response(500, {"message": "Unable to process order"})
