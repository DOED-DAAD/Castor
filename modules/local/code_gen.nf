
// TODO add more error checking to beave arguments
process CODE_GEN {
    label 'process_small'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    tuple val(profiles), path(metadata)
    path input_config

    output:
    tuple val(profiles), path(metadata), path(output_file), emit: generated_code

    // Need to get outbreak code column into the beave data
    script:
    output_file = "generated_code.py"
    """
    generate_code.py $input_config $metadata $output_file $params.id_column2
    """

}
