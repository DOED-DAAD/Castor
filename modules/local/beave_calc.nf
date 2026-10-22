
// TODO need to set environment variable for polars threads

process BEAVE_CALC {
    label 'process_medium'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    tuple path(calc_profiles), path(metadata)

    output:
    path("cluster.summary.tsv"), emit: numeric_summary

    // Need to get outbreak code column into the beave data
    script:
    """
    beave_calc.py $calc_profiles $metadata --partition ${params.metadata_partition_name} -o cluster.summary.tsv
    """

}
