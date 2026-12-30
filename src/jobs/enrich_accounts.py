"""Workflow task: enrich silver accounts with firmographic attributes from a third-party API (EG-5).

Only SHA-256 hashed domains leave the VPC; no usage events or user identifiers are sent.
The API key is read from AWS Secrets Manager through the cluster instance profile.
"""
import hashlib
import time

import boto3
import requests
from pyspark.sql import SparkSession

CATALOG = "usage"
API_URL = "https://api.firmographics.example.com/v2/companies"
SECRET_ID = "usage-events/firmographic-api-key"  # rotated every 90 days
MAX_RPS = 100


def _api_key() -> str:
    return boto3.client("secretsmanager").get_secret_value(SecretId=SECRET_ID)["SecretString"]


def _hash_domain(domain: str) -> str:
    return hashlib.sha256(domain.strip().lower().encode()).hexdigest()


def run(spark: SparkSession) -> None:
    key = _api_key()
    accounts = spark.table(f"{CATALOG}.core.silver_accounts").select("account_id", "domain").collect()
    rows = []
    for acct in accounts:
        resp = requests.get(
            API_URL,
            params={"domain_hash": _hash_domain(acct["domain"])},
            headers={"Authorization": f"Bearer {key}"},
            timeout=10,
        )
        resp.raise_for_status()
        rows.append({"account_id": acct["account_id"], **resp.json()})
        time.sleep(1 / MAX_RPS)
    spark.createDataFrame(rows).write.mode("overwrite").saveAsTable(f"{CATALOG}.core.silver_enriched_accounts")


if __name__ == "__main__":
    run(SparkSession.builder.getOrCreate())
