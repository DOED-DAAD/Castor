

process MERGE_SUMMARIES {
    label 'process_medium'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    path cluster_summaries
    path toml

    output:
    path("merged_summary.tsv"), emit: merged_summary
    path("merged_summary.xlsx"), emit: merged_summary_xlsx
    path("*.npz"), emit: wgmlst, optional: true

    // Need to get outbreak code column into the beave data
    script:
    // TODO add npz output of array
    """
    export POLARS_MAX_THREADS=${task.cpus}
    merge_files.py ${cluster_summaries.join(' ')} --toml $toml
    """

}
