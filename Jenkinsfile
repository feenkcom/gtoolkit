import hudson.tasks.test.AbstractTestResultAction
import hudson.model.Actionable
import hudson.tasks.junit.CaseResult
import org.jenkinsci.plugins.workflow.steps.FlowInterruptedException

properties([
        parameters([
                choice(name: 'BUMP', choices: ['patch', 'minor', 'major'], description: 'What to bump when releasing'),
                booleanParam(name: 'RUN_TESTS', defaultValue: true, description: 'Run examples and tests during the build'),
                booleanParam(name: 'RUN_EXAMPLES_IN_PARALLEL', defaultValue: true, description: 'Run the GToolkit examples in parallel using all available CPU cores'),
                booleanParam(name: 'STOP_BUILDING_ON_FIRST_FAILED_AGENT', defaultValue: true, description: 'When examples fail on any agent, fail the build and abort all the other agents immediately instead of only notifying on Slack')
        ]),
        buildDiscarder(logRotator(numToKeepStr: '50')),
        disableConcurrentBuilds()
])
try {
    onBuildStarted()
    pipeline()
    def currentResult = currentBuild.result ?: 'SUCCESS'
    if (currentResult == 'SUCCESS') {
        postSuccess()
    }
} catch (e) {
    echo "Caught exception: $e; currentBuild.result: ${currentBuild.result}"
    def currentResult = currentBuild.result ?: 'FAILURE'
    if (currentResult == 'FAILURE') {
        postFailure(e)
    }
    // Since we're catching the exception in order to report on it,
    // we need to re-throw it, to ensure that the build is marked as failed
    throw e
} finally {
    def currentResult = currentBuild.result ?: 'SUCCESS'
    if (currentResult == 'UNSTABLE') {
        postUnstable()
    }
}

def pipeline() {
    new GlamorousToolkit(this,
            new Agent(Triplet.MacOS_Aarch64),
            [
                    "BUILD_URL"   : env.BUILD_URL,
                    "JOB_NAME"    : env.JOB_NAME,
                    "BUILD_NUMBER": env.BUILD_NUMBER,
                    "FRESH_BUILD" : true,
                    "CLEAN_UP"    : true
            ] + params).execute()
}

def postSuccess() {
    tsum = getTestSummary()
    slackSend(color: '#00FF00', message: "Successful <${env.BUILD_URL}|${env.JOB_NAME} [${env.BUILD_NUMBER}]>\n$tsum")
}

def postUnstable() {
    tfailed = getFailedTests()
    tsum = getTestSummary()
    slackSend(color: '#FFFF00', message: "Unstable <${env.BUILD_URL}/testReport|${env.JOB_NAME} [${env.BUILD_NUMBER}]>\nTest Summary: $tsum\n$tfailed")
}

def postFailure(e) {
    slackSend(color: '#FF0000', message: "Failed  <${env.BUILD_URL}/consoleFull|${env.JOB_NAME} [${env.BUILD_NUMBER}]> due to $e")
}

def onBuildStarted() {
    slackSend(color: '#FFFF00', message: ("Started <${env.BUILD_URL}|${env.JOB_NAME} [${env.BUILD_NUMBER}]>"))
}

/**
 * An entrance point into the Jenkins build of the Glamorous Toolkit.
 * Knows the build parameters and drives the high level stages of the build.
 * Decides on which Jenkins nodes it should run the build, examples and packaging steps.
 * @see Builder - which is responsible for building a tentative GlamorousToolkit image.
 */
class GlamorousToolkit {
    static final RELEASER_FOLDER = "gt-releaser"
    static final GTOOLKIT_FOLDER = "glamoroustoolkit"
    static final EXAMPLES_FOLDER = "gt-examples"
    static final LEPITER_WINDOWS = "C:/Users/Administrator/Documents/lepiter"
    static final LEPITER_UNIX = "~/Documents/lepiter"
    static final PHARO_IMAGE_URL = "https://dl.feenk.com/pharo/Pharo13.0-SNAPSHOT.build.755.sha.942a2dff5c.arch.64bit.zip"
    static final TENTATIVE_PACKAGE_WITHOUT_GT_WORLD = 'GlamorousToolkit-image-without-world.zip'
    static final TENTATIVE_PACKAGE = 'GlamorousToolkit-tentative.zip'
    // List of rust editor packages that includes examples.
    // It is listed separately because it is used in two places.
    // Please, use the "<PACKAGE-NAME>-RustEditor" package naming so it is detected by EDITOR_TEST_REPORTS.
    static final EDITOR_TEST_PACKAGES = '"GToolkit-Editor" "GToolkit-Pharo-Coder-Examples-RustEditor" "GToolkit4PetitParser2-RustEditor" "Gt4CSS-Examples-RustEditor" "Lepiter-Pharo-RustEditor"'
    static final TEST_OPTIONS = '--disable-deprecation-rewrites --skip-packages "GToolkit-Boxer" "Sparta-Cairo" "Sparta-Skia" "GToolkit-RemoteExamples-GemStone" "PythonBridge-Pharo" ' + EDITOR_TEST_PACKAGES
    // The rust editor examples, which TEST_OPTIONS skips. They need a windowing event loop, which
    // --interactive asks for: without it an example that renders an element declines to run and is
    // reported as a success. Grep a build log for LIB-EDITOR-EXAMPLE-SKIPPED to see which ran.
    static final EDITOR_TEST_OPTIONS = '--disable-deprecation-rewrites --interactive --packages ' + EDITOR_TEST_PACKAGES
    // One report per example class, named <package>-<class>-Examples.xml. Narrow on purpose: the broad
    // *.xml glob would re-report the main suite, which report_test_results has already collected.
    static final EDITOR_TEST_REPORTS = EXAMPLES_FOLDER + '/GToolkit-Editor-*-Examples.xml,' + EXAMPLES_FOLDER + '/*-RustEditor-*-Examples.xml'
    // The JUnit report of the parallel examples runner, archived as a build artifact in addition to being read by `junit`.
    static final PARALLEL_EXAMPLES_REPORT = 'ParallelExamples.xml'
    static final RELEASE_PACKAGE_TEMPLATE = 'GlamorousToolkit-{{os}}-{{arch}}-v{{version}}.zip'
    static final DOCKER_REPOSITORY = 'feenkcom/gtoolkit'
    static final DOCKER_TENTATIVE_TAG = 'tentative'
    // Label of the node that has the aws CLI and the instance role that may publish the transfer metrics.
    static final METRICS_LABEL = 'metrics-publisher'

    final Script script
    Agent agent

    final boolean runTests
    final boolean runExamplesInParallel
    final boolean stopBuildingOnFirstFailedAgent
    final String bump
    final boolean freshBuild
    final boolean cleanUp
    // Set once the first agent with failing examples has been announced on Slack.
    boolean earlyFailureNotified = false

    final String buildUrl
    final String jobName
    final int buildNumber

    String releaserVersion
    String installerVersion
    String gtoolkitVmVersion

    String gtoolkitVersion
    String gt4gemstoneCommitHash
    String gt4remoteCommitHash
    String gtWireEncodingCommitHash
    String gt4llmCommitHash
    String pythonBridgeCommitHash
    Map<String, String> artefacts

    final ArrayList<AgentJob> jobs
    // One record per stash/unstash of this build, collected by TimedTransfer and published by publish_transfer_metrics.
    final ArrayList<Map> transfers

