import json
import os
from datetime import datetime, timezone
import boto3

ddb = boto3.resource("dynamodb")
table = ddb.Table(os.environ["ORDERS_TABLE"])
events = boto3.client("events")


def lambda_handler(event, context):
    failures = []
    for record in event.get("Records", []):
        message_id = record.get("messageId")
        try:
            payload = json.loads(record["body"])
            order_id = payload["order_id"]
            user_id = payload["user_id"]
            processed_at = datetime.now(timezone.utc).isoformat()
            table.update_item(
                Key={"order_id": order_id},
                UpdateExpression="SET #s = :status, processed_at = :time",
                ExpressionAttributeNames={"#s": "status"},
                ExpressionAttributeValues={":status": "PROCESSED", ":time": processed_at}
            )
            result = events.put_events(Entries=[{
                "Source": "nova.orders",
                "DetailType": "OrderProcessed",
                "EventBusName": os.environ["EVENT_BUS_NAME"],
                "Detail": json.dumps({"order_id": order_id, "user_id": user_id, "status": "PROCESSED", "processed_at": processed_at})
            }])
            if result.get("FailedEntryCount", 0) > 0:
                raise RuntimeError("EventBridge rejected the order event")
        except Exception as exc:
            print(f"order processing failed for {message_id}: {exc}")
            failures.append({"itemIdentifier": message_id})
    return {"batchItemFailures": failures}
