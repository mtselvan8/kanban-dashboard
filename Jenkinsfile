pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        DOCKERHUB_USER = 'kubetamil'
        DOCKERHUB_REPO = 'kanban-dashboard'

        APP_NAME = 'kanban-dashboard'
        CANDIDATE_NAME = 'kanban-candidate'

        APP_PORT = '80'
        TEST_PORT = '18080'

        DOCKERHUB_CREDS = 'dockerhub-creds'

        DEPLOY_STARTED = 'false'
        PREVIOUS_IMAGE = ''
    }

    stages {

        stage('Checkout Source') {
            steps {
                checkout scm

                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG =
                        "${BUILD_NUMBER}-${GIT_SHA}"

                    env.IMAGE_URI =
                        "${DOCKERHUB_USER}/${DOCKERHUB_REPO}:${IMAGE_TAG}"

                    echo "Building version: ${env.IMAGE_TAG}"
                }
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    set -eu

                    docker build \
                      --pull \
                      -t "$IMAGE_URI" \
                      .
                '''

                echo 'Docker image built successfully'
            }
        }

        stage('Docker Hub Login and Push') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DH_USER',
                        passwordVariable: 'DH_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        set -eu

                        echo "$DH_TOKEN" | docker login \
                          --username "$DH_USER" \
                          --password-stdin

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        docker push "$IMAGE_URI"
                    '''
                }

                echo 'Docker image pushed to Docker Hub'
            }
        }

        stage('Candidate Container Test') {
            steps {
                sh '''
                    set -eu

                    docker rm -f "$CANDIDATE_NAME" \
                      >/dev/null 2>&1 || true

                    docker run -d \
                      --name "$CANDIDATE_NAME" \
                      -p "127.0.0.1:$TEST_PORT:80" \
                      "$IMAGE_URI"

                    HEALTHY=0

                    for i in $(seq 1 15); do
                        if curl -fsS \
                          "http://127.0.0.1:$TEST_PORT/health"; then
                            HEALTHY=1
                            break
                        fi

                        sleep 2
                    done

                    if [ "$HEALTHY" -ne 1 ]; then
                        echo "Candidate health check failed"
                        exit 1
                    fi

                    docker rm -f "$CANDIDATE_NAME"

                    echo "Candidate container passed health check"
                '''
            }
        }

        stage('Deploy to EC2') {
            steps {
                script {
                    env.PREVIOUS_IMAGE = sh(
                        script: '''
                            docker inspect \
                              --format='{{.Config.Image}}' \
                              "$APP_NAME" 2>/dev/null || true
                        ''',
                        returnStdout: true
                    ).trim()

                    env.DEPLOY_STARTED = 'true'
                }

                sh '''
                    set -eu

                    echo "Starting deployment"

                    # Stop previous version
                    docker rm -f "$APP_NAME" \
                      >/dev/null 2>&1 || true

                    # Start new version
                    docker run -d \
                      --restart unless-stopped \
                      --name "$APP_NAME" \
                      -p "$APP_PORT:80" \
                      "$IMAGE_URI"

                    echo "New container started"
                '''
            }
        }

        stage('Health Check') {
            steps {
                sh '''
                    set -eu

                    HEALTHY=0

                    for i in $(seq 1 15); do

                        if curl -fsS \
                          "http://127.0.0.1:$APP_PORT/health"; then

                            HEALTHY=1
                            break
                        fi

                        sleep 2
                    done

                    if [ "$HEALTHY" -ne 1 ]; then
                        echo "Application health check failed"
                        exit 1
                    fi

                    echo "Application is healthy"
                '''
            }
        }
    }

    post {

        success {
            echo """
            =====================================
            DEPLOYMENT SUCCESSFUL
            Image: ${env.IMAGE_URI}
            Build: ${env.BUILD_NUMBER}
            =====================================
            """
        }

        failure {
            echo 'Pipeline failed. Checking rollback.'

            script {
                if (env.DEPLOY_STARTED == 'true') {

                    if (env.PREVIOUS_IMAGE?.trim()) {

                        withEnv([
                            "ROLLBACK_IMAGE=${env.PREVIOUS_IMAGE}"
                        ]) {
                            sh '''
                                set -eu

                                echo "Restoring previous image"

                                docker rm -f "$APP_NAME" \
                                  >/dev/null 2>&1 || true

                                docker run -d \
                                  --restart unless-stopped \
                                  --name "$APP_NAME" \
                                  -p "$APP_PORT:80" \
                                  "$ROLLBACK_IMAGE"

                                HEALTHY=0

                                for i in $(seq 1 15); do
                                    if curl -fsS \
                                      "http://127.0.0.1:$APP_PORT/health"; then
                                        HEALTHY=1
                                        break
                                    fi

                                    sleep 2
                                done

                                if [ "$HEALTHY" -ne 1 ]; then
                                    echo "ROLLBACK HEALTH CHECK FAILED"
                                    exit 1
                                fi

                                echo "Previous version restored successfully"
                            '''
                        }

                    } else {

                        echo 'No previous image exists. First deployment failed.'

                        sh '''
                            docker rm -f "$APP_NAME" \
                              >/dev/null 2>&1 || true
                        '''
                    }
                }
            }
        }

        always {
            sh '''
                docker rm -f "$CANDIDATE_NAME" \
                  >/dev/null 2>&1 || true
            '''

            echo "Pipeline result: ${currentBuild.currentResult}"
        }
    }
}