    GlamorousToolkit(Script script, Agent agent, Map params) {
        this.script = script
        this.agent = agent
        this.runTests = params.RUN_TESTS
        this.runExamplesInParallel = params.RUN_EXAMPLES_IN_PARALLEL
        this.stopBuildingOnFirstFailedAgent = params.STOP_BUILDING_ON_FIRST_FAILED_AGENT
        this.freshBuild = params.FRESH_BUILD
        this.cleanUp = params.CLEAN_UP
        this.bump = params.BUMP

        this.buildUrl = params.BUILD_URL
        this.jobName = params.JOB_NAME
        this.buildNumber = params.BUILD_NUMBER.toInteger()

        this.gtoolkitVersion = null
        this.gt4gemstoneCommitHash = null
        this.gt4remoteCommitHash = null
        this.pythonBridgeCommitHash = null
        this.artefacts = [:]
        this.transfers = []

        jobs = [
                new TestAndPackage(this, new Agent(Triplet.MacOS_Aarch64), Triplet.MacOS_Aarch64).enable_editor_examples(),
                new TestAndPackage(this, new Agent(Triplet.MacOS_X86_64), Triplet.MacOS_X86_64).disable_tests(),
                new TestAndPackageWithPython(this, new Agent(Triplet.Linux_X86_64, "scooby-doo"), Triplet.Linux_X86_64),
                new TestAndPackage(this, new Agent(Triplet.Linux_Aarch64, "peter-pan"), Triplet.Linux_Aarch64),
                new TestAndPackage(this, new Agent(Triplet.Windows_X86_64, "daffy-duck"), Triplet.Windows_X86_64).add_release_target(Triplet.Windows_Aarch64).enable_editor_examples()
        ]

        // The GemStone examples run in parallel with the other examples on a dedicated agent.
        // With tests disabled there is nothing to run, so the agent is not started at all.
        if (this.runTests) {
            jobs.add(new GemstoneExamples(this, new Agent(Triplet.Linux_X86_64, "gemstone-examples"), Triplet.Linux_X86_64))
        }
    }

    void execute() {
        try {
            script.node(agent.label()) {
                check_notarization_access()
                build()
            }

            test_and_package()

            script.node(agent.label()) {
                release()
                releaseDockerImage()
            }
        }
        finally {
            publish_transfer_metrics()
        }
    }

    /**
     * Warns on Slack at the start of the build when Apple would refuse the notarization of the packages later,
     * so that somebody can fix it (for example accept a new agreement) while the build is still running.
     * It does not fail the build: the packaging stages run hours later and fail by themselves if the problem
     * is still there. `notarytool history` only lists past submissions, but it needs the same credentials,
     * team and signed agreements as `notarytool submit`. Other failures (for example a flaky network) only
     * print a warning in the console.
     */
    void check_notarization_access() {
        script.stage('Check Apple notarization') {
            def result = Notarytool.run(script, 'history', '', 'preflight')
            if (result.status != 0 && !Notarytool.warn_if_blocked(script, 'Apple notarization pre-check', result)) {
                script.echo "WARNING: notarytool pre-check failed (exit ${result.status}) for an unclear reason; the build goes on."
            }
        }
    }

    /**
     * Publishes the stash and unstash times of this build to CloudWatch. Last, so that it includes the transfers
     * of the Release stage, and in a finally, so that failed and aborted builds report too.
     * It never fails the build, and a missing or busy node only skips the metrics after the timeout.
     */
    void publish_transfer_metrics() {
        if (script.env.BRANCH_NAME != 'main' || transfers.isEmpty()) {
            return
        }

        script.stage('Metrics') {
            script.catchError(buildResult: 'SUCCESS', stageResult: 'UNSTABLE') {
                script.timeout(time: 5, unit: 'MINUTES') {
                    script.node(METRICS_LABEL) {
                        TimedTransfer.publish(script, transfers)
                    }
                }
            }
        }
    }

    void build() {
        script.checkout script.scm

        read_tool_versions()
        new Builder(this, agent).execute()
    }

    /**
     * Warns on Slack, at most once per build, that examples are failing, without waiting for the other agents.
     * It aborts nothing: it lets users decide whether to stop the build and pick up new commits.
     * Its look differs from the final Successful/Unstable/Failed messages.
     */
    void notify_first_failed_examples(Triplet target, int failCount, int totalCount) {
        if (earlyFailureNotified) {
            return
        }
        earlyFailureNotified = true

        try {
            def failedTests = script.getFailedTests()
            def headline = stopBuildingOnFirstFailedAgent
                    ? "*Examples fail* on ${target.short_label()} (${failCount} of ${totalCount}). *Stopping the whole build: all other agents are being aborted.*"
                    : "*Examples already fail* on ${target.short_label()} (${failCount} of ${totalCount})."
            script.slackSend(color: '#FF8C00', message: "${headline}\n<${script.env.BUILD_URL}testReport|${script.env.JOB_NAME} [${script.env.BUILD_NUMBER}]>\n${failedTests}")
        } catch (e) {
            script.echo "Could not send the early failed examples notification: ${e}"
        }
    }

    void test_and_package() {
        def testers = [:]
        for (x in jobs) {
            def job = x
            def shouldPropagate = true
            
            // Create a map to pass in to the 'parallel' step so we can fire all the builds at once
            testers[job.agent] = {
                try { job.execute() }
                catch(e) {
                    if (shouldPropagate) { throw e }
                }
            }
        }

        // With STOP_BUILDING_ON_FIRST_FAILED_AGENT, an error thrown by one agent aborts the branches of all the others.
        if (stopBuildingOnFirstFailedAgent) {
            testers.failFast = true
        }
        script.parallel testers
    }

    /**
     * Prepare GToolkit Docker images and push them into a Docker hub.
     */
    void releaseDockerImage() {
        def currentResult = script.currentBuild.result ?: 'SUCCESS'
        // we must not release if the build is not successful until this point
        if (currentResult != 'SUCCESS') {
            return;
        }

        script.stage("Docker") {
            doReleaseDockerImage()
        }
    }

    void doReleaseDockerImage() {
        def dockerJobs = [:]

        // platformsArgument is picked from https://hub.docker.com/_/ubuntu, latest tag that we currently use in our Dockerfile
        def jobAMD = new DockerOneArchTentativeImage(this, new Agent(Triplet.Linux_X86_64, "scooby-doo"), Triplet.Linux_X86_64, "linux/amd64")
        def jobARM = new DockerOneArchTentativeImage(this, new Agent(Triplet.Linux_Aarch64, "peter-pan"), Triplet.Linux_Aarch64, "linux/arm64/v8")

        // Create a map to pass in to the 'parallel' step so we can fire all the builds at once
        dockerJobs[jobAMD.agent] = { jobAMD.execute() }
        dockerJobs[jobARM.agent] = { jobARM.execute() }

        script.parallel dockerJobs

        def currentResult = script.currentBuild.result ?: 'SUCCESS'
        // we must not release if the build is not successful until this point
        if (currentResult != 'SUCCESS') {
            return;
        }

        // Publish all manifests as one multi-architecture manifest
        def tentativeImageNames = [jobAMD.tentative_image_name(), jobARM.tentative_image_name() ]
        def multiArchJob = new DockerMultiArchImage(this, new Agent(Triplet.Linux_X86_64, "scooby-doo"), Triplet.Linux_X86_64, tentativeImageNames)

        multiArchJob.execute()
    }

    void release() {
        def currentResult = script.currentBuild.result ?: 'SUCCESS'
        // we must not release if the build is not successful until this point
        if (currentResult != 'SUCCESS') {
            return;
        }

        script.stage("Release") {
            doRelease()
        }
    }

    void doRelease() {
        def artefacts_to_release = ""
        this.artefacts.each {
            key, path ->
                TimedTransfer.unstash(script, transfers, "${key}", path)
                script.echo "Unstashed ${key} as ${path}"
                artefacts_to_release += "${path} "
        }

        // Remove the gt-extra folder so it does not influence the release.
        agent.platform().delete_directory(script, "${RELEASER_FOLDER}/gt-extra")

        download_releaser()

        script.sshagent(credentials: ['jenkins-ubuntu-node-aliaksei-syrel']) {
            agent.platform().exec(
                    script,
                    "./gt-installer",
                    "--verbose " +
                            "--workspace ${RELEASER_FOLDER} " +
                            "run-releaser " +
                            "--bump ${bump}")
        }

        script.withCredentials([script.string(credentialsId: 'githubrelease', variable: 'GITHUB_TOKEN')]) {
            agent.platform().exec(script,
                    "./feenk-releaser",
                    "--owner feenkcom " +
                            "--repo gtoolkit " +
                            "--token GITHUB_TOKEN " +
                            "release " +
                            "--version ${gtoolkitVersion} " +
                            "--auto-accept " +
                            "--assets ${artefacts_to_release}")
        }

        script.sshagent(credentials: ['jenkins-ubuntu-node-aliaksei-syrel']) {
            script.sh "chmod +x ./scripts/build/*.sh"
            script.sh "./scripts/build/upload.sh"
        }

        script.withCredentials([script.sshUserPrivateKey(credentialsId: '31ee68a9-4d6c-48f3-9769-a2b8b50452b0', keyFileVariable: 'REMOTE_IDENTITY_FILE', passphraseVariable: '', usernameVariable: 'REMOTE_USERNAME')]) {
            def remote = [:]
            remote.name = 'deploy'
            remote.host = 'sftp.feenk.com'
            remote.user = script.env.REMOTE_USERNAME
            remote.identityFile = script.env.REMOTE_IDENTITY_FILE
            remote.allowAnyHosts = true
            script.sshScript remote: remote, script: "scripts/build/update-latest-links.sh"
        }
    }

