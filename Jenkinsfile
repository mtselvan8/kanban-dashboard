pipeline {
    agent any

    environment {
        DOCKER_IMAGE = "mtselvan8/kanban-dashboard"
        IMAGE_TAG = "v${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout Code') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/mtselvan8/kanban-dashboard.git'
            }
        }

        stage('Build Docker Image') {
            steps {
                echo "Building Docker Image: ${DOCKER_IMAGE}:${IMAGE_TAG}"

                sh '''
                    docker build -t $DOCKER_IMAGE:$IMAGE_TAG .
                '''
            }
        }

        stage('Push Image to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_PASS'
                    )
                ]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login \
                            -u "$DOCKER_USER" --password-stdin

                        docker push $DOCKER_IMAGE:$IMAGE_TAG

                        docker logout
                    '''
                }
            }
        }

        stage('Deploy on Same EC2') {
            steps {
                sh '''
                    docker pull $DOCKER_IMAGE:$IMAGE_TAG

                    docker rm -f kanban-app || true

                    docker run -d \
                        --name kanban-app \
                        --restart unless-stopped \
                        -p 80:8080 \
                        $DOCKER_IMAGE:$IMAGE_TAG
                '''
            }
        }
    }

    post {
        success {
            echo "Kanban Dashboard ${IMAGE_TAG} deployed successfully on EC2!"
        }

        failure {
            echo 'Deployment failed!'
        }

        always {
            echo 'Jenkins Pipeline execution completed.'
        }
    }
}
