/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    PRINT PARAMS SUMMARY
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { paramsSummaryLog; paramsSummaryMap; fromSamplesheet  } from 'plugin/nf-validation'


/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT LOCAL MODULES/SUBWORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

//
// SUBWORKFLOW: Consisting of a mix of local and nf-core/modules
//
include { WRITE_METADATA  } from '../modules/local/write/main'
include { LOCIDEX_MERGE   } from '../modules/local/locidex/merge/main'
include { LOCIDEX_CONCAT  } from '../modules/local/locidex/concat/main'
include { COPY_FILE       } from '../modules/local/copyFile/main'
//include { MAP_TO_TSV      } from '../modules/local/maptotsv/main'
include { ARBORATOR       } from '../modules/local/arborator/main'
include { ARBOR_VIEW      } from '../modules/local/arborview/main'
//include { BUILD_CONFIG    } from '../modules/local/buildconfig/main'
include { ZIP_OUTPUT      } from '../modules/local/zippy/main'
include { BEAVE_CALC } from '../modules/local/beave_calc.nf'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT NF-CORE MODULES/SUBWORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

//
// MODULE: Installed directly from nf-core/modules
//
include { CUSTOM_DUMPSOFTWAREVERSIONS } from '../modules/nf-core/custom/dumpsoftwareversions/main'
include { loadIridaSampleIds          } from 'plugin/nf-iridanext'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/


