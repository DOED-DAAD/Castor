#! /usr/bin/env python3

"""
Code generate of polars queries for generating final summary data.
"""

import argparse
import tomllib
from pathlib import Path


import polars as pl


if __name__ == "__main__":
    parser = argparse.ArgumentParser("Generate polars metadata queries.")
    parser.add_argument("config", type=Path, help="TOML configuration to use as template.")
    parser.add_argument("metadata", type=Path, help="Metdata values, used for generating dynamic column names.")


    args = parser.parse_args()

    df = pl.read_csv(
           args.metadata,
           separator="\t",
           has_header=True,
           raise_if_empty=True,
           infer_schema=False,
       )

    data = None
    with open(args.config, "rb") as t:
        data  = tomllib.load(t)

    initial_transformations = []
    summary_fields = []

    for value in data["columns"]:
        key = value["name"]
        if trans := value.get("transformation"):
            initial_transformations.append(f"pl.col({key}).str.strptime({trans})")
        match value:
            case {"cast": cast}:
                summary_fields.append(f"pl.lit(None).cast({cast}).alias(\"{key}\")")
            case {"operators": ["min", "max"]}:
                summary_fields.append(f"pl.col(\"{key}\").min().alias(\"{key}_min_value\")")
                summary_fields.append(f"pl.col(\"{key}\").max().alias(\"{key}_min_value\")")
            case {"operators": ["count_unique"], "categories": categories}:
                for val in categories:
                    if val:
                        summary_fields.append(f"pl.col(\"{key}\").filter(pl.col(\"{key}\") == \"{val}\").count().alias(\"count_{key}_{val}\")")
            case {"operators": ["count_unique"]}:
                unique_vals = df.select(pl.col(key).unique().sort()).to_series().to_list()
                for val in unique_vals:
                    if val:
                        summary_fields.append(f"pl.col(\"{key}\").filter(pl.col(\"{key}\") == \"{val}\").count().alias(\"count_{key}_{val}\")")
            case {"operators": ["unique"]}:
                summary_fields.append(f"pl.col(\"{key}\").unique().str.join(\",\").alias(\"{key}_values\")")

    print()
    print(",\n".join(initial_transformations))
    print()
    print(",\n".join(summary_fields))
