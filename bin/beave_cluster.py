#!/usr/bin/env python3
"""
Generate flat clusters using beave and previously generated npz files.
"""


import argparse
import pathlib as p

from beave import cluster
import numpy as np
#import scipy as sp



if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("npz", type=p.Path, nargs="+")
    parser.add_argument("--tree", action="store_true", help="Output a newick tree for each cluster.")

    args = parser.parse_args()
    for npz in args.npz:
        data = np.load(npz)
        linkage = data["linkage"].item()
        branch_type = data["branch_type"]
        thresholds = data["thresholds"]
        thresholds.sort()
        thresholds[:] = thresholds[::-1] # numpy does not have an option to sort in descending order
        cluster_name= data["cluster"]
        distances = data["distances"]
        profiles = data["profiles"]
        linkage_matrix = cluster.compute_linkage_matrix(distances, linkage)
        sample_names = profiles.tolist()
        cluster_memberships = cluster.assign_clusters(linkage_matrix, thresholds, sample_names)
        if args.tree:
            linkage_matrix = cluster.convert_branch_lengths(linkage_matrix, branch_type)
            newick = cluster.linkage_matrix_to_nwk(linkage_matrix, sample_names)
            with open(f"{cluster_name}.{branch_type}.nwk", 'w') as out_nwk:
                out_nwk.write(newick)
        cluster_memberships.write_csv(f"{cluster_name}.memberships.csv", separator="\t", include_header=True)
