
pipeline {
    agent any

    environment {
        DOCKER_IMAGE = "kubetamil/kanban-dashboard"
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
                sh '''
                    docker build -t $DOCKER_IMAGE:$BUILD_NUMBER .
                    docker tag $DOCKER_IMAGE:$BUILD_NUMBER $DOCKER_IMAGE:latest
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

                        docker push $DOCKER_IMAGE:$BUILD_NUMBER
                        docker push $DOCKER_IMAGE:latest

                        docker logout
                    '''
                }
            }
        }

        stage('Deploy on Same EC2') {
            steps {
                sh '''
                    docker pull $DOCKER_IMAGE:$BUILD_NUMBER

                    docker rm -f kanban-app || true

                    docker run -d \
                        --name kanban-app \
                        --restart unless-stopped \
                        -p 80:8080 \
                        $DOCKER_IMAGE:$BUILD_NUMBER
                '''
            }
        }
    }

    post {
        success {
            echo 'Kanban Dashboard deployed successfully on EC2!'
        }

        failure {
            echo 'Deployment failed!'
        }
    }
}
