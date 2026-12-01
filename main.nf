#!/usr/bin/env nextflow

include { MDTEST } from './modules/mdtest'

workflow {
    ch_jobs = channel.fromPath(resolveJobFiles(params.job_files), checkIfExists: true)

    MDTEST(
        params.basedir ?: 'UNDEFINED',
        params.ranks,
        params.iterations,
        ch_jobs,
    )
}

// Resolve a relative job_files glob against the launch directory first, then
// the pipeline's own directory, so the bundled assets/ workloads also work when
// Nextflow starts outside the checkout (as on Seqera Platform). Absolute paths
// and object-store URIs pass through unchanged.
def resolveJobFiles(glob) {
    if (!(glob instanceof CharSequence) || glob.startsWith('/') || glob.contains('://')) {
        return glob
    }
    def local = files(glob).findAll { f -> f.exists() }
    return local ? glob : "${projectDir}/${glob}"
}
