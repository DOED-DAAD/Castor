

process MERGE_SUMMARIES {
    label 'process_medium'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    path cluster_summaries
    path toml

    output:
    path("merged_summary.tsv"), emit: merged_summary
    //path("merged_summary.xlsx"), emit: merged_summary_xlsx

    // Need to get outbreak code column into the beave data
    script:
    // Partition column not specified as it lives in the TOML file
    // TODO need to make dynamically joined columns have a better order
    // TODO add npz output of array
    """
    merge_files.py ${cluster_summaries.join(' ')} --toml $toml
    """

}
