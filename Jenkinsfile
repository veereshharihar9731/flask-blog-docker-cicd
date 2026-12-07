
pipeline {
    agent none

    environment {
        IMAGE_NAME = 'veereshharihar/flask-blog'
    }

    stages {

        stage('Build Docker Image') {
            agent {
                label 'flask-build'
            }

            steps {
                checkout scm

                echo 'Building Flask Blog Docker Image'

                sh '''
                    docker build -t ${IMAGE_NAME}:${BUILD_NUMBER} .
                    docker tag ${IMAGE_NAME}:${BUILD_NUMBER} ${IMAGE_NAME}:latest
                '''
            }
        }

        stage('Test Flask Application') {
            agent {
                label 'flask-test'
            }

            steps {
                echo 'Starting Flask container for testing'

                sh '''
                    set -eu

                    docker rm -f flask-blog-ci-test >/dev/null 2>&1 || true

                    docker run -d \
                      --name flask-blog-ci-test \
                      --network flask-cicd-network \
                      -e SECRET_KEY=ci-test-secret \
                      -e SQLALCHEMY_DATABASE_URI=sqlite:////app/flaskblog/site.db \
                      ${IMAGE_NAME}:${BUILD_NUMBER}

                    cleanup() {
                        docker rm -f flask-blog-ci-test >/dev/null 2>&1 || true
                    }
                    trap cleanup EXIT

                    for i in $(seq 1 15); do
                        if curl -fsS http://flask-blog-ci-test:5000/; then
                            echo "Flask application test successful"
                            exit 0
                        fi
                        sleep 2
                    done

                    docker logs flask-blog-ci-test
                    echo "Flask application test failed"
                    exit 1
                '''
            }
        }

        stage('Push Image to Docker Hub') {
            agent {
                label 'flask-build'
            }

            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        echo "$DOCKERHUB_TOKEN" | docker login \
                          -u "$DOCKERHUB_USER" --password-stdin

                        docker push ${IMAGE_NAME}:${BUILD_NUMBER}
                        docker push ${IMAGE_NAME}:latest

                        docker logout
                    '''
                }
            }
        }

        stage('Test AWS EC2 SSH Connection') {
            agent {
                label 'flask-deploy'
            }

            steps {
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'aws-ec2-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    )
                ]) {
                    sh '''
                        set -eu

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@3.27.184.163" \
                            "whoami && docker --version"
                    '''
                }
            }
        }
    }
}
