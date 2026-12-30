"""Workflow task: aggregate daily usage per account into the gold layer (Unity Catalog)."""
from pyspark.sql import SparkSession, functions as F

CATALOG = "usage"


def run(spark: SparkSession) -> None:
    silver = spark.table(f"{CATALOG}.core.silver_events")
    daily = silver.groupBy("account_id", "event_date").agg(
        F.count("*").alias("events"),
        F.countDistinct("user_id").alias("active_users"),
    )
    firmographics = spark.table(f"{CATALOG}.core.account_firmographics").select(
        "account_id", "firmographic_data"
    )
    (
        daily.join(firmographics, "account_id", "left")
        .write.mode("overwrite")
        .saveAsTable(f"{CATALOG}.gold.daily_account_usage")
    )


if __name__ == "__main__":
    run(SparkSession.builder.getOrCreate())