workflow CLUSTER_SPLITTER {

    ch_versions = Channel.empty()

    // Track processed IDs
    def processedIDs = [] as Set
    def processedMLST = [] as Set

    pre_input = Channel.fromSamplesheet("input")
    // and remove non-alphanumeric characters in sample_names (meta.id), whilst also correcting for duplicate sample_names (meta.id)
    .map { meta, mlst_file ->
            if (params.ignore_empty_metadata_partition)
                if (meta.metadata_partition == "" || meta.metadata_partition == null || meta.metadata_partition == "null") return // Skip samples with empty partition metadata
            uniqueMLST = true
            if (!meta.id) {
                meta.id = meta.irida_id
            } else {
                // Non-alphanumeric characters (excluding _,-,.) will be replaced with "_"
                meta.id = meta.id.replaceAll(/[^A-Za-z0-9_.\-]/, '_')
            }
            // Ensure ID is unique by appending meta.irida_id if needed
            while (processedIDs.contains(meta.id)) {
                meta.id = "${meta.id}_${meta.irida_id}"
            }

            // Check if the MLST file is unique
            if (processedMLST.contains(mlst_file.baseName)) {
                uniqueMLST = false
            }
            // Add the ID to the set of processed IDs
            processedIDs << meta.id
            processedMLST << mlst_file.baseName

            tuple(meta, mlst_file, uniqueMLST)}
            .ifEmpty {
                error "No samples to process after filtering for empty metadata partitions. Please check your sample sheet and the value of --metadata_partition_name."
            }.loadIridaSampleIds()


    // For the MLST files that are not unique, rename them
    pre_input
        .branch { meta, mlst_file, uniqueMLST ->
            keep: uniqueMLST == true // Keep the unique MLST files as is
            replace: uniqueMLST == false // Rename the non-unique MLST files to avoid collisions
        }.set {mlst_file_rename}
    renamed_input = COPY_FILE(mlst_file_rename.replace)
    unchanged_input = mlst_file_rename.keep
        .map { meta, mlst_file, uniqueMLST ->
            tuple(meta, mlst_file) }
    input = unchanged_input.mix(renamed_input)

    // Metadata headers:
    metadata_headers = Channel.value(
        tuple(
            params.id_column, params.id_column2, params.metadata_partition_name, params.mlst_header,
            params.metadata_1_header, params.metadata_2_header,
            params.metadata_3_header, params.metadata_4_header,
            params.metadata_5_header, params.metadata_6_header,
            params.metadata_7_header, params.metadata_8_header,
            params.metadata_9_header, params.metadata_10_header,
            params.metadata_11_header, params.metadata_12_header,
            params.metadata_13_header, params.metadata_14_header,
            params.metadata_15_header, params.metadata_16_header,
            params.metadata_17_header, params.metadata_18_header,
            params.metadata_19_header, params.metadata_20_header,
            params.metadata_21_header, params.metadata_22_header,
            params.metadata_23_header, params.metadata_24_header,
            params.metadata_25_header, params.metadata_26_header,
            params.metadata_27_header, params.metadata_28_header,
            params.metadata_29_header, params.metadata_30_header,
            params.metadata_31_header, params.metadata_32_header,
            params.metadata_33_header, params.metadata_34_header,
            params.metadata_35_header, params.metadata_36_header,
            params.metadata_37_header, params.metadata_38_header,
            params.metadata_39_header, params.metadata_40_header,
            params.metadata_41_header, params.metadata_42_header,
            params.metadata_43_header, params.metadata_44_header,
            params.metadata_45_header, params.metadata_46_header,
            params.metadata_47_header, params.metadata_48_header,
            params.metadata_49_header, params.metadata_50_header)
        )



    // TODO: Need to verify stage in mode copy works with this solution
    metadata_rows = input.groupTuple(by: [0, 2]).map{
        // We get the file name for the mlst file only. As the WRITE_METADATA process
        // creates a list of grrovy paths staged in the locidex merge directory
        // which can be accessed by basename only
        meta, mlst_file -> tuple(meta.id, meta.irida_id, meta.metadata_partition, mlst_file[0],
        meta.metadata_1, meta.metadata_2, meta.metadata_3, meta.metadata_4,
        meta.metadata_5, meta.metadata_6, meta.metadata_7, meta.metadata_8,
        meta.metadata_9, meta.metadata_10, meta.metadata_11, meta.metadata_12,
        meta.metadata_13, meta.metadata_14, meta.metadata_15, meta.metadata_16,
        meta.metadata_17, meta.metadata_18, meta.metadata_19, meta.metadata_20,
        meta.metadata_21, meta.metadata_22, meta.metadata_23, meta.metadata_24,
        meta.metadata_25, meta.metadata_26, meta.metadata_27, meta.metadata_28,
        meta.metadata_29, meta.metadata_30, meta.metadata_31, meta.metadata_32,
        meta.metadata_33, meta.metadata_34, meta.metadata_35, meta.metadata_36,
        meta.metadata_37, meta.metadata_38, meta.metadata_39, meta.metadata_40,
        meta.metadata_41, meta.metadata_42, meta.metadata_43, meta.metadata_44,
        meta.metadata_45, meta.metadata_46, meta.metadata_47, meta.metadata_48,
        meta.metadata_49, meta.metadata_50)
    }.buffer(size: params.batch_size, remainder: true)


    metadata_partitions = WRITE_METADATA(metadata_headers, metadata_rows).results
    merged_outbreaks = LOCIDEX_MERGE(metadata_partitions) // TODO: need to add profile_ref flag
    out_data = BEAVE_CALC(merged_outbreaks.combined_profiles)
    out_data.numeric_summary.view()


    // Metadata rows:
    //metadata_rows = input.map{
    //    meta, mlst_files -> tuple(meta.id, meta.irida_id, meta.metadata_partition,
    //    meta.metadata_1, meta.metadata_2, meta.metadata_3, meta.metadata_4,
    //    meta.metadata_5, meta.metadata_6, meta.metadata_7, meta.metadata_8,
    //    meta.metadata_9, meta.metadata_10, meta.metadata_11, meta.metadata_12,
    //    meta.metadata_13, meta.metadata_14, meta.metadata_15, meta.metadata_16,
    //    meta.metadata_17, meta.metadata_18, meta.metadata_19, meta.metadata_20,
    //    meta.metadata_21, meta.metadata_22, meta.metadata_23, meta.metadata_24,
    //    meta.metadata_25, meta.metadata_26, meta.metadata_27, meta.metadata_28,
    //    meta.metadata_29, meta.metadata_30, meta.metadata_31, meta.metadata_32,
    //    meta.metadata_33, meta.metadata_34, meta.metadata_35, meta.metadata_36,
    //    meta.metadata_37, meta.metadata_38, meta.metadata_39, meta.metadata_40,
    //    meta.metadata_41, meta.metadata_42, meta.metadata_43, meta.metadata_44,
    //    meta.metadata_45, meta.metadata_46, meta.metadata_47, meta.metadata_48,
    //    meta.metadata_49, meta.metadata_50)
    //}.toList()
    //// Prepare MLST files for LOCIDEX_MERGE


    //write_metadata_headers = Channel.of(
    //    tuple(
    //        params.sample_header, params.mlst_alleles)
    //    )

    //write_metadata_rows = input.map{
    //    def meta = it[0]
    //    def mlst = it[1]
    //    tuple(meta.id,mlst)
    //}.toList()

    //merge_tsv = WRITE_METADATA (write_metadata_headers, write_metadata_rows).results.first() // MLST override file value channel
    //merged_alleles = input
    //.map { meta, mlst_file ->
    //    mlst_file
    //}.collect()


    // Merge MLST files into TSV

    // 1A) Divide up inputs into groups for LOCIDEX
    //def batchCounter = 1
    //grouped_ref_files = merged_alleles.flatten() //
    //    .buffer( size: params.batch_size, remainder: true )
    //            .map { batch ->
    //    def index = batchCounter++
    //    return tuple(index, batch)
    //}
    //// 1B) Run LOCIDEX

    //// Merging individual JSON-formatted genomic profile files
    //// into one TSV-formatted file:
    //merged = LOCIDEX_MERGE(grouped_ref_files, merge_tsv)
    //ch_versions = ch_versions.mix(merged.versions)

    //// LOCIDEX Step 2:
    //// Combine outputs

    //// LOCIDEX Concatenate

    //combined_merged = LOCIDEX_CONCAT(merged.combined_profiles.collect(),
    //merged.combined_error_report.collect(),
    //merged.combined_profiles.collect().flatten().count())

    //// Mapping metadata provided in the sample sheet
    //// into a Arborator-compatible TSV-formatted file:
    //merged_metadata_output = MAP_TO_TSV(metadata_headers, metadata_rows)
    //merged_metadata_path = merged_metadata_output.tsv_path
    //nonempty_column_headers = merged_metadata_output.nonempty_column_headers

    //// Build an Arborator config file if none was provided:
    //arborator_config = params.ar_config ? file(params.ar_config) : BUILD_CONFIG(nonempty_column_headers).config

    //// Arborator:
    //arborator_output = ARBORATOR(
    //    merged_profiles=combined_merged.combined_profiles,
    //    metadata=merged_metadata_path,
    //    configuration_file=arborator_config,
    //    id_column=ID_COLUMN,
    //    partition_col=params.metadata_partition_name,
    //    thresholds=params.ar_thresholds,
    //    tree_distances=params.ar_tree_distances,
    //    max_cpus=params.ar_max_cpus)

    //ch_versions = ch_versions.mix(arborator_output.versions)

    //// ArborView
    //trees = arborator_output.trees.flatten().map {
    //    tuple(it.getParent().getName(), it)
    //}

    //metadata_for_trees = arborator_output.metadata.flatten().map{
    //    tuple(it.getParent().getName(), it)
    //}

    //trees_meta = trees.join(metadata_for_trees)
    //tree_html = file("$projectDir/assets/ArborView.html")
    //ARBOR_VIEW(trees_meta, tree_html)

    //ch_versions = ch_versions.mix(ARBOR_VIEW.out.versions)

    //CUSTOM_DUMPSOFTWAREVERSIONS (
    //    ch_versions.unique().collectFile(name: 'collated_versions.yml')
    //)
    //// Zip outputs of arborator, ArborView, and software_version.yml if parameter 'true'
    //if (params.zip_cluster_results) {

    //    // Pass all (except the version.yml) for the process into one channel
    //    all_arborator_files = arborator_output.trees
    //        .combine(arborator_output.metadata)
    //        .combine(arborator_output.clusters_tsv)
    //        .combine(arborator_output.loci_summary)
    //        .combine(arborator_output.matrix_tsv)
    //        .combine(arborator_output.outliers)
    //        .combine(arborator_output.profiles)
    //        .combine(arborator_output.cluster_summary)
    //        .combine(arborator_output.metadata_excluded)
    //        .combine(arborator_output.metadata_included)
    //        .combine(arborator_output.threshold_map)
    //        .combine(arborator_output.run_json)

    //    // Renaming files to use the cluster (parent directory) of files
    //    // Follows the same renaming process as used in outdir (via conf/modules.confg)
    //    // Where the parent_directory for cluster files is prefixed to the name
    //    // Makes copy of file with new name in work-directory not produced by process
    //    all_arborator_files.flatten().map {
    //        file ->
    //        def elements = file.toString().tokenize(File.separator)
    //        def cluster_name = elements[-2]
    //        def file_name = elements[-1]

    //        repeated_file_names = ["tree.nwk", "metadata.tsv","clusters.tsv", "loci.summary.tsv", "matrix.tsv", "profile.tsv","outliers.tsv"]
    //        def new_name
    //        if (repeated_file_names.contains(file_name)) {
    //            new_name = cluster_name + "_" + file_name
    //        } else {
    //            new_name = file_name
    //        }
    //        def renamedFile = file.copyTo("${file.parent}/${new_name}")
    //        return renamedFile
    //    }.collect().set{renamed_arborator_files}

    //    ZIP_OUTPUT(ARBOR_VIEW.out.html.collect(),
    //        renamed_arborator_files,
    //        CUSTOM_DUMPSOFTWAREVERSIONS.out[0])
    //}

}


/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