    void stash_for_release(String path, String key = null) {
        this.stash_internally(path, key)
        this.artefacts[key ?: path] = path
    }

    void stash_internally(String path, String key = null) {
        script.echo "About to stash ${path} as ${key ?: path}"
        TimedTransfer.stash(script, transfers, path, key ?: path)
        script.echo "Stashed ${path} as ${key ?: path}"
    }

    /**
     * Reads and remembers versions of the tools used during the build from .version files
     */
    void read_tool_versions() {
        script.stage('Read tool versions') {
            this.releaserVersion = script.sh(
                    script: "cat feenk-releaser.version",
                    returnStdout: true
            ).trim()
            this.installerVersion = script.sh(
                    script: "cat gtoolkit-builder.version",
                    returnStdout: true
            ).trim()
            this.gtoolkitVmVersion = script.sh(
                    script: "cat gtoolkit-vm.version",
                    returnStdout: true
            ).trim()
            script.echo "Will install using gtoolkit-installer ${installerVersion}"
            script.echo "Will release using gtoolkit-vm ${gtoolkitVmVersion}"
            script.echo "Will release using feenk-releaser ${releaserVersion}"
            script.echo "Will run tests: ${runTests}"
            script.echo "Will run examples in parallel: ${runExamplesInParallel}"
        }
    }

    void download_releaser() {
        agent.platform().download_executable(script, releaser_url(), "feenk-releaser")
    }

    String releaser_url() {
        return "https://github.com/feenkcom/releaser-rs/releases/download/${releaserVersion}/feenk-releaser-${agent.host().toString()}"
    }
}

class Builder extends AgentJob {
    Builder(GlamorousToolkit build, Agent agent) {
        super(build, agent)
    }

    @java.lang.Override
    void execute() {
        try {
            script.echo "Will build pre-release image on ${agent.label()}"
            script.echo "Building on host: ${agent.host()}"
            cleanUp()
            load_latest_commit()
            read_gtoolkit_versions()
            package_image() }
        finally
            { archive_artifacts() }
    }

    void load_latest_commit() {
        script.stage('Load latest commit') {
            download_installer()
            build_without_gt_world()
            on_commits_loaded()
        }
    }

    void on_commits_loaded() {
        def newCommitFiles = script.findFiles(glob: 'gt-releaser/newcommits*.txt')
        for (int i = 0; i < newCommitFiles.size(); ++i) {
            def new_commits = script.readFile(newCommitFiles[i].path)
            script.slackSend(color: '#00FF00', message: "Commits from <${script.env.BUILD_URL}|${script.env.JOB_NAME} [${script.env.BUILD_NUMBER}]>:\n ${new_commits}")
        }
    }

    void read_gtoolkit_versions() {
        build.gtoolkitVersion = platform().exec_stdout(script,
                "./gt-installer",
                "--workspace ${GlamorousToolkit.RELEASER_FOLDER} print-gtoolkit-image-version")

        build.gt4gemstoneCommitHash = platform().exec_stdout(script,
                "git",
                "rev-parse HEAD",
                "${GlamorousToolkit.RELEASER_FOLDER}/pharo-local/iceberg/feenkcom/gt4gemstone")

        build.gt4remoteCommitHash = platform().exec_stdout(script,
                "git",
                "rev-parse HEAD",
                "${GlamorousToolkit.RELEASER_FOLDER}/pharo-local/iceberg/feenkcom/gtoolkit-remote")
        
        build.gtWireEncodingCommitHash = platform().exec_stdout(script,
                "git",
                "rev-parse HEAD",
                "${GlamorousToolkit.RELEASER_FOLDER}/pharo-local/iceberg/feenkcom/gtoolkit-wireencoding")
        
        build.gt4llmCommitHash = platform().exec_stdout(script,
                "git",
                "rev-parse HEAD",
                "${GlamorousToolkit.RELEASER_FOLDER}/pharo-local/iceberg/feenkcom/gt4llm")

        build.pythonBridgeCommitHash = platform().exec_stdout(script,
                "git",
                "rev-parse HEAD",
                "${GlamorousToolkit.RELEASER_FOLDER}/pharo-local/iceberg/feenkcom/PythonBridge")

        script.echo "We expect to release gtoolkit ${build.gtoolkitVersion}"
        script.echo "We expect to release gt4gemstone ${build.gt4gemstoneCommitHash}"
        script.echo "We expect to release gtoolkit-remote ${build.gt4remoteCommitHash}"
        script.echo "We expect to release gtoolkit-wireencoding ${build.gtWireEncodingCommitHash}"
        script.echo "We expect to release gt4llm ${build.gt4llmCommitHash}"

        script.echo "We expect to use PythonBridge ${build.pythonBridgeCommitHash}"
    }

    void build_without_gt_world() {
        if (!build.freshBuild) {
            script.echo "Skipping the loading of the latest commit due to the non-fresh build"
            return
        }
        /// the following loads glamorous toolkit without opening GT world
        script.sshagent(credentials: ['jenkins-ubuntu-node-aliaksei-syrel']) {
            platform().exec(
                    script,
                    "./gt-installer",
                    "--verbose " +
                            "--workspace ${GlamorousToolkit.RELEASER_FOLDER} " +
                             "release-build " +
                            "--app-version ${build.gtoolkitVmVersion} " +
                            "--loader cloner " +
                            "--image-url ${GlamorousToolkit.PHARO_IMAGE_URL} " +
                            "--bump ${build.bump} " +
                            "--no-gt-world")
        }
    }

    void package_image() {
        script.stage('Package image') {
            // make a copy from RELEASER_FOLDER to the default folder
            platform().exec(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.RELEASER_FOLDER} copy-to")
            // clean the ssh keys and remove iceberg repositories
            platform().exec(script, "./gt-installer", "--verbose clean-up")
            // package without gt-world
            platform().exec(script, "./gt-installer", "--verbose package-tentative ${GlamorousToolkit.TENTATIVE_PACKAGE_WITHOUT_GT_WORLD}")
            // open gt world
            platform().exec(script, "./gt-installer", "--verbose start")
            // package with gt-world opened, ready to run tests
            platform().exec(script, "./gt-installer", "--verbose package-tentative ${GlamorousToolkit.TENTATIVE_PACKAGE}")

            build.stash_for_release(GlamorousToolkit.TENTATIVE_PACKAGE_WITHOUT_GT_WORLD)
            build.stash_internally(GlamorousToolkit.TENTATIVE_PACKAGE)
        }
    }

    void archive_artifacts() {
        def artifacts_dir = "artifacts/${agent.host()}"
        script.sh """
           echo "Archiving .logs from \$(pwd)"
           mkdir -p ${artifacts_dir}
           rm -rf ${artifacts_dir}/*
           if ls glamoroustoolkit/*.log &> /dev/null; then
              echo "Archiving glamoroustoolkit .logs"
              mkdir ${artifacts_dir}/glamoroustoolkit
              mv -v glamoroustoolkit/*.log ${artifacts_dir}/glamoroustoolkit/
           fi
           if ls gt-examples/*.log &> /dev/null; then
              echo "Archiving gt-examples .logs"
              mkdir ${artifacts_dir}/gt-examples
              mv -v gt-examples/*.log ${artifacts_dir}/gt-examples/
              if ls gt-examples/workerLogs/*.log &> /dev/null; then
                 echo "Archiving workerLogs .logs"
                 mv -v gt-examples/workerLogs/*.log ${artifacts_dir}/gt-examples/
                 mv -v gt-examples/workerLogs/*.lock ${artifacts_dir}/gt-examples/
              fi
              if ls gt-examples/*.ston &> /dev/null; then
                 echo "Archiving ston objects"
                 mv -v gt-examples/*.ston ${artifacts_dir}/gt-examples/
              fi
           fi
           if ls gt-releaser/*.log &> /dev/null; then
              echo "Archiving gt-releaser.logs"
              mkdir ${artifacts_dir}/gt-releaser
              mv -v gt-releaser/*.log ${artifacts_dir}/gt-releaser/
           fi
           for dir in glamoroustoolkit gt-examples gt-releaser; do
              if [ -f \$dir/crash.dmp ]; then
                 echo "Archiving \$dir crash.dmp"
                 mkdir -p ${artifacts_dir}/\$dir
                 mv -v \$dir/crash.dmp ${artifacts_dir}/\$dir/
              fi
           done
        """
        script.archiveArtifacts(artifacts: 'artifacts/**/*.log,artifacts/**/crash.dmp,artifacts/**/*.ston', allowEmptyArchive: true)
        // The new commits of all repositories, written by the releaser (see on_commits_loaded). Missing for non-fresh builds.
        script.archiveArtifacts(artifacts: "${GlamorousToolkit.RELEASER_FOLDER}/newcommits.json", allowEmptyArchive: true)
    }
}

