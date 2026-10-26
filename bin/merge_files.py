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

    dfs = [pl.read_csv(i, separator="\t", infer_schema=False, has_header=True) for i in args.files]
    df = pl.concat(dfs, how="diagonal")
    df.write_csv("merged_summary.tsv", separator="\t")
    df.write_excel(workbook="merged_summary.xlsx", worksheet="Sheet1")
    #columns = set()
    #for df in args.files:
    #    q = pl.scan_csv(df, separator="\t", infer_schema=False, has_header=True).collect_schema().names()
    #    columns.update(q)

    # re-order the columns to match toml
    #with open(args.toml, "rb") as t:
    #    data  = tomllib.load(t)

    #ordered_columns = []
    #for t_data in data["columns"]:
    #    col_name = t_data["name"]
    #    if col_name in columns:
    #        ordered_columns.append(col_name)
    #        columns.remove(col_name)
    #    elif alias := t_data.get("rename"):
    #        ordered_columns.append(alias)
    #        columns.remove(alias)
        #elif ops := t_data.get("operators"):
        #    for op in ops:
        #        print(op)
            #if categories := t_data.get("categories"):
            #    for cat in categories:
            #        ordered_columns.
            #match ops:
            #    case ["min", "max"]:
            #        # f"{col_name}_min_value")
            #        #ordered_columns.append(f"{col_name}_max_value")


        #elif name.get("count_unique") and :
            #for col_name in columns:
            #    if col_name



    #print(ordered_columns)
    #print(data)
    #print(df.columns)

    #for value in data['columns']:
        #match value:
            #case {"name": name, "operators": ["count_unique"]} if "categories" not in value:
                #...
            #case _:
                #pass
