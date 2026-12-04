#! /usr/bin/env python3
# TODO: Need to handle in script all profiles filtered case
"""
Code generate of polars queries for generating final summary data.
"""

import argparse
from dataclasses import dataclass
import datetime as dt
from enum import StrEnum
import tomllib
from pathlib import Path

from beave import declarations as dl
import polars as pl


class ColumnKeys(StrEnum):
    OPERATORS = "operators"
    CAST = "cast"
    CATEGORIES = "categories"
    RENAME = "rename"


class Operations(StrEnum):
    MIN = "min"
    MAX = "max"
    UNIQUE = "unique"
    COUNT_UNIQUE = "count_unique"
    COUNT = "count"


class BranchType(StrEnum):
    PATRISTIC = "patristic"
    COPHENETIC = "cophenetic"


class LinkageMetric(StrEnum):
    """Linkage options that can be passed to scipy."""

    SINGLE = "single"
    AVERAGE = "average"
    COMPLETE = "complete"


OUTBREAK_DF_VARIABLE = "outbreak"
PROFILES_VARIABLE = "profiles"

def beave_builder(beave_config: dict | None) -> dict:
    # TODO need to add error correction
    defaults = {
        "delimiter": '"\\t"',
        "output_directory": 'p.Path("blah")',  # will not be made
        "input_file": "args.mlst",
        "matrix_only": False,
    }
    changeable_args = {
        "normalize_distance": False,
        "count_missing": False,
        "columns_path": None,
        "filter_threshold": 0.95,
        "cores": 4,
        "thresholds": [1.0],
        "branch_type": "dl.BranchType.PATRISTIC",
        "linkage_method": "dl.LinkageMetric.SINGLE",
        "matrix": False,
    }
    if not beave_config:
        defaults.update(changeable_args)
        return defaults
    for key, value in beave_config.items():
        match key:
            case "branch_type":
                match value:
                    case BranchType.PATRISTIC:
                        changeable_args[key] = "dl.BranchType.PATRISTIC"
                    case BranchType.COPHENETIC:
                        changeable_args[key] = "dl.BranchType.COPHENETIC"
                    case _:
                        raise ValueError(f"Unrecognized branch type: {value}")
            case "linkage_method":
                match value:
                    case LinkageMetric.SINGLE:
                        changeable_args[key] = "dl.LinkageMetric.SINGLE"
                    case LinkageMetric.AVERAGE:
                        changeable_args[key] = "dl.LinkageMetric.AVERAGE"
                    case LinkageMetric.COMPLETE:
                        changeable_args[key] = "dl.LinkageMetric.COMPLETE"
                    case _:
                        raise ValueError(f"Unrecognized linkage metric: {value}")
            case "columns_path":  # TODO need to support this argument
                changeable_args[key] = f'p.Path("{value}")'
            case _:
                changeable_args[key] = value

    defaults.update(changeable_args)
    return defaults

def generate_write_npz_filter(date_offset: int, date_column: str, group_by_field: str):
    """Generates the date filtering code for when wgMLST clustering is enabled."""
    date_check_string = f"""
            write_results_out = df.filter(pl.col(\"{group_by_field}\") == code[0],
            pl.col(\"{date_column}\") >= pl.col(\"{date_column}\").dt.offset_by(\"-{date_offset}d\")).is_empty()
            if not write_results_out:
                outfile = f\"{{abs(hash(code[0]))!s}}.{{idx}}.npz\" # get a unique name for the output file
                np.savez(outfile,
                linkage=cluster_args.linkage_method,
                branch_type=cluster_args.branch_type,
                thresholds=cluster_args.thresholds,
                cluster=np.array(code[0]),
                distances=distances,
                profiles=profile_names) # code for saving an npz file of date for clusters
"""
    return date_check_string


def generate_beave_args(beave_data: dict | None, indent_str: str) -> str:
    beave_args = beave_builder(beave_data)
    beave_parameters = []
    for k, v in beave_args.items():
        beave_parameters.append(f"{k} = {v}")
    return ",\n".join(beave_parameters)


