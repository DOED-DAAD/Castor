process WRITE_METADATA {
    tag "write metadata"
    label 'process_single'

    input:
    val metadata_headers
    val(metadata_rows)

    output:
    tuple path("results.csv"), val(fofn), emit: results

    exec:
    fofn = []
    task.workDir.resolve("results.csv").withWriter { writer ->
        // Header:
        writer.writeLine(metadata_headers.join(","))

        // Contents:
        metadata_rows.each {
            writer.writeLine(it.join(","))
            fofn.add(it[3])
        }
    }
}
