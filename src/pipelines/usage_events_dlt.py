"""Delta Live Tables pipeline: Auto Loader bronze and silver with data quality expectations."""
import dlt
from pyspark.sql import functions as F

LANDING = "s3://acme-usage-landing/events/"  # written by Firehose (Flow 4)


@dlt.table(name="bronze_events", comment="Raw usage events ingested with Auto Loader")
def bronze_events():
    return (
        spark.readStream.format("cloudFiles")  # noqa: F821
        .option("cloudFiles.format", "json")
        .option("cloudFiles.inferColumnTypes", "true")
        .load(LANDING)
        .withColumn("_ingested_at", F.current_timestamp())
    )


@dlt.table(name="silver_events", comment="Validated, deduplicated usage events")
@dlt.expect_or_drop("event_id_present", "event_id IS NOT NULL")
@dlt.expect_or_drop("account_id_present", "account_id IS NOT NULL")
def silver_events():
    return (
        dlt.read_stream("bronze_events")
        .withColumn("event_ts", F.to_timestamp("event_ts"))
        .withColumn("event_date", F.to_date("event_ts"))
        .dropDuplicates(["event_id"])
    )


@dlt.table(name="silver_accounts", comment="Distinct accounts and email domains seen in events")
def silver_accounts():
    return dlt.read("silver_events").select("account_id", "domain").dropDuplicates(["account_id"])
