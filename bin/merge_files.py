#! /usr/bin/env python3

"""
This script is nessecary as the final cluster summary files
can not naively stacked as some auto generated columns may have different
values. As this is the case we need to know all of the columns so they can be ordered
properly if dynamically generated.
"""

import argparse
import tomllib
import pathlib as p

import polars as pl


if __name__ == "__main__":
    parser = argparse.ArgumentParser("Merge final summary files generated.")
    parser.add_argument("files", nargs="+", type=p.Path, help="Each file to be merged.")
    parser.add_argument("--toml", type=p.Path, help="TOML configuration file used in summary generation.")
    args = parser.parse_args()

    df = pl.scan_csv(args.files, separator="\t", has_header=True, infer_schema=False).collect().fill_nan(None)
    df.write_csv("merged_summary.tsv", separator="\t")
    df.write_excel(workbook="merged_summary.xlsx", worksheet="Sheet1")
