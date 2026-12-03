
// TODO add more error checking to beave arguments
process CODE_GEN {
    label 'process_small'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    path metadata
    path input_config

    output:
    path(output_file), emit: generated_code
    path("*.npz"), emit: wgmlst, optional: true

    // Need to get outbreak code column into the beave data
    script:
    output_file = "generated_code.py"
    date_info = ""
    if (params.perform_denovo_clustering){
        date_info = " --date-column ${params.date_column} --date-offset ${params.days_samples_added_in} "
    }

    """
    export POLARS_MAX_THREADS=${task.cpus}
    generate_code.py $date_info $input_config $output_file $params.id_column2 ${metadata.join(" ")}
    """

}