/**
 * Build and publish a new tentative one-arch image with Glamorous Toolkit of a just released version.
 *
 * Images are published at Docker Hub. See https://hub.docker.com/r/feenkcom/gtoolkit.
 */
class DockerOneArchTentativeImage extends AgentJob {
    final Triplet target

    /**
     * I define platform names that are supposed to build image(s) for.
     * See `docker buildx build --platform` argument for more details.
     */
    final String platformsArgument

    DockerOneArchTentativeImage(GlamorousToolkit build, Agent agent, Triplet target, String platformsArgument) {
        super(build, agent)
        this.target = target
        this.platformsArgument = platformsArgument
    }

    @java.lang.Override
    void execute() {
        script.node(agent.label()) {
            create_and_publish_image()
        }
    }

    /**
     * Return an image tag name that includes repository name and a GToolkit version number.
     * @return docker image tag, e.g., feenkcom/gtoolkit:tentative-x86_64-unknown-linux-gnu
     */
    @NonCPS
    String tentative_image_name() {
        return "${GlamorousToolkit.DOCKER_REPOSITORY}:${GlamorousToolkit.DOCKER_TENTATIVE_TAG}-${target.toString()}".toString()
    }

    /**
     * I use `docker buildx build` to build and publish GToolkit images.
     *
     * Dockerfile and other relevant files are available at scripts/docker/gtoolkit.
     * Those files are packed for Jenkins builds using `gt-installer`, see
     * https://github.com/feenkcom/gtoolkit-maestro-rs/blob/main/src/tools/tentative.rs#L49.
     *
     * I use a `gtoolkit` builder (see the `--builder gtoolkit` argument). The builder was created using
     * on Linux x86-64: `docker buildx create --name gtoolkit --node gtoolkit-amd64 --platform linux/amd64 --bootstrap --use default`
     * on Linux ARM64: `docker buildx create --name gtoolkit --node gtoolkit-arm64 --platform linux/arm64 --bootstrap --use default`
     *
     * Use `docker buildx ls` to list all available builders.
     */
    void create_and_publish_image() {
        // Display docker information (for a debug purpose only)
        platform().exec(script, "docker", "info")
        // Login to the Docker Hub.
        // Note, that the first login in a new machine must happen from a user terminal
        // using `docker login -u feenkcom --password-stdin`. Token can be generated with read and write access
        // at https://hub.docker.com/settings/security.
        platform().exec(script, "docker", "login")
        // Build and publish GToolkit tentative image
        platform().exec(script, "docker", "buildx --builder gtoolkit build --pull --platform ${platformsArgument} --tag ${this.tentative_image_name()} --push glamoroustoolkit".toString())
    }
}

/**
 * Create a new multi-arch image based on source images.
 *
 * Multi-arch image is a collection of images for different platforms (architectures), e.g., Linux x86_64, Linux AMD64.
 * Images are published at Docker Hub. See https://hub.docker.com/r/feenkcom/gtoolkit.
 */
class DockerMultiArchImage extends AgentJob {
    final Triplet target

    /**
     * Source images are strings in a form of feenkcom/gtoolkit:tentative-*,
     * e.g., feenkcom/gtoolkit:tentative-x86_64-unknown-linux-gnu.
     * Those images are created by DockerOneArchTentativeImage.
     */
    final ArrayList<String> sourceImageNames

    DockerMultiArchImage(GlamorousToolkit build, Agent agent, Triplet target, ArrayList<String> sourceImageNames) {
        super(build, agent)
        this.target = target
        this.sourceImageNames = sourceImageNames
    }

    @java.lang.Override
    void execute() {
        script.node(agent.label()) {
            create_multi_arch_images()
        }
    }

    /**
     * Return an image tag name that includes repository name and a GToolkit version number.
     * @return docker image tag, e.g., feenkcom/gtoolkit:v0.8.3085
     */
    String multi_arch_version_name() {
        return "${GlamorousToolkit.DOCKER_REPOSITORY}:${build.gtoolkitVersion}".toString()
    }

    /**
     * Return an image tag name that includes repository name and a latest version name.
     * @return docker image tag in a form feenkcom/gtoolkit:latest
     */
    static String multi_arch_latest_name() {
        return "${GlamorousToolkit.DOCKER_REPOSITORY}:latest".toString()
    }

    /**
     * I create and publish two images, one under the GToolkit version number, and another one under the latest tag.
     */
    void create_multi_arch_images() {
        def amends = this.sourceImageNames.join(" ")
        platform().exec(script, "docker", "buildx imagetools create --tag ${this.multi_arch_version_name()} ${amends}".toString())
        platform().exec(script, "docker", "buildx imagetools create --tag ${multi_arch_latest_name()} ${amends}".toString())
    }
}

class TestAndPackage extends AgentJob {
    final Triplet target
    boolean runTests
    boolean runEditorExamples
    boolean runParallelExamples
    ArrayList<Triplet> extraTargets

    TestAndPackage(GlamorousToolkit build, Agent agent, Triplet target) {
        super(build, agent)
        this.target = target
        this.runTests = build.runTests
        // Off by default, enabled per target. Only MacOS and Windows get a VM carrying libEditor, see
        // prepare_for_testing, and only MacOS has ever run GlamorousToolkit interactively on CI, which
        // `gt-installer start` does in the Package image stage.
        this.runEditorExamples = false
        this.runParallelExamples = build.runExamplesInParallel
        this.extraTargets = []
    }

    @NonCPS
    TestAndPackage disable_tests() {
        this.runTests = false
        return this
    }

    @NonCPS
    TestAndPackage enable_editor_examples() {
        this.runEditorExamples = true
        return this
    }

    @NonCPS
    TestAndPackage add_release_target(Triplet target) {
        this.extraTargets.add(target)
        return this
    }

    @java.lang.Override
    void execute() {
            script.node(agent.label()) {
                try {
                    setup_node()
                    run_tests()
                    create_release_package() }
                finally
                    { archive_artifacts() }
            }
    }

    void setup_node() {
        configure_git()

        // Only unpackage tentative when running on a different node
        if (agent != build.agent) {
            script.stage("Unpackage " + target.short_label()) {
                cleanUp()
                unpackage_tentative()
            }
        }
    }

    void unpackage_tentative() {
        TimedTransfer.unstash(script, build.transfers, "${GlamorousToolkit.TENTATIVE_PACKAGE}", GlamorousToolkit.TENTATIVE_PACKAGE)
        download_installer()
        platform().exec(script, "./gt-installer", "--verbose unpackage-tentative ${GlamorousToolkit.TENTATIVE_PACKAGE}")
    }

    void run_tests() {
        if (runTests) {
            script.stage("Test " + target.short_label()) {
                script.timeout(time: 240, unit: 'MINUTES') {
                    prepare_for_testing()
                    try {
                        run_extra_examples()
                        run_gtoolkit_examples()
                        run_pharo_tests()
                    } finally {
                        report_test_results()
                    }
                }
            }
            run_editor_examples()
        }
    }

