#! /usr/bin/env python3

"""
Write linelist summaries similar to what arboarborator nf did previously.
"""

import argparse
from operator import index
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

    if metadata_columns := data.get("metadata_columns"):
        columns_keep = [i["name"] for i in metadata_columns]
        df = df.select(columns_keep)
        rename_map = {}
        sort_columns = []
        sort_descending = []
        for value in metadata_columns:
            name = value["name"]
            if rename := value.get("rename"):
                rename_map[name] = rename

            if sort := value.get("sort"):
                sort_columns.append(name)
                if descending := value.get("sort_descending"):
                    sort_descending.append(descending)
                else:
                    sort_descending.append(False)

        if sort_columns:
            df = df.sort(sort_columns, descending=sort_descending, nulls_last=True)
        if rename_map:
            df = df.rename(rename_map)

    df.write_csv(f"{args.output_prefix}.tsv", separator="\t")
    df.write_csv(f"{args.output_prefix}.tsv", separator="\t")
    df.filter(pl.first().is_not_null()).write_csv(f"{args.output_prefix}.post-date.tsv", separator="\t")
    df.filter(pl.first().is_null()).write_csv(f"{args.output_prefix}.no-post-date.tsv", separator="\t")
    df.filter(pl.first().is_not_null()).write_excel(workbook=f"{args.output_prefix}.post-date.xlsx", worksheet="Metadata")
    df.filter(pl.first().is_null()).write_excel(workbook=f"{args.output_prefix}.no-post-date.xlsx", worksheet="Metadata")