def generate_alias(
    name: str, suffix: str = "", prefix: str = "", alias: None | str = None
) -> str:
    out_str = f'"{prefix}{name}{suffix}"'
    if alias:
        out_str = alias
    return out_str


def create_count_unique_fields(categories: list[str], indent: str):
    out_fields = []
    for val in categories:
        if val:
            suffix = f"_{val}"
            out_fields.append(
                f'{indent}pl.col("{key}").filter(pl.col("{key}") == "{val}").count().alias({generate_alias(key, suffix, "count_")})'
            )
    return out_fields


def generate_summary_field(
    value: dict, key: str, metadata: pl.DataFrame, indent_level: int = 2
):
    out_str = ""
    indent = "\t" * indent_level
    match value:
        case {ColumnKeys.CAST: cast}:
            out_str = f"{indent}pl.lit(None).cast({cast}).alias({generate_alias(key)})"
        case {ColumnKeys.OPERATORS: [Operations.MIN, Operations.MAX]}:
            out_str = (
                f'{indent}pl.col("{key}").min().alias({generate_alias(key, "_min_value")}),\n'
                f'{indent}pl.col("{key}").max().alias({generate_alias(key, "_max_value")})'
            )
        case {
            ColumnKeys.OPERATORS: [Operations.COUNT_UNIQUE],
            ColumnKeys.CATEGORIES: categories,
        }:
            out_fields = create_count_unique_fields(categories, indent)
            out_str = f'{indent}pl.col("{key}").unique().str.join(",").alias({generate_alias(key, "_values")}),\n'
            out_str += ",\n".join(out_fields)
        case {ColumnKeys.OPERATORS: [Operations.COUNT_UNIQUE]}:
            unique_vals = df.select(pl.col(key).unique().sort()).to_series().to_list()
            out_fields = create_count_unique_fields(unique_vals, indent)
            out_str = f'{indent}pl.col("{key}").unique().str.join(",").alias({generate_alias(key, "_values")}),\n'
            out_str += ",\n".join(out_fields)
        case {ColumnKeys.OPERATORS: [Operations.UNIQUE]}:
            out_str = f'{indent}pl.col("{key}").unique().str.join(",").alias({generate_alias(key, "_values")})'
        case {ColumnKeys.OPERATORS: [Operations.COUNT]}:
            new_name = generate_alias(key, "", "count_", value.get(ColumnKeys.RENAME))
            out_str = f'{indent}pl.col("{key}").count().alias("{new_name}")'
    return out_str