    /**
     * Runs the examples of the rust text editor, which the main example run skips.
     *
     * A stage of its own so that a failure here is not mistaken for a failure of the main suite, and
     * so the two can be read apart in Blue Ocean. It relies on the Test stage having prepared
     * EXAMPLES_FOLDER, so it must run after it, not instead of it.
     */
    void run_editor_examples() {
        if (!runEditorExamples) {
            return
        }

        script.stage("Examples Editor " + target.short_label()) {
            script.timeout(time: 30, unit: 'MINUTES') {
                delete_lepiter_directory()
                // exec_ui, not exec: on Linux it supplies the X display that --interactive draws into.
                platform().exec_ui(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} test ${GlamorousToolkit.EDITOR_TEST_OPTIONS}")
                report_editor_test_results()
            }
        }
    }

    /**
     * Reports the results of the rust editor examples only.
     * Needed because report_test_results has already run inside the Test stage.
     */
    void report_editor_test_results() {
        handle_failed_examples(script.junit(GlamorousToolkit.EDITOR_TEST_REPORTS))
    }

    void prepare_for_testing() {
        // make a copy from GTOOLKIT_FOLDER to the EXAMPLES_FOLDER
        platform().exec(script, "./gt-installer", "--verbose copy-to ${GlamorousToolkit.EXAMPLES_FOLDER}  --include-app false")

        if (platform() == Platform.MacOS || platform() == Platform.Windows) {
            script.withCredentials([
                script.string(credentialsId: 'editor-customer-id', variable: 'FEENK_CUSTOMER_ID'),
                script.string(credentialsId: 'editor-private-key', variable: 'FEENK_CUSTOMER_KEY')
            ]) {
                platform().exec(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} download vm --customer-level pro")
            }
        }
        else {
            platform().exec(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} download vm --customer-level regular")
        }

        // On Windows we must disable the firewall for the exe, otherwise there will be no internet access when running examples / tests
        if (platform() == Platform.Windows) {
            script.powershell "netsh advfirewall firewall add rule name='Gt Examples cli exe' dir=in action=allow program='${GlamorousToolkit.EXAMPLES_FOLDER}\\bin\\GlamorousToolkit-cli.exe' enable=yes"
        }
    }

    /**
      * Runs the GToolkit examples. The serial runner has a 45-minute activity timeout.
      * The parallel runner uses a total timeout because its worker results are reported at completion.
      */
    void run_gtoolkit_examples() {
        delete_lepiter_directory()
        if (runParallelExamples) {
            script.timeout(time: 80, unit: 'MINUTES', activity: true) {
                platform().exec_ui(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} test ${GlamorousToolkit.TEST_OPTIONS} --parallel-examples")
            }
        } else {
            script.timeout(time: 45, unit: 'MINUTES', activity: true) {
                platform().exec_ui(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} test ${GlamorousToolkit.TEST_OPTIONS}")
            }
        }
    }

    void run_extra_examples() {

    }

    /**
     * Runs Pharo TestCase in a few selected packages to verify that the VM works good enough to support base Pharo features.
     */
    void run_pharo_tests() {
        delete_lepiter_directory()
        platform().exec_ui(script, "./gt-installer", "--verbose --workspace ${GlamorousToolkit.EXAMPLES_FOLDER} test --packages 'Zinc.*' 'Zodiac.*'")
    }

    /**
     * Analyses and reports the test results.
     * Should be executed after running all examples and tests.
     */
    void report_test_results(boolean allowEmptyResults = false) {
        handle_failed_examples(script.junit(testResults: "${GlamorousToolkit.EXAMPLES_FOLDER}/*.xml",
                allowEmptyResults: allowEmptyResults))
    }

    /**
     * Common reaction to a junit summary, shared by all example reports: notifies on Slack about the first failing agent
     * and, with STOP_BUILDING_ON_FIRST_FAILED_AGENT, fails this agent so that `parallel` (failFast) aborts all the others.
     */
    void handle_failed_examples(summary) {
        if (summary == null || summary.failCount <= 0) {
            return
        }

        try {
            build.notify_first_failed_examples(target, summary.failCount, summary.totalCount)
        } catch (e) {
            script.echo "Could not notify about failed examples: ${e}"
        }

        if (build.stopBuildingOnFirstFailedAgent) {
            script.echo "STOP_BUILDING_ON_FIRST_FAILED_AGENT: examples failed on ${target.short_label()}, aborting all the other agents."
            // Outside the try above on purpose: this error must propagate to `parallel` (failFast).
            script.error("Examples failed on ${target.short_label()} (${summary.failCount} of ${summary.totalCount}); stopping the whole build, other agents are aborted (STOP_BUILDING_ON_FIRST_FAILED_AGENT).")
        }
    }

    /**
     * Create a package ready for release
     */
    void create_release_package() {
        def currentResult = script.currentBuild.result ?: 'SUCCESS'
        // we must not package the build if not successful until this point
        if (currentResult != 'SUCCESS') {
            return;
        }

        create_release_package_for_target(this.target)
        for(int target in this.extraTargets) {
            create_release_package_for_target(target)
        }
    }

    void create_release_package_for_target(Triplet target) {
        script.stage("Package " + target.short_label()) {
            def targetString = target.toString()
            def release_package = platform().exec_stdout(script, "./gt-installer", "package-release \"${GlamorousToolkit.RELEASE_PACKAGE_TEMPLATE}\" --target \"${targetString}\"")
            script.echo "Created release package ${release_package}"
            sign_package(release_package, target)
            build.stash_for_release(release_package, targetString)
        }
    }

    /**
     * Sign the prepared package.
     * Only supported when targeting MacOS.
     */
    void sign_package(String release_package, Triplet target) {
        if (target.platform() != Platform.MacOS) {
            return
        }

        def result = Notarytool.run(script, 'submit', "--wait ${release_package}", release_package)
        if (result.status != 0) {
            Notarytool.fail(script, "Notarization of ${release_package}", result)
        }

        script.echo "Signed release package ${release_package}"
    }

    /**
     * Directory the logs are collected in. Jobs that run on the same host must not share it,
     * otherwise archiving overwrites the logs of one another.
     */
    String artifacts_dir_name() {
        return "artifacts/${agent.host()}"
    }

    void archive_artifacts() {
        def artifacts_dir = artifacts_dir_name()
        agent.platform().delete_directory(script, "${artifacts_dir}")
        agent.platform().prepare_for_archive(script, "${artifacts_dir}", "glamoroustoolkit")
        agent.platform().prepare_for_archive(script, "${artifacts_dir}", "gt-releaser")
        agent.platform().prepare_for_archive(script, "${artifacts_dir}", "gt-examples")
        agent.platform().prepare_directory_for_archive(script, "${artifacts_dir}", GlamorousToolkit.EXAMPLES_FOLDER, "pharo-local/scripter")
        agent.platform().prepare_directory_for_archive(script, "${artifacts_dir}", GlamorousToolkit.EXAMPLES_FOLDER, "workerLogs")
        // Written by the `--parallel-examples` runner (`GtRlParallelExamplesCommandLineHandler>>#writeReportFor:`) into the working directory.
        agent.platform().prepare_file_for_archive(script, "${artifacts_dir}", GlamorousToolkit.EXAMPLES_FOLDER, GlamorousToolkit.PARALLEL_EXAMPLES_REPORT)
        script.archiveArtifacts(artifacts: 'artifacts/**/*.log,artifacts/**/*.ston,artifacts/**/crash.dmp,artifacts/**/gt-examples/pharo-local/scripter/**/*,artifacts/**/gt-examples/workerLogs/**/*,artifacts/**/gt-examples/' + GlamorousToolkit.PARALLEL_EXAMPLES_REPORT, allowEmptyArchive: true)
    }
}

/**
 * Linux x86_64 job that clones the remote repositories (GemStone, remote, wire encoding, llm and
 * PythonBridge) next to the examples. Shared by the Python and the GemStone jobs.
 */
abstract class TestAndPackageWithRemoteRepositories extends TestAndPackage {
    static final GEMSTONE_FOLDER = "remote-gemstone"

    TestAndPackageWithRemoteRepositories(GlamorousToolkit build, Agent agent, Triplet target) {
        super(build, agent, target)

        if (agent.host() != Triplet.Linux_X86_64) {
            script.error "Gemstone build is only supported on x86_64 linux"
        }
    }

