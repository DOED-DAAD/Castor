

process MERGE_SUMMARIES {
    label 'process_medium'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    path cluster_summaries
    path toml
    val output_prefix
    val delimiter

    output:
    path("${output_prefix}.tsv"), emit: merged_summary
    path("${output_prefix}.xlsx"), emit: merged_summary_xlsx

    // Need to get outbreak code column into the beave data
    script:
    def delimiter_use = "--delimiter $delimiter"
    if(!delimiter){
       delimiter_use = ""
    }
    """
    export POLARS_MAX_THREADS=${task.cpus}
    write_linelist_summaries.py ${cluster_summaries.join(' ')} --toml $toml --output-prefix $output_prefix $delimiter_use
    """

}
