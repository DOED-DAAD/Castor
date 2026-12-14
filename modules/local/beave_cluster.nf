


process BEAVE_CLUSTER {
    label 'process_high'
    container  workflow.containerEngine == 'singularity' || workflow.containerEngine == 'apptainer' ?  params.beave.get('singularity')  :  params.beave.get('docker')

    input:
    path npz_files
    val create_tree

    output:
    path("*.csv"), emit: cluster_output
    path("*.nwk"), emit: trees

    script:
    def args = ""
    if(create_tree){
        args = "--tree"
    }
    """
    export POLARS_MAX_THREADS=${task.cpus}
    beave_cluster.py ${npz_files.join(" ")} ${args}
    """

}
