[![Nextflow](https://img.shields.io/badge/nextflow-%E2%89%A523.04.3-brightgreen.svg)](https://www.nextflow.io/)

# castor (Arborator)

This [Nextflow](https://www.nextflow.io/) pipeline implements [Arborator](https://github.com/phac-nml/castor). Arborator takes as input JSON-formatted genomic profiles and corresponding metadata, groups genomic profiles according to specified metadata criteria, and then summarizes each group and its corresponding metadata.

# Input

The input to the pipeline is a standard sample sheet (passed as `--input samplesheet.csv`) that looks like:

| sample  | mlst_alleles      | metadata_partition | metadata_1 | metadata_2 | metadata_3 | metadata_4 | metadata_5 | metadata_6 | metadata_7 | metadata_8 | metadata_9 | metadata_10 | metadata_11 | metadata_12 | metadata_13 | metadata_14 | metadata_15 | metadata_16 |
| ------- | ----------------- | ------------------ | ---------- | ---------- | ---------- | ---------- | ---------- | ---------- | ---------- | ---------- | ---------- | ----------- | ----------- | ----------- | ----------- | ----------- | ----------- | ----------- |
| SampleA | sampleA.mlst.json | partition_meta     | meta_1     | meta_2     | meta_3     | meta_4     | meta_5     | meta_6     | meta_7     | meta_8     | meta_9     | meta_10     | meta_11     | meta_12     | meta_13     | meta_14     | meta_15     | meta_16     |

The columns of the samplesheet are defined as follows:

- sample: The sample ID name. This name should not contain spaces.
- mlst_alleles: A URI path to a JSON-formatted genomic profile. An example of this file is provided in [tests/data/profiles/S1.mlst.json](tests/data/profiles/S1.mlst.json).
- metadata_partition: The specific metadata column used to partition the genomic profiles. For example, this column might refer to the outbreak number and the contain such entries as "1", "2", etc. If an individual sample row in the sample sheet is missing the `metadata_partition` entry, that sample will not be included in the analysis. If `--ignore_empty_metadata_partition` is set to `false` it will instead be reported in the `castor/metadata.excluded.tsv` output file.
- metadata_1..metadata_16: Metadata that will be associated with each genomic profile. These metadata will be summarized in the Arborator outputs.

The names of each metadata column (metadata_partition, and metadata_1..metadata_16) are provided using the following parameters:

- `--metadata_partition_name`: The name of the metadata_partition column (for example: "outbreak").
- `--metadata_1_header..metadata_16_header`: The name of each individual metadata column (for example: "organism" or "source").

Entries in the `metadata_partition` column in the sample sheet, as well as the name provided by the `metadata_partition_name` parameter, must contain only the following characters alphanumeric, `_`, `.`, and `-` characters.

Entries in the metadata columns in the sample sheet (`metadata_1` through `metadata_16`), as well as the name provided by the metadata header parameters (`metadata_1_header` through `metadata_16_header`), may not contain newlines, tabs, `"`, `'`, `\`, `|`, `;`, `>`, or `<` characters.

An example of the sample sheet is available in [tests/data/samplesheets/samplesheet.csv](tests/data/samplesheets/samplesheet.csv) and corresponding example metadata headers are available in [assets/parameters.yaml](assets/parameters.yaml).

Furthermore, the structure of the sample sheet is programmatically defined in [assets/schema_input.json](assets/schema_input.json). Validation of the sample sheet is performed by [nf-validation](https://nextflow-io.github.io/nf-validation/).

## IRIDA-Next Optional Input Configuration

`castor` accepts the [IRIDA-Next](https://github.com/phac-nml/irida-next) format for samplesheets which can contain an additional column: `sample_name`

`sample_name`: An **optional** column, that overrides `sample` for outputs (filenames and sample names) and reference assembly identification.

`sample_name`, allows more flexibility in naming output files or sample identification. Unlike `sample`, `sample_name` is not required to contain unique values. `Nextflow` requires unique sample names, and therefore in the instance of repeat `sample_names`, `sample` will be suffixed to any `sample_name`. Non-alphanumeric characters (excluding `_`,`-`,`.`) will be replaced with `"_"`.

An [example samplesheet](../tests/data/samplesheets/samplesheet-samplename.csv) has been provided with the pipeline.

# Parameters

The mandatory parameters are `--input`, which specifies the samplesheet as described above, and `--output`, which specifies the output results directory. You may wish to provide `-profile singularity` to specify the use of singularity containers and `-r [branch]` to specify which GitHub branch you would like to run. Metadata-related parameters are described above in [Input](#input).

More information about parameters can be found in the [docs/usage.md](docs/usage.md) documentation.

- `--batch_size`: Modifies the number of outbreaks processed in a given job.

- `--cluster_summary_config`: Specify the path to the to the configuration file needed by castor for generating the output summary files. For more information on the configuration file, please see [docs/usage.md](docs/usage.md).

### Zip

- `--zip_cluster_results`: Zips files from `aborview`,`castor` and `software_versions.yml` into `castor.zip` (default: false)

# Running

To execute the pipeline, please run:

```bash
nextflow run phac-nml/castor -profile singularity -r main -latest --input assets/samplesheet.csv -params-file assets/parameters.yaml --outdir results
```

Where the `samplesheet.csv` is structured as specified in the [Input](#input) section and `parameters.yaml` provides parameters for renaming metadata column headers, which may either be specified individually on the command line or collectively in a parameters file.

Additional details on usage of the pipeline are found in [docs/usage.md](docs/usage.md).

# Output

A JSON-formatted file for loading metadata into IRIDA Next is output by this pipeline. The format of this JSON-formatted file is specified in our [Pipeline Standards for the IRIDA Next JSON](https://github.com/phac-nml/pipeline-standards#32-irida-next-json). This JSON-formatted file is written directly within the `--outdir` provided to the pipeline with the name `iridanext.output.json.gz` (ex: `[outdir]/iridanext.output.json.gz`).

An example of the what the contents of the IRIDA Next JSON-formatted file looks like for this particular pipeline is as follows:

```
{
    "files": {
        "global": [
            {
                "path": "pipeline_info/software_versions.yml"
            },
            {
                "path": "castor/metadata.included.tsv"
            },
            {
                "path": "castor/metadata.excluded.tsv"
            },
            {
                "path": "castor/cluster_summary.tsv"
            },
            // ...
        ],
        "samples": {

        }
    },
    "metadata": {
        "samples": {

        }
    }
}
```

Note: If zip is run, then only `castor.zip` is included.

Within the `files` section of this JSON-formatted file, all of the output paths are relative to the `outdir`. Therefore, `"path": "castor/cluster_summary.tsv"` refers to a file located within `outdir/castor/cluster_summary.tsv`.

The `castor/metadata.included.tsv` and `castor/metadata.excluded.tsv` output files summarize which samples were analyzed and which were not. Samples that contain missing data for the `metadata_partition` column will not be included in analysis and will be reported in the `castor/metadata.excluded.tsv` output file. If a default column (ex: `metadata_1`) hasn't been renamed and is empty for all samples, then the column will be removed from the output. However, if the column has been renamed, then it will be retained in the output even if it is empty for all samples. The excel version of `castor/metadata.included.xlsx` is named `castor/metadata.linelist.xlsx`.

Additional details on output files are found in [docs/output.md](docs/output.md).

## Test profile

To run with the test profile, please do:

```bash
nextflow run phac-nml/castor -profile docker,test -r main -latest --outdir results
```

# Legal

Copyright 2024 Government of Canada

Licensed under the MIT License (the "License"); you may not use
this work except in compliance with the License. You may obtain a copy of the
License at:

https://opensource.org/license/mit/

Unless required by applicable law or agreed to in writing, software distributed
under the License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
CONDITIONS OF ANY KIND, either express or implied. See the License for the
specific language governing permissions and limitations under the License.
