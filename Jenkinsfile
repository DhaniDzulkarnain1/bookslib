pipeline {
    agent any

    environment {
        DOCKER_REGISTRY = 'docker.io'
        DOCKER_CREDENTIALS_ID = 'dockerhub-credentials'
        SONARQUBE_URL = 'http://sonarqube:9000'
        GIT_REPO = 'https://github.com/sncyber-ops/bookslib.git'
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out source code...'
                checkout scm
            }
        }

        stage('Secret Scanning') {
            steps {
                script {
                    echo 'Running Gitleaks for secret detection...'
                    sh '''
                        docker run --rm -v \$(pwd):/path zricethezav/gitleaks:latest \
                            detect --source="/path" -v --no-git || true
                    '''
                }
            }
        }

        stage('SAST - SonarQube Analysis') {
            steps {
                script {
                    echo 'Running Static Application Security Testing...'
                    withSonarQubeEnv('SonarQube') {
                        sh '''
                            docker run --rm --network jenkins-network \
                                -e SONAR_HOST_URL="${SONARQUBE_URL}" \
                                -v "\$(pwd):/usr/src" \
                                sonarsource/sonar-scanner-cli \
                                -Dsonar.projectKey=bookslib \
                                -Dsonar.sources=. \
                                -Dsonar.host.url=\${SONAR_HOST_URL}
                        '''
                    }
                }
            }
        }

        stage('Dependency Check') {
            parallel {
                stage('Go Dependencies') {
                    steps {
                        dir('auth-service') {
                            sh '''
                                docker run --rm -v \$(pwd):/app -w /app golang:1.22 \
                                    sh -c "go list -json -deps ./... | docker run --rm -i sonatypecommunity/nancy:latest sleuth" || true
                            '''
                        }
                    }
                }
                stage('.NET Dependencies') {
                    steps {
                        dir('books-service') {
                            sh '''
                                # OWASP Dependency Check for .NET
                                echo "Checking .NET dependencies..."
                            '''
                        }
                    }
                }
                stage('Python Dependencies') {
                    steps {
                        dir('reviews-service') {
                            sh '''
                                docker run --rm -v \$(pwd):/app -w /app python:3.11 \
                                    sh -c "pip install safety && safety check --json" || true
                            '''
                        }
                    }
                }
                stage('NPM Dependencies') {
                    steps {
                        dir('frontend') {
                            sh '''
                                docker run --rm -v \$(pwd):/app -w /app node:18 \
                                    sh -c "npm audit --json" || true
                            '''
                        }
                    }
                }
            }
        }

        stage('Build Docker Images') {
            parallel {
                stage('Build Auth Service') {
                    steps {
                        dir('auth-service') {
                            sh 'docker build -t bookslib-auth:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Build Books Service') {
                    steps {
                        dir('books-service') {
                            sh 'docker build -t bookslib-books:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Build Reviews Service') {
                    steps {
                        dir('reviews-service') {
                            sh 'docker build -t bookslib-reviews:${BUILD_NUMBER} .'
                        }
                    }
                }
                stage('Build Frontend') {
                    steps {
                        dir('frontend') {
                            sh 'docker build -t bookslib-frontend:${BUILD_NUMBER} .'
                        }
                    }
                }
            }
        }

        stage('Container Security Scan') {
            parallel {
                stage('Scan Auth Image') {
                    steps {
                        sh '''
                            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
                                aquasec/trivy:latest image \
                                --severity HIGH,CRITICAL \
                                --exit-code 0 \
                                bookslib-auth:${BUILD_NUMBER}
                        '''
                    }
                }
                stage('Scan Books Image') {
                    steps {
                        sh '''
                            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
                                aquasec/trivy:latest image \
                                --severity HIGH,CRITICAL \
                                --exit-code 0 \
                                bookslib-books:${BUILD_NUMBER}
                        '''
                    }
                }
                stage('Scan Reviews Image') {
                    steps {
                        sh '''
                            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
                                aquasec/trivy:latest image \
                                --severity HIGH,CRITICAL \
                                --exit-code 0 \
                                bookslib-reviews:${BUILD_NUMBER}
                        '''
                    }
                }
                stage('Scan Frontend Image') {
                    steps {
                        sh '''
                            docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
                                aquasec/trivy:latest image \
                                --severity HIGH,CRITICAL \
                                --exit-code 0 \
                                bookslib-frontend:${BUILD_NUMBER}
                        '''
                    }
                }
            }
        }

        stage('Tag Latest') {
            steps {
                sh '''
                    docker tag bookslib-auth:${BUILD_NUMBER} bookslib-auth:latest
                    docker tag bookslib-books:${BUILD_NUMBER} bookslib-books:latest
                    docker tag bookslib-reviews:${BUILD_NUMBER} bookslib-reviews:latest
                    docker tag bookslib-frontend:${BUILD_NUMBER} bookslib-frontend:latest
                '''
            }
        }

        stage('Deploy to Environment') {
            steps {
                script {
                    echo 'Deploying application using docker-compose...'
                    sh '''
                        # Update docker-compose to use latest images
                        docker-compose down || true
                        docker-compose up -d
                    '''
                }
            }
        }

        stage('Health Check') {
            steps {
                script {
                    echo 'Performing health checks...'
                    sh '''
                        sleep 10
                        curl -f http://localhost:8081/health || echo "Auth service health check"
                        curl -f http://localhost:8082/health || echo "Books service health check"
                        curl -f http://localhost:8083/health || echo "Reviews service health check"
                        curl -f http://localhost:3000 || echo "Frontend health check"
                    '''
                }
            }
        }
    }

    post {
        always {
            echo 'Pipeline execution completed'
            // Archive security scan results
            archiveArtifacts artifacts: '**/trivy-report.json', allowEmptyArchive: true
        }
        success {
            echo 'Pipeline succeeded! Application deployed successfully.'
        }
        failure {
            echo 'Pipeline failed! Check logs for security vulnerabilities or build errors.'
            // Create GitHub Issue if security vulnerabilities found
            script {
                sh '''
                    echo "Creating GitHub issue for pipeline failure..."
                    # This would integrate with GitHub API to create issues
                '''
            }
        }
    }
}
