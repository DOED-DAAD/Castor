
// TODO need to set environment variable for polars threads

process BEAVE_CALC {
    label 'process_high'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    tuple path(calc_profiles), path(metadata)
    path(generated_code)

    output:
    path("cluster.${task.index}.summary.tsv"), emit: numeric_summary
    path("*.npz"), emit: wgmlst, optional: true

    // Need to get outbreak code column into the beave data
    script:
    // Partition column not specified as it lives in the TOML file
    // TODO add cores argument to script
    """
    export PYTHONFAULTHANDLER=1
    export POLARS_MAX_THREADS=${task.cpus}
    python3 $generated_code $metadata $calc_profiles -o cluster.${task.index}.summary.tsv
    """

}
