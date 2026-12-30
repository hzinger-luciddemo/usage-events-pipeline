"""Ingestion Service (ECS Fargate): authenticates partners and puts events on Kinesis."""
import json
import os
import uuid

import boto3
from fastapi import FastAPI, Header, HTTPException

app = FastAPI(title="usage-events-ingestion")
kinesis = boto3.client("kinesis")
STREAM = os.environ.get("EVENTS_STREAM", "usage-events")


@app.post("/v1/events")
def ingest(event: dict, x_api_key: str = Header(...)):
    if x_api_key not in os.environ.get("PARTNER_API_KEYS", "").split(","):
        raise HTTPException(status_code=401, detail="invalid api key")
    event.setdefault("event_id", str(uuid.uuid4()))
    kinesis.put_record(StreamName=STREAM, Data=json.dumps(event).encode(), PartitionKey=event.get("account_id", "na"))
    return {"event_id": event["event_id"]}


@app.get("/healthz", include_in_schema=False)
def healthz() -> dict:
    return {"status": "ok"}
