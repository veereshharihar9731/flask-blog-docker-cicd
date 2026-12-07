# Flask Blog – End-to-End CI/CD Project Using Jenkins, Docker and AWS EC2

## 1. Project Overview

This project demonstrates an end-to-end CI/CD pipeline for deploying a Flask Blog application using Docker, Jenkins, Docker Hub, AWS EC2 and Nginx.

The pipeline automatically builds the application, tests it, pushes the Docker image to Docker Hub and deploys the application to an AWS EC2 instance.

The deployed Flask application is accessible through a web browser using the EC2 public IP address.

## 2. Project Architecture

```text
Developer
   |
   | Push source code
   v
GitHub Repository
   |
   | Jenkins detects changes through webhook
   v
Jenkins CI/CD Pipeline
   |
   | 1. Checkout Source Code
   | 2. Build Docker Image
   | 3. Test Flask Application
   | 4. Push Image
   | 5. Connect to AWS EC2
   | 6. Deploy Application
   v
Docker Hub
   |
   | Pull Docker Image
   v
AWS EC2 Instance
   |
   | Docker Container
   | Flask Blog Application
   |
   v
Nginx Reverse Proxy
   |
   | Port 80 → Port 5000
   v
Web Browser
   |
   v
Flask Blog Website
```

## 3. Technologies Used

| Technology | Purpose |
|---|---|
| Python / Flask | Web application |
| Git | Source code version control |
| GitHub | Source code repository |
| Jenkins | CI/CD automation |
| Docker | Application containerization |
| Docker Hub | Docker image repository |
| AWS EC2 | Cloud deployment server |
| Amazon Linux 2023 | EC2 operating system |
| Nginx | Reverse proxy |
| SSH | Secure remote connection |
| SQLite | Application database |

## 4. Step 1 – Source Code Management Using GitHub

The Flask Blog application source code is maintained in GitHub.

GitHub Repository:

https://github.com/veereshharihar/flask-blog-docker-cicd

### Project Structure

```text
flask-blog-docker-cicd/
│
├── Dockerfile
├── .dockerignore
├── docker-compose.yml
├── .env
├── requirements.txt
├── run.py
├── Jenkinsfile
│
├── jenkins-agent/
│   └── Dockerfile
│
└── flaskblog/
    ├── __init__.py
    ├── config.py
    ├── models.py
    ├── site.db
    │
    ├── errors/
    ├── main/
    ├── posts/
    ├── static/
    │   └── profile_pics/
    ├── templates/
    └── users/
```

### Important Files

**Dockerfile**

Contains the instructions to build the Flask application Docker image.

**Jenkinsfile**

Contains the declarative Jenkins pipeline stages for automated build, testing, image push and AWS deployment.

**requirements.txt**

Contains the Python dependencies required by the Flask application.

**run.py**

Starts the Flask application on port 5000.

**docker-compose.yml**

Defines the Flask application container configuration for local Docker Compose usage.

**.env**

Contains local development environment variables. It is excluded from Git.

## 5. Step 2 – Jenkins CI/CD Configuration

Jenkins is used to automate the complete application deployment process.

### Jenkins Environment

- Jenkins Controller: Docker container
- Jenkins URL: http://localhost:8083
- Build Agent: Flask-Build-Agent
- Test Agent: Flask-Test-Agent
- Deploy Agent: Flask-Deploy-Agent

### Jenkins Pipeline Job

Job Name: `Flask-Blog-CICD`

Pipeline Configuration:

- Pipeline Definition: Pipeline script from SCM
- SCM: Git
- Repository URL: https://github.com/veereshharihar/flask-blog-docker-cicd.git
- Branch: `*/main`
- Script Path: `Jenkinsfile`

### Jenkins Credentials

The following credentials are configured securely in Jenkins:

| Credential ID | Type | Purpose |
|---|---|---|
| dockerhub-creds | Username with password | Docker Hub authentication |
| flask-ec2-ssh | SSH Username with private key | EC2 remote connection |
| flask-secret-key | Secret text | Flask application secret |

Secrets and private keys are stored in Jenkins Credentials and are not committed to GitHub.

### Jenkins Pipeline Stages

**Stage 1 – Build Docker Image**

- Jenkins checks out the source code from GitHub.
- Docker builds the Flask application image.
- The image is tagged with the Jenkins build number.
- A `latest` tag is also created.

Example:

```bash
docker build -t veereshharihar/flask-blog:${BUILD_NUMBER} .
docker tag veereshharihar/flask-blog:${BUILD_NUMBER} veereshharihar/flask-blog:latest
```

**Stage 2 – Test Flask Application**

- Jenkins starts a temporary Flask Docker container.
- The application is tested using curl.
- Jenkins checks whether the Flask homepage responds successfully.
- The temporary test container is removed after testing.

**Stage 3 – Push Image to Docker Hub**

- Jenkins authenticates with Docker Hub using stored credentials.
- The versioned Docker image is pushed.
- The latest image is also pushed.

Example:

```bash
docker push veereshharihar/flask-blog:${BUILD_NUMBER}
docker push veereshharihar/flask-blog:latest
```

**Stage 4 – Test AWS EC2 SSH Connection**

- Jenkins connects to the AWS EC2 instance using SSH.
- The connection is authenticated using the Jenkins SSH credential.
- Jenkins verifies the remote username and Docker installation.

**Stage 5 – Deploy Flask Blog to AWS EC2**

- Jenkins connects to the EC2 instance.
- Pulls the Docker image corresponding to the current Jenkins build number.
- Initializes persistent database and profile picture directories on first deployment.
- Transfers the application secret securely.
- Removes the previous Flask container.
- Starts the new Flask container.
- Performs an application health check.
- Verifies that the container is running.

