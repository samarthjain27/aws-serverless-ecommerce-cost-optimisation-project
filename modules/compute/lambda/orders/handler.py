import json
import os
import uuid
from datetime import datetime, timezone
import boto3

ddb = boto3.resource("dynamodb")
table = ddb.Table(os.environ["ORDERS_TABLE"])
sqs = boto3.client("sqs")


def response(status, body):
    return {"statusCode": status, "headers": {"content-type": "application/json"}, "body": json.dumps(body)}


def lambda_handler(event, context):
    claims = event.get("requestContext", {}).get("authorizer", {}).get("jwt", {}).get("claims", {})
    user_id = claims.get("sub")
    if not user_id:
        return response(401, {"message": "Unauthorized"})
    try:
        body = json.loads(event.get("body") or "{}")
        items = body.get("items", [])
        if not isinstance(items, list) or not items:
            return response(400, {"message": "Order must contain a non-empty items array"})
        order_id = str(uuid.uuid4())
        created_at = datetime.now(timezone.utc).isoformat()
        table.put_item(Item={"order_id": order_id, "user_id": user_id, "items": items, "status": "PENDING", "created_at": created_at})
        sqs.send_message(QueueUrl=os.environ["ORDERS_QUEUE_URL"], MessageBody=json.dumps({"order_id": order_id, "user_id": user_id}))
        return response(202, {"order_id": order_id, "status": "PENDING", "message": "Order accepted for asynchronous processing"})
    except Exception as exc:
        print(f"order create error: {exc}")
        return response(500, {"message": "Unable to create order"})
