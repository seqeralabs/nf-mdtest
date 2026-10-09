process MDTEST {

    tag "${jobfile.baseName}"
    publishDir "${params.outdir ?: 'results'}", mode: params.publish_dir_mode

    shell '/bin/bash', '-euo', 'pipefail'

    input:
    val basedir
    val ranks
    val iterations
    path jobfile

    output:
    path("*.txt"), emit: results

    script:
    def results = "${jobfile.baseName}.txt"
    """
    ${task.ext.mount ?: ''}

    BASE="${basedir != 'UNDEFINED' ? basedir : '$PWD'}"
    WORKDIR="\$BASE/mdtest-${jobfile.baseName}"

    # A retried task (e.g. after a spot reclaim) finds the killed attempt's
    # tree here, and mdtest would then fail to create over it.
    rm -rf "\$WORKDIR"
    mkdir -p "\$WORKDIR"

    # Flags come from the job file (comment lines stripped). -w 0 keeps every
    # file 0-byte, so mdtest measures the metadata plane, not data transfer.
    ARGS="\$(grep -vE '^[[:space:]]*#' ${jobfile} | tr '\\n' ' ')"

    # --oversubscribe: the Fusion task container exposes fewer OpenMPI "slots"
    # than the requested ranks, so without it mpirun refuses to launch.
    mpirun --allow-run-as-root --oversubscribe -np ${ranks} \\
        mdtest -i ${iterations} -w 0 \$ARGS -d "\$WORKDIR" \\
        | tee ${results}
    """
}
