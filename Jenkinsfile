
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
                        credentialsId: 'flask-ec2-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    )
                ]) {
                    sh '''
                        set -eu

                        echo "Testing new EC2 connection..."

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@3.107.195.65" \
                            "whoami && docker --version && docker ps"
                    '''
                }
            }
        }

        stage('Deploy Flask Blog to AWS EC2') {
            agent {
                label 'flask-deploy'
            }

            steps {
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'flask-ec2-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    ),
                    string(
                        credentialsId: 'flask-secret-key',
                        variable: 'FLASK_SECRET_KEY'
                    )
                ]) {
                    sh '''
                        set +x
                        set -eu

                        EC2_HOST="3.107.195.65"

                        echo "Preparing Flask environment file..."

                        printf 'SECRET_KEY=%s\\nSQLALCHEMY_DATABASE_URI=%s\\n' \
                          "$FLASK_SECRET_KEY" \
                          'sqlite:////app/flaskblog/site.db' \
                          | ssh -i "$SSH_KEY" \
                              -o StrictHostKeyChecking=accept-new \
                              "$SSH_USER@$EC2_HOST" \
                              "umask 077 && cat > /home/jenkins-deploy/flask-blog.env"

                        echo "Connecting to EC2 and deploying application..."

                        ssh -i "$SSH_KEY" \
                            -o StrictHostKeyChecking=accept-new \
                            "$SSH_USER@$EC2_HOST" \
                            "bash -s -- '$BUILD_NUMBER'" <<'REMOTE'

                        set -eu

                        BUILD_NUMBER="$1"
                        IMAGE="veereshharihar/flask-blog:${BUILD_NUMBER}"

                        DATA_DIR="/opt/flask-blog/data"
                        PROFILE_DIR="/opt/flask-blog/profile_pics"

                        echo "Pulling Docker image: $IMAGE"

                        docker pull "$IMAGE"

                        echo "Preparing persistent application data..."

                        SEED_CONTAINER="flask-blog-seed"

                        docker rm -f "$SEED_CONTAINER" >/dev/null 2>&1 || true

                        docker create --name "$SEED_CONTAINER" "$IMAGE" >/dev/null

                        if [ ! -f "$DATA_DIR/site.db" ]; then
                            echo "Initializing SQLite database..."
                            docker cp "$SEED_CONTAINER:/app/flaskblog/site.db" "$DATA_DIR/site.db"
                        fi

                        if [ -z "$(ls -A "$PROFILE_DIR")" ]; then
                            echo "Initializing profile pictures..."
                            docker cp "$SEED_CONTAINER:/app/flaskblog/static/profile_pics/." "$PROFILE_DIR/"
                        fi

                        docker rm "$SEED_CONTAINER" >/dev/null

                        echo "Replacing previous Flask container..."

                        docker rm -f flask-blog-app >/dev/null 2>&1 || true

                        docker run -d \
                            --name flask-blog-app \
                            --restart unless-stopped \
                            -p 127.0.0.1:5000:5000 \
                            --env-file /home/jenkins-deploy/flask-blog.env \
                            -v "$DATA_DIR/site.db:/app/flaskblog/site.db" \
                            -v "$PROFILE_DIR:/app/flaskblog/static/profile_pics" \
                            "$IMAGE"

                        echo "Checking Flask application..."

                        for i in $(seq 1 15); do
                            if curl -fsS http://127.0.0.1:5000/ >/dev/null; then
                                echo "Flask application is responding successfully"
                                break
                            fi

                            if [ "$i" -eq 15 ]; then
                                docker logs flask-blog-app
                                echo "Flask application health check failed"
                                exit 1
                            fi

                            sleep 2
                        done

                        echo "Deployment completed successfully!"

                        docker ps --filter name=flask-blog-app

                        REMOTE
                    '''
                }
            }
        }
    }
}