Example:

```bash
docker pull veereshharihar/flask-blog:${BUILD_NUMBER}
```

The application container runs with:

```bash
-p 127.0.0.1:5000:5000
```

This ensures that Flask is accessible locally on the EC2 instance and is not directly exposed to the public internet.

## 6. Step 3 – Docker Hub

Docker Hub is used as the central Docker image repository.

Docker Hub Repository:

https://hub.docker.com/r/veereshharihar/flask-blog

### Image Tagging

Every successful Jenkins build creates a versioned image.

Example:

```text
veereshharihar/flask-blog:7
veereshharihar/flask-blog:8
veereshharihar/flask-blog:latest
```

### Why Docker Hub?

- Stores application Docker images.
- Allows Jenkins to push images.
- Allows AWS EC2 to pull images.
- Supports version-based deployments.
- Separates application build and deployment environments.

## 7. Step 4 – AWS EC2 Configuration

AWS EC2 is used as the deployment server.

### EC2 Instance Details

| Configuration | Value |
|---|---|
| Instance Name | flaskblogserver |
| Operating System | Amazon Linux 2023 |
| Instance Type | t3.micro |
| Region | ap-southeast-2 (Sydney) |
| Docker | Installed and running |
| Nginx | Installed and running |
| Application User | jenkins-deploy |

### Server Preparation

The EC2 instance is configured with:

1. Docker installation.
2. Docker service enabled and running.
3. Jenkins deployment user created.
4. SSH authentication configured.
5. Jenkins SSH public key authorized.
6. Persistent application directories created.
7. Nginx installed and configured.

### Persistent Storage

The following directories are created on EC2:

```text
/opt/flask-blog/
│
├── data/
│   └── site.db
│
└── profile_pics/
```

These directories preserve the SQLite database and profile pictures when Jenkins replaces the application container during future deployments.

### Application Deployment

Jenkins pulls the versioned Docker image from Docker Hub and starts the application container.

Container Name:

```text
flask-blog-app
```

Image Example:

```text
veereshharihar/flask-blog:8
```

Container Port Mapping:

```text
127.0.0.1:5000:5000
```

Restart Policy:

```text
unless-stopped
```

## 8. Step 5 – Nginx Reverse Proxy Configuration

Nginx is configured as a reverse proxy on the AWS EC2 instance.

### Nginx Configuration File

Location:

```text
/etc/nginx/conf.d/flask-blog.conf
```

Configuration:

```nginx
server {
    listen 80;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:5000;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### Validate Nginx Configuration

```bash
nginx -t
```

### Start and Enable Nginx

```bash
systemctl enable nginx
systemctl start nginx
systemctl reload nginx
```

### How Reverse Proxy Works

- The user sends an HTTP request to the EC2 public IP.
- Nginx receives the request on port 80.
- Nginx forwards the request to Flask on `127.0.0.1:5000`.
- Flask processes the request.
- Nginx returns the response to the browser.

## 9. Step 6 – Access Application Through Browser

After successful Jenkins deployment, open the following URL:

```text
http://<EC2_PUBLIC_IP>
```

Example:

```text
http://3.107.195.65
```

The Flask Blog application is displayed in the browser through the Nginx reverse proxy.

### Application Request Flow

```text
User Browser
     |
     | HTTP Request : 80
     v
AWS EC2 Public IP
     |
     v
Nginx Reverse Proxy
     |
     | Internal Request : 5000
     v
Docker Container
     |
     v
Flask Blog Application
     |
     v
HTTP Response
     |
     v
User Browser
```

## 10. Security Configuration

The EC2 security group is configured with the following inbound rules:

| Type | Port | Source |
|---|---|---|
| SSH | 22 | My IP |
| HTTP | 80 | 0.0.0.0/0 |

Important security practices:

- SSH access is restricted to the administrator's IP.
- Port 5000 is not publicly exposed.
- Nginx handles public HTTP requests.
- Jenkins credentials are used for Docker Hub authentication and AWS SSH access.
- Flask SECRET_KEY is stored in Jenkins Credentials.
- `.env` is excluded from Git.
- Private SSH keys are never committed to GitHub.

## 11. Final CI/CD Pipeline Result

The completed pipeline performs the following operations automatically:

1. GitHub source code checkout.
2. Docker image build.
3. Flask application testing.
4. Docker image push to Docker Hub.
5. AWS EC2 SSH connectivity verification.
6. Docker image pull on EC2.
7. Flask application deployment.
8. Nginx reverse proxy access.
9. Application availability through a web browser.

### Successful Deployment Verification

Example:

```text
Container Name: flask-blog-app
Image: veereshharihar/flask-blog:8
Status: Up
Port: 127.0.0.1:5000->5000/tcp
```

Jenkins Pipeline Result:

```text
Deployment completed successfully!
Finished: SUCCESS
```

## 12. Conclusion

This project demonstrates a complete CI/CD implementation using Jenkins, Docker, Docker Hub, AWS EC2 and Nginx.

The application deployment process is automated from GitHub source code checkout to production-style application access through a web browser.

The project provides practical experience with:

- Git and GitHub source code management.
- Jenkins declarative pipelines.
- Jenkins controller and agent architecture.
- Docker image creation and container management.
- Docker Hub image repository.
- SSH-based remote deployment.
- AWS EC2 server administration.
- Nginx reverse proxy configuration.
- Environment variables and credential management.
- Persistent application data.
- Application health checks.

**Project Status: Successfully Completed**

---

**Author:** Flask Blog CI/CD Learning Project

**GitHub Repository:** https://github.com/veereshharihar/flask-blog-docker-cicd

**Docker Hub Repository:** https://hub.docker.com/r/veereshharihar/flask-blog


Created by veeresh