if __name__ == "__main__":
    parser = argparse.ArgumentParser("Generate polars metadata queries.")
    parser.add_argument(
        "config", type=Path, help="TOML configuration to use as template."
    )
    parser.add_argument(
        "output", type=Path, help="The output path to write the script too."
    )
    parser.add_argument(
        "id_field", type=str, help="Id field used to aggregate each outbreak code on."
    )
    parser.add_argument(
        "metadata",
        type=Path,
        nargs="+",
        help="Metdata values, used for generating dynamic column names.",
    )
    parser.add_argument("-d", "--date-offset",
        type=int,
        help="If the newest sample in the cluster is newer than the date offset, write npz files for the samples and distances in the cluster.",
        required=False
    )
    parser.add_argument("--date-column",
        type=str,
        help="Then name of the date column to be used for subsetting results.",
        required=False
    )

    args = parser.parse_args()

    df = pl.scan_csv(
        args.metadata,
        separator=",",
        has_header=True,
        raise_if_empty=True,
        infer_schema=False,
    ).collect()

    data = None
    with open(args.config, "rb") as t:
        data = tomllib.load(t)

    match args.date_offset, args.date_column:
        case None, None:
            date_code = ""
        case (None, _) | (_, None):
            parser.error("If --date-offset is specified, --date-column must be as well.")
        case _:
            date_code = generate_write_npz_filter(args.date_offset, args.date_column, data["group_by_field"])

    initial_transformations = []
    summary_fields = []
    indent_level = 2
    indent = "\t" * indent_level

    beave_args = generate_beave_args(data.get("beave"), indent)

    for value in data["columns"]:
        key = value["name"]
        if trans := value.get("transformation"):
            initial_transformations.append(
                f'{indent}pl.col("{key}").str.strptime({trans})'
            )
        summary_fields.append(generate_summary_field(value, key, df, indent_level))

    transform = ",\n".join(initial_transformations)
    summarize_fields = ",\n".join(summary_fields)
    generated_code = f"""
#! /usr/bin/env python3
\"\"\"
Autogenerated code for use in castor.
\"\"\"

import argparse
import pathlib as p

import polars as pl

import numpy as np

from beave import transform_data as td
from beave import cluster as cl
from beave import declarations as dl

def transform_data(data: pl.DataFrame):
    data = data.with_columns(
{transform}
    )
    return data


def get_metadata_summary(data: pl.DataFrame, data_add: pl.DataFrame):
    result = data.group_by(\"{data["group_by_field"]}\").agg(
{summarize_fields}
    )
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("metadata", type=p.Path, help="Merged metadata from arborator.")
    parser.add_argument("mlst", type=p.Path, help="Mlst file merged from arborator.")
    parser.add_argument("--output", "-o", type=str, help="Output file.")
    args = parser.parse_args()

    df = pl.read_csv(
        args.metadata,
        separator=\"\\t\",
        has_header=True,
        raise_if_empty=True,
        infer_schema=False,
    )

    df = transform_data(df)

    category = pl.Categories(physical=pl.UInt32, name="loci")
    lazy_alleles = pl.read_csv(
        args.mlst,
        separator=\"\\t\",
        infer_schema=False,
        raise_if_empty=True,
        has_header=True,
    )

    # TODO: Need to verify if checks need to be included here
    # TODO: Filtering may be done earlier in the pipeline need to check
    profiles = lazy_alleles.with_columns(
        pl.all()
        .exclude(lazy_alleles.columns[0])
        .replace(old=list(td.REPLACE_CHARS.keys()), new=None)
    )
    profiles = profiles.filter(~pl.all_horizontal(pl.all().is_null()))
    profiles = profiles.with_columns(
        pl.all().exclude(profiles.columns[0]).cast(pl.Categorical(category))
    )

    outbreak_codes = df.group_by("{data["group_by_field"]}").agg(pl.col("{args.id_field}"))
    cluster_args = dl.ClusterArguments(
{beave_args}
    )

    dist_values = []
    idx = 0
    for code in outbreak_codes.iter_rows():
        print(f"Processing: {{code[0]}}", flush=True)
        idx += 1
        {OUTBREAK_DF_VARIABLE} = profiles.filter(pl.col("{args.id_field}").is_in(code[1]))
        if {OUTBREAK_DF_VARIABLE}.height <= 1:
            dist_values.append((code[0], np.nan, np.nan, np.nan, np.nan))
            continue
        try:
            distances, profile_names = cl.compute_dists({OUTBREAK_DF_VARIABLE}, cluster_args=cluster_args)
            {date_code if date_code else ""}
        except td.AllColumnsFilteredError:
            print(f"All rows filtered for: {{code[0]}}", flush=True)
            dist_values.append((code[0], np.nan, np.nan, np.nan, np.nan))
            continue
        else:
            if distances.size == 0:
                dist_values.append((code[0], np.nan, np.nan, np.nan, np.nan))
                continue
            mean = np.mean(distances)
            median = np.median(distances)
            min = distances.min()
            max = distances.max()
            dist_values.append((code[0], min, median, mean, max))

    dist_df = pl.DataFrame(
        [
            {{
                "{data["group_by_field"]}": v[0],
                "min_dist": v[1],
                "median_dist": v[2],
                "mean_dist": v[3],
                "max_dist": v[4],
            }}
            for v in dist_values
        ]
    )

    output = get_metadata_summary(df, dist_df)
    output = output.update(dist_df, on="{data["group_by_field"]}")
    output = output.fill_nan(None)
    output.write_csv(
        args.output,
        separator=\"\\t\",
        date_format="%Y-%m-%d",
        datetime_format="%Y-%m-%d",
    )

"""

    with args.output.open("w") as output:
        output.write(generated_code)
