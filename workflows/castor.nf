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
include { COPY_FILE       } from '../modules/local/copyFile/main'
include { ARBOR_VIEW      } from '../modules/local/arborview/main'
include { ZIP_OUTPUT      } from '../modules/local/zippy/main'
include { CODE_GEN } from '../modules/local/code_gen.nf'
include { BEAVE_CALC } from '../modules/local/beave_calc.nf'
include { BEAVE_CLUSTER } from '../modules/local/beave_cluster.nf'
include { MERGE_SUMMARIES } from '../modules/local/merge_summaries.nf'
include { MERGE_METADATA } from '../modules/local/merge_metadata.nf'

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


workflow CASTOR {

    ch_versions = Channel.empty()

    // Track processed IDs
    def processedIDs = [] as Set
    def processedMLST = [] as Set

    pre_input = Channel.fromSamplesheet("input")
    // and remove non-alphanumeric characters in sample_names (meta.id), whilst also correcting for duplicate sample_names (meta.id)
    .map { meta, mlst_file ->
            if (params.ignore_empty_metadata_partition)
                if (meta.metadata_partition == "" || meta.metadata_partition == null || meta.metadata_partition == "null") return // Skip samples with empty partition metadata
            def uniqueMLST = true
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
            params.id_column, params.id_column2,
            params.metadata_partition_name, params.mlst_header,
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



    metadata_rows = input.map{
        meta, mlst_file ->
            tuple(meta.metadata_partition, [meta.id, meta.irida_id, meta.metadata_partition, mlst_file,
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
                meta.metadata_49, meta.metadata_50])
    }
    .groupTuple()
    .buffer(size: params.batch_size, remainder: true)

    metadata_partitions = WRITE_METADATA(metadata_headers, metadata_rows).results
    // Staging all metadata here in advance to allow the code generator to see all
    // columns at once. This also means that codegeneration will only run once.
    generated_code = CODE_GEN(metadata_partitions.map{ it -> it[0]}.collect(), file(params.cluster_summary_config)).generated_code
    merged_outbreaks = LOCIDEX_MERGE(metadata_partitions) // TODO: need to add profile_ref flag
    out_data = BEAVE_CALC(merged_outbreaks.combined_profiles, generated_code)

    data_to_merge = out_data.numeric_summary.collect()
    output_prefix = channel.value("merge_summaries")
    delimiter = channel.value([])
    MERGE_SUMMARIES(data_to_merge, file(params.cluster_summary_config), output_prefix, delimiter)
    if(params.perform_denovo_clustering){
        // TODO: need to sort isolates before clustering so that the same linkage is generated each time
        BEAVE_CLUSTER(out_data.wgmlst, params.make_tree)
    }

    metadata_output_prefix = channel.value("metadata_summaries")
    metadata_delimiter = channel.value(",")
    MERGE_METADATA(metadata_partitions.map{it -> it[0]}.collect(), file(params.cluster_summary_config), metadata_output_prefix, metadata_delimiter)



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
