process WRITE_METADATA {
    tag "write metadata"
    label 'process_single'

    input:
    val metadata_headers
    //tuple val(partition), val(meta)
    //tuple val(partition), val(data)
    val metadata_rows

    output:
    tuple path("results.${task.index}.csv"), val(fofn), emit: results

    exec:
    fofn = []
    def separator = ','
    task.workDir.resolve("results.${task.index}.csv").withWriter { writer ->
        // Header:
        writer.writeLine(metadata_headers.join(separator))

        metadata_rows.each{ k, partition ->
                partition.each{
                    def arr_out = []
                    for(index in 0..<metadata_headers.size()){
                        if(index > it.size()){
                            arr_out[index] = ""
                        }else{
                            def index_val_out = it[index]
                            if(index_val_out.contains(separator)){
                                arr_out << "\"${it[index]}\""
                            }else{
                                arr_out << it[index]
                            }
                        }
                    }
                    writer.writeLine(arr_out.join(separator))
                    fofn.add(it[3])
                }

        }
    }
}
