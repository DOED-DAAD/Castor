#! /usr/bin/env python3

"""
Write linelist summaries similar to what arboarborator nf did previously.
"""

import argparse
import tomllib
import pathlib as p

import polars as pl




if __name__ == "__main__":
    parser = argparse.ArgumentParser("Merge final summary files generated.")
    parser.add_argument("files", nargs="+", type=p.Path, help="Each file to be merged.")
    parser.add_argument("--output-prefix", type=str, help="File output prefix.")
    parser.add_argument("--delimiter", type=str, help="File delimiter to be merged.", default='\t')
    parser.add_argument("--toml", type=p.Path, help="TOML configuration file used in summary generation.")
    args = parser.parse_args()


    df = pl.scan_csv(args.files, separator=args.delimiter, has_header=True, infer_schema=False).collect()
    with open(args.toml, "rb") as t:
        data = tomllib.load(t)
    print(data.keys())
    metadata_columns = data["metadata_columns"]
    print(df.head)
    columns_keep = [i["name"] for i in metadata_columns]
    df = df.select(pl.col(columns_keep))
    df.write_csv(f"{args.output_prefix}.tsv", separator="\t")
    df.write_excel(workbook=f"{args.output_prefix}.xlsx", worksheet="Metadata")
