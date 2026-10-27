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
            def arr_out = []
            for(index in 0..<metadata_headers.size()){
                if(index > it.size()){
                    arr_out[index] = ""
                }else{
                    arr_out << it[index]
                }
            }
            //writer.writeLine(it.join(","))
            writer.writeLine(arr_out.join(","))
            fofn.add(it[3])
        }
    }
}
