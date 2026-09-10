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
    BASE="${basedir != 'UNDEFINED' ? basedir : '$PWD'}"
    WORKDIR="\$BASE/mdtest-${jobfile.baseName}"
    mkdir -p "\$WORKDIR"

    # DIAGNOSTIC (probe-backed-root): look up each per-iteration test directory
    # (a miss) BEFORE mdtest creates it, so the mkdir is probe-backed on the vfs
    # and the directory rename should take the tree-only path (0 backend LISTs).
    echo "PROBE_MARKER pre-stat start \$(date +%s.%N)"
    for it in \$(seq 0 \$(( ${iterations} - 1 ))); do
        stat "\$WORKDIR/#test-dir.\$it" >/dev/null 2>&1 || true
    done
    echo "PROBE_MARKER pre-stat done \$(date +%s.%N)"

    # Flags come from the job file (comment lines stripped). -w 0 keeps every
    # file 0-byte, so mdtest measures the metadata plane, not data transfer.
    ARGS="\$(grep -vE '^[[:space:]]*#' ${jobfile} | tr '\\n' ' ')"

    # --oversubscribe: the Fusion task container exposes fewer OpenMPI "slots"
    # than the requested ranks, so without it mpirun refuses to launch.
    mpirun --allow-run-as-root --oversubscribe -np ${ranks} \\
        mdtest -i ${iterations} -w 0 \$ARGS -d "\$WORKDIR" \\
        | tee ${results}

    # DIAGNOSTIC: publish the Fusion daemon debug log (FUSION_LOG_OUTPUT) into the
    # task workdir so the ListObjects prefixes and pre-mkdir lookups can be read.
    cp /tmp/fusion.log "\$BASE/fusion-debug.log" 2>/dev/null || true
    """
}
