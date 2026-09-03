#!/usr/bin/env nextflow

include { MDTEST } from './modules/mdtest'

workflow {
    ch_jobs = Channel.fromPath(params.job_files, checkIfExists: true)

    MDTEST(
        params.basedir ?: 'UNDEFINED',
        params.ranks,
        params.iterations,
        ch_jobs
    )
}
