"""Enrich account domains with firmographic data for the gold layer."""
import hashlib
import json
import time
from typing import Any

import boto3
import requests
from pyspark.sql import SparkSession, functions as F
from pyspark.sql.types import StringType, StructField, StructType

CATALOG = "usage"
API_URL = "https://api.firmographics.example.com/v1/enrich"
SECRET_ID = "firmographics/api-key"
MAX_ATTEMPTS = 5
REQUEST_INTERVAL_SECONDS = 0.01


def _domain_hash(domain: str) -> str:
    return hashlib.sha256(domain.strip().lower().encode("utf-8")).hexdigest()


def _retry_delay(response: requests.Response | None, attempt: int) -> float:
    if response is not None:
        retry_after = response.headers.get("Retry-After")
        if retry_after is not None:
            try:
                return min(float(retry_after), 60.0)
            except ValueError:
                pass
    return min(2**attempt, 60)


def _fetch_firmographics(
    session: requests.Session, api_key: str, domain_sha256: str
) -> Any:
    for attempt in range(MAX_ATTEMPTS):
        started = time.monotonic()
        try:
            response = session.post(
                API_URL,
                headers={"Authorization": f"Bearer {api_key}"},
                json={"domain_sha256": domain_sha256},
                timeout=30,
            )
        except requests.RequestException:
            if attempt == MAX_ATTEMPTS - 1:
                raise
            time.sleep(max(_retry_delay(None, attempt), REQUEST_INTERVAL_SECONDS))
            continue

        elapsed = time.monotonic() - started
        if elapsed < REQUEST_INTERVAL_SECONDS:
            time.sleep(REQUEST_INTERVAL_SECONDS - elapsed)

        if response.status_code == 429 or response.status_code >= 500:
            if attempt == MAX_ATTEMPTS - 1:
                response.raise_for_status()
            time.sleep(max(_retry_delay(response, attempt), REQUEST_INTERVAL_SECONDS))
            continue

        response.raise_for_status()
        return response.json()

    raise RuntimeError("Firmographic API retries exhausted")


def run(spark: SparkSession) -> None:
    secret = boto3.client("secretsmanager").get_secret_value(SecretId=SECRET_ID)
    api_key = secret.get("SecretString")
    if not api_key:
        raise ValueError(f"Secrets Manager secret {SECRET_ID!r} has no SecretString")

    accounts = (
        spark.table(f"{CATALOG}.core.silver_events")
        .select("account_id", F.lower(F.trim("domain")).alias("domain"))
        .where(F.col("domain").isNotNull() & (F.col("domain") != ""))
        .dropDuplicates(["account_id", "domain"])
    )
    domains = accounts.select("domain").distinct().toLocalIterator()
    schema = StructType(
        [
            StructField("domain_sha256", StringType(), nullable=False),
            StructField("firmographic_data", StringType(), nullable=False),
        ]
    )

    records = []
    with requests.Session() as session:
        for row in domains:
            domain_sha256 = _domain_hash(row.domain)
            data = _fetch_firmographics(session, api_key, domain_sha256)
            records.append((domain_sha256, json.dumps(data, sort_keys=True)))

    firmographics_by_domain = spark.createDataFrame(records, schema)
    account_domains = accounts.select(
        "account_id", F.sha2("domain", 256).alias("domain_sha256")
    )
    (
        account_domains.join(firmographics_by_domain, "domain_sha256", "inner")
        .write.mode("overwrite")
        .saveAsTable(f"{CATALOG}.core.account_firmographics")
    )


if __name__ == "__main__":
    run(SparkSession.builder.getOrCreate())
