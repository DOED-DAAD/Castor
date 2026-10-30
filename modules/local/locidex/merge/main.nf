/*
Merges multiple genomic profiles provided in the sample sheet into one TSV-formatted file.
*/

process LOCIDEX_MERGE {
    tag 'Merge Profiles'
    label 'process_single'

    container "${ workflow.containerEngine == 'singularity' ?
           'https://depot.galaxyproject.org/singularity/locidex%3A0.4.0--pyhdfd78af_0' :
           'biocontainers/locidex:0.4.0--pyhdfd78af_0' }"

    //containerOptions "${task.ext.containerOptions ?: ''}"

    input:
    tuple path(results), path(profiles) // [file(sample1), file(sample2), file(sample3), etc...]

    output:
    tuple path("profile.${task.index}.tsv"), path("metadata.${task.index}.tsv"), emit: combined_profiles
    path("MLST_error_report.${task.index}.csv"), emit: combined_error_report
    path "versions.yml", emit: versions

    script:
    combined_dir = "merged"
    // can even run join ahead of time to put the mlst files in one fofn
    """
    awk -F ',' 'NR > 1 {print \$4}' ${results} > files_list.txt
    awk -F ',' -v OFS=',' '{print \$2, \$4}' ${results} > profile_ref.csv
    awk -F ',' -v OFS='\\t' '{line="";for(i=1;i<=NF;i++){if(i!=4){line = (line == "" ? \$i : line OFS \$i)}} print line}' ${results} > metadata.${task.index}.tsv
    locidex merge -o ${combined_dir} -p profile_ref.csv -i ${profiles.join(' ')}
    mv ${combined_dir}/MLST_error_report.csv MLST_error_report.${task.index}.csv
    sed '1s/sample_id/${params.id_column2}/' ${combined_dir}/profile.tsv > profile.${task.index}.tsv

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        locidex: \$(echo \$(locidex search -V 2>&1) | sed 's/^.*locidex search //' )
    END_VERSIONS
    """
}
