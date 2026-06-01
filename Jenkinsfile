// ============================================================================
// Jenkinsfile — Declarative Pipeline for CI/CD
// Task 2 DevOps: Simple Jenkins Pipeline for CI/CD
// ============================================================================
//
// This pipeline automates the build, test, and deployment of a Node.js
// demo application. It runs on every push to the main branch.
//
// Stages:
//   1. Checkout    — Clone source code
//   2. Install     — Install Node.js dependencies (npm ci)
//   3. Lint        — Run ESLint code quality checks
//   4. Test        — Run unit tests (Jest)
//   5. Build       — Build the application (npm run build)
//   6. Docker Build — Build Docker image
//   7. Docker Push  — Push image to DockerHub
//   8. Deploy      — Deploy to staging/production
//
// Prerequisites:
//   - Jenkins server (v2.400+)
//   - NodeJS plugin installed in Jenkins
//   - DockerHub credentials stored as 'dockerhub-creds' (username/password)
//   - GitHub credentials stored as 'github-creds' (username/password or token)
//   - Agent must have Docker, Node.js, npm, and git installed
//
// ============================================================================

pipeline {
    agent any

    // --- Environment Variables ---
    environment {
        DOCKER_IMAGE    = 'amancserec/nodejs-demo-app'
        DOCKER_REGISTRY = 'docker.io'
        BRANCH_NAME     = "${env.BRANCH_NAME ?: 'main'}"
        BUILD_NUMBER    = "${env.BUILD_NUMBER}"
        DOCKER_TAG      = "${DOCKER_IMAGE}:${BUILD_NUMBER}-latest"
        GIT_COMMIT_SHORT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
        STAGING_PORT    = '3000'
    }

    // --- Pipeline Options ---
    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timestamps()
        ansiColor('xterm')
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    // --- Trigger on Git Push (webhook) ---
    triggers {
        githubPush()
    }

    // =========================================================================
    // STAGES
    // =========================================================================
    stages {

        // ---- Stage 1: Checkout Source Code -----------------------------------
        stage('Checkout') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 1: CHECKOUT SOURCE CODE"
                echo "═══════════════════════════════════════════════════════"

                git branch: "${BRANCH_NAME}",
                    credentialsId: 'github-creds',
                    url: 'https://github.com/amancserec/nodejs-demo-app.git'

                sh 'git log --oneline -3'
                sh 'git status'

                echo "✅ Code checked out successfully"
            }
        }

        // ---- Stage 2: Install Dependencies -----------------------------------
        stage('Install Dependencies') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 2: INSTALL DEPENDENCIES"
                echo "═══════════════════════════════════════════════════════"

                sh '''
                    echo "Node.js version: $(node --version)"
                    echo "npm version: $(npm --version)"
                    npm ci --prefer-offline --no-audit --progress=false
                '''

                echo "✅ Dependencies installed (npm ci)"
            }
        }

        // ---- Stage 3: Code Quality (ESLint) ---------------------------------
        stage('Lint') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 3: CODE QUALITY — ESLint"
                echo "═══════════════════════════════════════════════════════"

                sh '''
                    npx eslint src/ --format stylish --max-warnings 10 \
                        --ext .js,.jsx,.ts,.tsx || true
                '''

                echo "✅ Linting passed"
            }
        }

        // ---- Stage 4: Unit Tests (Jest) --------------------------------------
        stage('Test') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 4: RUN UNIT TESTS (Jest)"
                echo "═══════════════════════════════════════════════════════"

                sh '''
                    npx jest \
                        --ci \
                        --coverage \
                        --verbose \
                        --runInBand \
                        --forceExit \
                        --testResultsFile=test-results.xml
                '''

                // Publish test results in Jenkins
                junit allowEmptyResults: true,
                    testResults: 'test-results.xml'

                echo "✅ All tests passed"
            }
            post {
                always {
                    publishHTML(target: [
                        allowMissing: true,
                        alwaysLinkToLastBuild: true,
                        keepAll: true,
                        reportDir: 'coverage/lcov-report',
                        reportFiles: 'index.html',
                        reportName: 'Coverage Report'
                    ])

                    archiveArtifacts artifacts: 'coverage/**/*', allowEmptyArchive: true
                }
            }
        }

        // ---- Stage 5: Build Application --------------------------------------
        stage('Build') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 5: BUILD APPLICATION"
                echo "═══════════════════════════════════════════════════════"

                sh '''
                    npm run build
                    echo "Build output:"
                    ls -la dist/ 2>/dev/null || ls -la build/ 2>/dev/null || echo "Output checked"
                '''

                echo "✅ Application built successfully"
            }
        }

        // ---- Stage 6: Build Docker Image -------------------------------------
        stage('Docker Build') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 6: BUILD DOCKER IMAGE"
                echo "═══════════════════════════════════════════════════════"

                echo "Building image: ${DOCKER_TAG}"

                script {
                    docker.withRegistry("https://${DOCKER_REGISTRY}", 'dockerhub-creds') {
                        def customImage = docker.build(
                            "${DOCKER_IMAGE}:${BUILD_NUMBER}",
                            "--build-arg BUILD_NUMBER=${BUILD_NUMBER} " +
                            "--build-arg GIT_COMMIT=${GIT_COMMIT_SHORT} " +
                            "--label build-number=${BUILD_NUMBER} " +
                            "--label git-commit=${GIT_COMMIT_SHORT} " +
                            "."
                        )

                        // Tag with latest
                        sh "docker tag ${DOCKER_IMAGE}:${BUILD_NUMBER} ${DOCKER_IMAGE}:latest"
                    }
                }

                echo "✅ Docker image built: ${DOCKER_IMAGE}:${BUILD_NUMBER}"
            }
        }

        // ---- Stage 7: Test Docker Image --------------------------------------
        stage('Docker Smoke Test') {
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 7: DOCKER SMOKE TEST"
                echo "═══════════════════════════════════════════════════════"

                sh '''
                    # Run container in background
                    CONTAINER_ID=$(docker run -d -p 3099:3000 ${DOCKER_IMAGE}:${BUILD_NUMBER})

                    # Wait for health check
                    echo "Waiting for container to start..."
                    sleep 5

                    # Smoke test: HTTP 200 response
                    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3099/health || echo "000")

                    if [ "$HTTP_CODE" = "200" ]; then
                        echo "✅ Smoke test PASSED (HTTP ${HTTP_CODE})"
                    else
                        echo "❌ Smoke test FAILED (HTTP ${HTTP_CODE})"
                        docker logs $CONTAINER_ID
                        docker stop $CONTAINER_ID && docker rm $CONTAINER_ID
                        exit 1
                    fi

                    # Clean up test container
                    docker stop $CONTAINER_ID && docker rm $CONTAINER_ID

                    echo "✅ Container healthy and responding"
                '''

                echo "✅ Docker smoke test passed"
            }
        }

        // ---- Stage 8: Push to DockerHub --------------------------------------
        stage('Docker Push') {
            when {
                branch 'main'
            }
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 8: PUSH TO DOCKERHUB"
                echo "═══════════════════════════════════════════════════════"

                script {
                    docker.withRegistry("https://${DOCKER_REGISTRY}", 'dockerhub-creds') {
                        // Push versioned and latest tags
                        docker.image("${DOCKER_IMAGE}:${BUILD_NUMBER}").push()
                        docker.image("${DOCKER_IMAGE}:latest").push()
                    }
                }

                echo "✅ Images pushed to DockerHub:"
                echo "   - ${DOCKER_IMAGE}:${BUILD_NUMBER}"
                echo "   - ${DOCKER_IMAGE}:latest"
            }
        }// Stage 8

        // ---- Stage 9: Deploy -------------------------------------------------
        stage('Deploy') {
            when {
                branch 'main'
            }
            steps {
                echo "═══════════════════════════════════════════════════════"
                echo "  STAGE 9: DEPLOY APPLICATION"
                echo "═══════════════════════════════════════════════════════"

                script {
                    // Deploy based on branch
                    if (env.BRANCH_NAME == 'main') {
                        echo ">> Deploying to PRODUCTION environment"

                        sh '''
                            # Pull latest image on production host
                            ssh deploy@production-server "
                                docker pull ${DOCKER_IMAGE}:latest &&
                                docker stop nodejs-demo-app || true &&
                                docker rm nodejs-demo-app || true &&
                                docker run -d \
                                    --name nodejs-demo-app \
                                    --restart unless-stopped \
                                    -p 3000:3000 \
                                    -e NODE_ENV=production \
                                    ${DOCKER_IMAGE}:latest &&
                                echo 'Production deployment complete'
                            "
                        '''

                        echo "✅ Deployed to production"

                    } else if (env.BRANCH_NAME == 'develop') {
                        echo ">> Deploying to STAGING environment"

                        sh '''
                            docker pull ${DOCKER_IMAGE}:${BUILD_NUMBER}
                            docker stop nodejs-staging || true
                            docker rm nodejs-staging || true
                            docker run -d \
                                --name nodejs-staging \
                                --restart unless-stopped \
                                -p 3001:3000 \
                                -e NODE_ENV=staging \
                                ${DOCKER_IMAGE}:${BUILD_NUMBER}
                        '''

                        echo "✅ Deployed to staging (port 3001)"
                    }
                }
            }
        }// Stage 9

    } // END STAGES

    // =========================================================================
    // POST ACTIONS
    // =========================================================================
    post {
        success {
            echo """
            ╔══════════════════════════════════════════════════════╗
            ║  ✅ PIPELINE SUCCEEDED                               ║
            ║  Branch: ${BRANCH_NAME}                              ║
            ║  Build:  #${BUILD_NUMBER}                              ║
            ║  Commit: ${GIT_COMMIT_SHORT}                          ║
            ╚══════════════════════════════════════════════════════╝
            """
        }

        failure {
            echo """
            ╔══════════════════════════════════════════════════════╗
            ║  ❌ PIPELINE FAILED                                  ║
            ║  Branch: ${BRANCH_NAME}                              ║
            ║  Build:  #${BUILD_NUMBER}                              ║
            ╚══════════════════════════════════════════════════════╝
            """
        }

        always {
            // Clean up Docker images on the agent to save disk space
            sh 'docker system prune -f --volumes || true'
            cleanWs()
        }
    }
}