    @Override
    void prepare_for_testing() {
        super.prepare_for_testing()

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            rm -rf gt4gemstone
            git clone https://github.com/feenkcom/gt4gemstone.git 
            cd gt4gemstone 
            git checkout ${build.gt4gemstoneCommitHash}
        """

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            rm -rf gtoolkit-remote
            git clone https://github.com/feenkcom/gtoolkit-remote.git
            cd gtoolkit-remote 
            git checkout ${build.gt4remoteCommitHash}
        """

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            rm -rf gtoolkit-wireencoding
            git clone https://github.com/feenkcom/gtoolkit-wireencoding.git
            cd gtoolkit-wireencoding
            git checkout ${build.gtWireEncodingCommitHash}
        """

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            rm -rf gt4llm
            git clone https://github.com/feenkcom/gt4llm.git
            cd gt4llm
            git checkout ${build.gt4llmCommitHash}
        """

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            chmod +x gt4gemstone/scripts/*.sh
            chmod +x gt4gemstone/scripts/release/*.sh
            chmod +x gtoolkit-remote/scripts/*.sh
        """

        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            rm -rf PythonBridge
            git clone https://github.com/feenkcom/PythonBridge.git 
            cd PythonBridge 
            git checkout ${build.pythonBridgeCommitHash}
            chmod +x scripts/*.sh
        """

        script.sh """
            pushd ~
            rm -f gem*.log
            popd
        """
    }
}

/**
 * Runs the GToolkit examples and tests together with the Python examples, and releases PythonBridge.
 */
class TestAndPackageWithPython extends TestAndPackageWithRemoteRepositories {
    TestAndPackageWithPython(GlamorousToolkit build, Agent agent, Triplet target) {
        super(build, agent, target)
    }

    @Override
    void run_extra_examples() {
        delete_lepiter_directory()
        run_python_examples()
        release_gt4python()
    }

    void release_gt4python() {
        script.withCredentials([script.string(credentialsId: 'flit_password_pypi', variable: 'FLIT_PASSWORD')]) {
            // Run the PythonBridge release script.
            // Relies on the Linux Examples stage configuring EXAMPLES_FOLDER correctly.
            script.sh """
                    cd ${GlamorousToolkit.EXAMPLES_FOLDER}
                    cd PythonBridge/PyPI
                    ../scripts/publish_gtoolkit_bridge_PyPI.sh
                """
        }
    }

    void run_python_examples() {
        script.sh """
            cd ${GlamorousToolkit.EXAMPLES_FOLDER}
            ./PythonBridge/scripts/run_python_examples.sh
        """
    }
}

/**
 * Runs only the GemStone examples and releases the GemStone package.
 *
 * Runs on its own agent in parallel with the other jobs because the GemStone examples take long.
 * The GToolkit examples, the Pharo tests and the Linux release package belong to
 * {@link TestAndPackageWithPython}, so they are not repeated here.
 */
class GemstoneExamples extends TestAndPackageWithRemoteRepositories {
    GemstoneExamples(GlamorousToolkit build, Agent agent, Triplet target) {
        super(build, agent, target)
    }

    @Override
    void run_tests() {
        if (!runTests) {
            return
        }

        script.stage("Test GemStone " + target.short_label()) {
            script.timeout(time: 240, unit: 'MINUTES') {
                prepare_for_testing()
                delete_lepiter_directory()
                boolean examplesSucceeded = false
                boolean examplesInterrupted = false
                try {
                    run_gemstone_examples()
                    examplesSucceeded = true
                } catch (FlowInterruptedException interruption) {
                    examplesInterrupted = true
                    throw interruption
                } finally {
                    if (!examplesInterrupted) {
                        report_test_results(!examplesSucceeded)
                    }
                }
            }
        }
    }

    void run_gemstone_examples() {
        script.withEnv([
                "GT_GEMSTONE_VERSION=3.7.2.1",
                "GEMSTONE_WORKSPACE=${script.env.WORKSPACE}/${GlamorousToolkit.EXAMPLES_FOLDER}/${GEMSTONE_FOLDER}",
                "GT4GEMSTONE_VERSION=${build.gtoolkitVersion}",
                "RELEASED_PACKAGE_GEMSTONE_NAME=${gemstone_package_name()}"]) {
            // Run the GemStone remote examples.
            // Relies on the Linux Examples stage configuring EXAMPLES_FOLDER correctly.
            script.sh """
                    cd ${GlamorousToolkit.EXAMPLES_FOLDER}
                    ./gt4gemstone/scripts/jenkins_preconfigure_gemstone.sh
                    ./gt4gemstone/scripts/run-backward-compatability-checks.sh
                    ./gt4gemstone/scripts/run-remote-gemstone-examples.sh
                """
        }
    }

    String gemstone_package_name() {
        return "gt4gemstone-3.7"
    }

    /**
     * Only the GemStone package is released. The Linux package is created by the job that runs the
     * GToolkit examples, stashing it again would clash with it.
     */
    @Override
    void create_release_package() {
        // Gemstone package is prepared during examples running step
        if (!build.runTests) {
            return
        }

        def gemstone_workspace = "${GlamorousToolkit.EXAMPLES_FOLDER}/${GEMSTONE_FOLDER}"
        def gemstone_package = "${gemstone_package_name()}.zip"

        script.sh "cp -rf ${gemstone_workspace}/${gemstone_package} ."
        build.stash_for_release(gemstone_package, 'GemStone')
    }

    @Override
    String artifacts_dir_name() {
        return super.artifacts_dir_name() + "-gemstone"
    }
}

/**
 * Runs Apple's `notarytool` with the notarization credentials of the team, keeps its output in a log file of the
 * workspace, and explains the failures we know how to fix. The most important one: Apple blocks the notary service
 * with HTTP 403 "A required agreement is missing or has expired" until the Account Holder accepts new terms at
 * https://developer.apple.com/account. Such failures are reported to Slack at once and with the reason, instead of
 * only as "script returned exit code 1" when the whole build ends. A pre-check at the start of the build warns
 * early without failing it; the packaging stages fail by themselves.
 */
class Notarytool {
    static final COMMAND = '/Library/Developer/CommandLineTools/usr/bin/notarytool'
    static final TEAM_ID = '77664ZXL29'
    static final ACCOUNT_URL = 'https://developer.apple.com/account'

    /**
     * Runs `notarytool <subcommand> --verbose <credentials> <extraArguments>`, streams its output into the console,
     * and never throws for a non-zero exit code.
     * @return a map with `status` (exit code) and `output` (stdout and stderr)
     */
    static Map run(Script script, String subcommand, String extraArguments, String logName) {
        def logFile = "notarytool-${logName}.log".toString()
        def status = 0
        script.withCredentials([
            script.string(credentialsId: 'notarizeusername', variable: 'APPLE_ID'),
            script.string(credentialsId: 'notarizepassword-manager', variable: 'APPLE_PASSWORD')
        ]) {
            status = script.sh(returnStatus: true, script: """
                set -o pipefail
                ${COMMAND} ${subcommand} \
                    --verbose \
                    --apple-id "\$APPLE_ID" \
                    --password "\$APPLE_PASSWORD" \
                    --team-id "${TEAM_ID}" \
                    ${extraArguments} 2>&1 | tee "${logFile}"
                """)
        }
        return [status: status, output: script.readFile(logFile)]
    }

    /** @return why Apple blocks every notarization until a person acts, or null when the output shows no such reason */
    static String blocking_reason(String output) {
        if (output.contains('required agreement is missing or has expired')) {
            return "A required Apple agreement is missing or has expired. The Account Holder must accept it at ${ACCOUNT_URL} (also check App Store Connect > Agreements)."
        }
        if (output.contains('HTTP status code: 401')) {
            return "Apple rejected the notarization credentials (Jenkins credentials notarizeusername and notarizepassword-manager)."
        }
        return null
    }

    /**
     * Warns on Slack when the output shows a known blocking reason, and lets the build go on.
     * @return true when a blocking reason was found
     */
    static boolean warn_if_blocked(Script script, String what, Map result) {
        def reason = blocking_reason(result.output)
        if (reason == null) {
            return false
        }
        script.echo "${what}: ${reason}"
        script.slackSend(color: '#FFFF00', message: "${what}: ${reason} The build goes on and its packaging stages fail if this is not fixed by then. <${script.env.BUILD_URL}|${script.env.JOB_NAME} [${script.env.BUILD_NUMBER}]>")
        return true
    }

    /** Reports a known blocking reason to Slack and fails the build with a message that says what went wrong. */
    static void fail(Script script, String what, Map result) {
        def reason = blocking_reason(result.output)
        if (reason != null) {
            script.slackSend(color: '#FF0000', message: "${what} is blocked: ${reason} <${script.env.BUILD_URL}|${script.env.JOB_NAME} [${script.env.BUILD_NUMBER}]>")
        }
        def lines = result.output.trim().split('\n')
        script.error("${what} failed (exit code ${result.status}): ${reason ?: lines[lines.length - 1]}")
    }
}

/**
 * Logs how long `stash` and `unstash` take and how fast they were, so that slow transfers
 * between the controller and an agent are visible in the console log of every build.
 * The size is read with `findFiles` (Pipeline Utility Steps), which finds nothing
 * for a missing file, so a missing file is reported as 0 bytes instead of failing the build.
 *
 * Every transfer is also appended to the list of the build, which `publish` turns into CloudWatch
 * metrics. Dimensions are only the agent and the kind of the transfer, because every combination of
 * dimensions is a separate billed metric.
 */
class TimedTransfer {
    static final CLOUDWATCH_REGION = 'eu-central-1'
    static final CLOUDWATCH_NAMESPACE = 'Feenk/Jenkins'
    static final METRICS_FILE = 'transfer-metrics.json'

    static void stash(Script script, List transfers, String path, String key) {
        def started = System.currentTimeMillis()
        script.stash includes: path, name: key
        report(script, transfers, 'Stash', key, started, path)
    }

    static void unstash(Script script, List transfers, String key, String sizedPath) {
        def started = System.currentTimeMillis()
        script.unstash key
        report(script, transfers, 'Unstash', key, started, sizedPath)
    }

    private static void report(Script script, List transfers, String kind, String key, long started, String sizedPath) {
        def seconds = (System.currentTimeMillis() - started) / 1000.0
        def bytes = sizeOf(script, sizedPath)
        def speed = (bytes > 0 && seconds > 0) ? bytes / 1.0e6 / seconds : null
        def speedText = speed ? " ${String.format('%.2f', speed)} MB/s" : ""
        script.echo "${kind} ${key}: ${String.format('%.1f', seconds)} s, ${bytes} bytes,${speedText} on ${script.env.NODE_NAME}"
        transfers.add([kind: kind, key: key, agent: script.env.NODE_NAME, at: System.currentTimeMillis() / 1000.0, seconds: seconds, bytes: bytes, speed: speed])
    }

    /**
     * Writes the transfers as CloudWatch metric data, archives the file and sends it with the aws CLI.
     * The file is archived first, so it is kept even when the call fails and can be sent again by hand.
     * Needs the aws CLI and credentials that may call PutMetricData in CLOUDWATCH_NAMESPACE (the instance role).
     * The call ignores static credentials (a key in ~/.aws/credentials or in the environment takes priority over the
     * instance role, and the key of the controller is far broader), so it always runs as the instance role. The
     * identity is logged, to see in the build which one published.
     */
    static void publish(Script script, List transfers) {
        def data = []
        for (transfer in transfers) {
            def dimensions = [[Name: 'Agent', Value: transfer.agent], [Name: 'Kind', Value: transfer.kind]]
            data.add([MetricName: 'TransferSeconds', Dimensions: dimensions, Timestamp: transfer.at, Value: transfer.seconds, Unit: 'Seconds'])
            data.add([MetricName: 'TransferBytes', Dimensions: dimensions, Timestamp: transfer.at, Value: transfer.bytes, Unit: 'Bytes'])
            if (transfer.speed != null) {
                data.add([MetricName: 'TransferMegabytesPerSecond', Dimensions: dimensions, Timestamp: transfer.at, Value: transfer.speed, Unit: 'Megabytes/Second'])
            }
        }

        script.writeJSON file: METRICS_FILE, json: data, pretty: 2
        script.archiveArtifacts artifacts: METRICS_FILE
        script.sh """
            aws_as_instance_role() {
                env -u AWS_ACCESS_KEY_ID -u AWS_SECRET_ACCESS_KEY -u AWS_SESSION_TOKEN -u AWS_PROFILE AWS_SHARED_CREDENTIALS_FILE=/dev/null aws --region ${CLOUDWATCH_REGION} "\$@"
            }
            aws_as_instance_role sts get-caller-identity --query Arn --output text
            aws_as_instance_role cloudwatch put-metric-data --namespace ${CLOUDWATCH_NAMESPACE} --metric-data file://${METRICS_FILE}
        """
    }

    private static long sizeOf(Script script, String path) {
        def files = script.findFiles(glob: path)
        return files ? files[0].length : 0
    }
}

/**
 * Represents a Job that is assigned to be run on a specific agent.
 * @see Agent
 */
abstract class AgentJob {
    final GlamorousToolkit build
    final Script script
    // agent on which to build the image
    final Agent agent

    AgentJob(GlamorousToolkit build, Agent agent) {
        this.build = build
        this.script = build.script
        this.agent = agent
    }

    void cleanUp() {
        doCleanUp()
    }

    void doCleanUp() {
        if (build.cleanUp && build.freshBuild) {
            platform().delete_directory(script, GlamorousToolkit.RELEASER_FOLDER)
        }
        platform().delete_directory(script, GlamorousToolkit.GTOOLKIT_FOLDER)
        platform().delete_directory(script, GlamorousToolkit.EXAMPLES_FOLDER)
        delete_lepiter_directory()

        if (build.cleanUp && build.freshBuild && script.fileExists('.git')) {
            platform().shell(script, "git clean -fdx")
        }
        else {
            script.echo ".git does not exist, no need to clean"
        }
    }

    void delete_lepiter_directory() {
        platform().delete_directory(script, platform().lepiter_directory())
    }

    abstract void execute()

    void configure_git() {
        platform().shell(script, 'git config --global user.name "Jenkins"')
        platform().shell(script, 'git config --global user.email "jenkins@feenk.com"')
    }

    void download_installer() {
        platform().download_executable(script, installer_url(), "gt-installer")
    }

    String installer_url() {
        return "https://github.com/feenkcom/gtoolkit-maestro-rs/releases/download/${build.installerVersion}/gt-installer-${agent.host().toString()}"
    }

    Platform platform() {
        return agent.platform()
    }
}

class Agent {
    final Triplet host
    final String tag

    Agent(Triplet host) {
        this(host, null)
    }

    Agent(Triplet host, String tag) {
        this.host = host
        this.tag = tag
    }

    @NonCPS
    Triplet host() {
        return host
    }

    @NonCPS
    Platform platform() {
        return host.platform()
    }

    @java.lang.Override
    @NonCPS
    String toString() {
        return "Agent (" + label() + ")"
    }

    @NonCPS
    String label() {
        String host_string = host.toString()
        if (tag == null) {
            return host_string
        } else {
            return host_string + "-" + tag
        }
    }

    @Override
    @NonCPS
    boolean equals(object) {
        if (getClass() != object.getClass()) return false

        Agent agent = (Agent) object

        if (host != agent.host) return false
        if (tag != agent.tag) return false

        return true
    }

    @Override
    @NonCPS
    int hashCode() {
        int result = 7
        result = 31 * result + host.hashCode()
        result = 31 * result + (tag != null ? tag.hashCode() : 0)
        return result
    }
}

enum Triplet {
    MacOS_Aarch64(Platform.MacOS, Architecture.Aarch64),
    MacOS_X86_64(Platform.MacOS, Architecture.X86_64),
    Linux_Aarch64(Platform.Linux, Architecture.Aarch64),
    Linux_X86_64(Platform.Linux, Architecture.X86_64),
    Windows_Aarch64(Platform.Windows, Architecture.Aarch64),
    Windows_X86_64(Platform.Windows, Architecture.X86_64)

    final Platform platform
    final Architecture architecture

    Triplet(Platform platform, Architecture architecture) {
        this.platform = platform
        this.architecture = architecture
    }

    @NonCPS
    Platform platform() {
        return this.platform
    }

    @Override
    @NonCPS
    String toString() {
        this.architecture.toString() + "-" + this.platform.toString()
    }

    @NonCPS
    String short_label() {
        this.platform.short_label() + " " + this.architecture.short_label()
    }
}

/**
 * Encapsulates platform specific aspects of the build process
 */
enum Platform {
    Windows("pc-windows-msvc"),
    MacOS("apple-darwin"),
    Linux("unknown-linux-gnu")

    final String value

    Platform(String value) {
        this.value = value
    }

    @Override
    @NonCPS
    String toString() {
        this.value
    }

    @NonCPS
    String short_label() {
        switch (this) {
            case Windows:
                return "Windows"
                break
            case MacOS:
                return "MacOS"
                break
            case Linux:
                return "Linux"
                break
        }
    }

    /**
     * Platform specific Lepiter directory
     * @return - a String path to the lepiter directory depending on the platform
     * where the script is executed
     */
    String lepiter_directory() {
        if (this == Windows) {
            GlamorousToolkit.LEPITER_WINDOWS
        } else {
            GlamorousToolkit.LEPITER_UNIX
        }
    }

    void download_executable(Script script, String url, String executable) {
        if (this == Windows) {
            download_file(script, url + ".exe", executable + ".exe")
        } else {
            download_file(script, url, executable)
            script.sh "chmod +x ${executable}"
        }
    }

    void download_file(Script script, String url, String output) {
        delete_file(script, output)
        if (this == Windows) {
            script.powershell "curl -o ${output} ${url}"
        } else {
            script.sh "curl -o ${output} -LsS ${url}"
        }
    }

    void delete_directory(Script script, String directory) {
        if (this == Windows) {
            script.powershell "Remove-Item ${directory} -Recurse -ErrorAction Ignore"
        } else {
            script.sh("""
                if [ -d ${directory} ]
                then
                    echo "Granting write permission for cleanup: ${directory}"
                    chmod -R u+w ${directory}
                fi
                rm -rf ${directory}
            """)
        }
    }

    void delete_file(Script script, String file) {
        if (this == Windows) {
            script.powershell "Remove-Item ${file} -ErrorAction Ignore"
        } else {
            script.sh "rm -rf ${file}"
        }
    }

    void exec(Script script, String executable, String arguments) {
        if (this == Windows) {
            shell(script, "${executable}.exe $arguments")
        } else {
            shell(script, "${executable} $arguments")
        }
    }

    void exec_ui(Script script, String executable, String arguments) {
        if (this == Windows) {
            shell(script, "${executable}.exe $arguments")
        } else if (this == MacOS) {
            shell(script, "${executable} $arguments")
        } else {
            shell(script, "xvfb-run -a ./${executable} $arguments")
        }
    }

    String exec_stdout(Script script, String executable, String arguments, String path = null) {
        def exec_path = path ?: "."
        def output = ""
        if (this == Windows) {
            output = script.powershell script: """
                cd ${exec_path}; `
                ${executable}.exe ${arguments} """, returnStdout: true
        } else {
            output = script.sh script: """
            cd ${exec_path} && \
            ${executable} ${arguments} """, returnStdout: true
        }
        return output.trim()
    }

    void shell(Script script, String command) {
        if (this == Windows) {
            script.powershell "${command}"
        } else {
            script.sh "${command}"
        }
    }

    /** Copies `relative_dir` of `examples_dir` below `artifacts_dir` when it exists, keeping the original in place. */
    void prepare_directory_for_archive(Script script, String artifacts_dir, String examples_dir, String relative_dir) {
        def source_dir = "${examples_dir}/${relative_dir}"
        def destination_dir = "${artifacts_dir}/${examples_dir}/${relative_dir}"
        if (this == Windows) {
            script.powershell """
                if (Test-Path -LiteralPath '${source_dir}' -PathType Container) {
                    New-Item -ItemType Directory -Force -Path '${destination_dir}' | Out-Null
                    Get-ChildItem -LiteralPath '${source_dir}' -Force |
                        Copy-Item -Destination '${destination_dir}' -Recurse -Force
                }
            """
        } else {
            script.sh """
                if [ -d '${source_dir}' ]; then
                    mkdir -p '${destination_dir}'
                    cp -R '${source_dir}/.' '${destination_dir}/'
                fi
            """
        }
    }

    /** Copies the file `file_name` of `examples_dir` below `artifacts_dir` when it exists, keeping the original in place for `junit`. */
    void prepare_file_for_archive(Script script, String artifacts_dir, String examples_dir, String file_name) {
        def source_file = "${examples_dir}/${file_name}"
        def destination_dir = "${artifacts_dir}/${examples_dir}"
        if (this == Windows) {
            script.powershell """
                if (Test-Path -LiteralPath '${source_file}' -PathType Leaf) {
                    New-Item -ItemType Directory -Force -Path '${destination_dir}' | Out-Null
                    Copy-Item -LiteralPath '${source_file}' -Destination '${destination_dir}' -Force
                }
            """
        } else {
            script.sh """
                if [ -f '${source_file}' ]; then
                    mkdir -p '${destination_dir}'
                    cp '${source_file}' '${destination_dir}/'
                fi
            """
        }
    }

    void prepare_for_archive(Script script, String artifacts_dir, String log_dir) {
        if (this == Windows) {
            script.powershell """
                mkdir -p ${artifacts_dir}
                if (Get-ChildItem -Path ${log_dir} -Filter "*.log" -File) {
                  mkdir ${artifacts_dir}/${log_dir}
                  mv ${log_dir}/*.log ${artifacts_dir}/${log_dir}/
                }
                if (Get-ChildItem -Path ${log_dir} -Filter "*.ston" -File) {
                  New-Item -ItemType Directory -Force -Path '${artifacts_dir}/${log_dir}' | Out-Null
                  Move-Item ${log_dir}/*.ston '${artifacts_dir}/${log_dir}/'
                }
                if (Test-Path -LiteralPath '${log_dir}/crash.dmp' -PathType Leaf) {
                  New-Item -ItemType Directory -Force -Path '${artifacts_dir}/${log_dir}' | Out-Null
                  Move-Item -LiteralPath '${log_dir}/crash.dmp' -Destination '${artifacts_dir}/${log_dir}/'
                }
            """
        } else {
            script.sh """
                mkdir -p ${artifacts_dir}
                if ls ${log_dir}/*.log &> /dev/null; then
                    mkdir ${artifacts_dir}/${log_dir}
                    mv ${log_dir}/*.log ${artifacts_dir}/${log_dir}/
                fi
                if ls ${log_dir}/*.ston &> /dev/null; then
                    mkdir -p '${artifacts_dir}/${log_dir}'
                    mv ${log_dir}/*.ston '${artifacts_dir}/${log_dir}/'
                fi
                if [ -f '${log_dir}/crash.dmp' ]; then
                    mkdir -p '${artifacts_dir}/${log_dir}'
                    mv '${log_dir}/crash.dmp' '${artifacts_dir}/${log_dir}/'
                fi
            """
        }
    }
}

enum Architecture {
    Aarch64("aarch64"),
    X86_64("x86_64")

    final String value

    Architecture(String value) {
        this.value = value
    }

    @NonCPS
    String short_label() {
        switch (this) {
            case Aarch64:
                return "Arm64"
                break
            case X86_64:
                return "x86_64"
                break
        }
    }

    @Override
    @NonCPS
    String toString() {
        this.value
    }
}

@NonCPS
String getFailedTests() {
    def testResultAction = currentBuild.rawBuild.getAction(AbstractTestResultAction.class)
    def failedTestsString = "```"

    if (testResultAction != null) {
        def failedTests = testResultAction.getFailedTests()

        if (failedTests.size() > 9) {
            failedTests = failedTests.subList(0, 8)
        }

        for (CaseResult cr : failedTests) {
            failedTestsString = failedTestsString + "${cr.getFullDisplayName()}:\n${cr.getErrorDetails()}\n\n"
        }
        failedTestsString = failedTestsString + "```"
    }
    return failedTestsString
}

@NonCPS
String getTestSummary() {
    def testResultAction = currentBuild.rawBuild.getAction(AbstractTestResultAction.class)
    def summary = ""

    if (testResultAction != null) {
        total = testResultAction.getTotalCount()
        failed = testResultAction.getFailCount()

        summary = "Passed: " + (total - failed)
        summary = summary + (", Failed: " + failed)
    } else {
        summary = "No tests found"
    }
    return summary
}
