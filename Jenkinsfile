pipeline {
    agent any

    environment {
        AWS_DEFAULT_REGION = 'us-east-1'
        AWS_ACCOUNT_ID = '028892270743'
        ECR_REGISTRY = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com"
        PROJECT_NAME = 'function-manager'
        
        // ECR Repository URLs
        FRONTEND_REPO = "${ECR_REGISTRY}/${PROJECT_NAME}-frontend"
        BACKEND_REPO = "${ECR_REGISTRY}/${PROJECT_NAME}-backend"
        
        // Image tags
        IMAGE_TAG = "${env.BUILD_NUMBER}"
        LATEST_TAG = 'latest'
        
        // ECS Configuration
        ECS_CLUSTER = "${PROJECT_NAME}-cluster"
        FRONTEND_SERVICE = "${PROJECT_NAME}-frontend"
        BACKEND_SERVICE = "${PROJECT_NAME}-backend"
        
        // Build args
        TARGET_PLATFORM = 'linux/arm64'
    }

    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 30, unit: 'MINUTES')
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out source code...'
                checkout scm
                
                script {
                    env.GIT_COMMIT_SHORT = sh(
                        script: "git rev-parse --short HEAD",
                        returnStdout: true
                    ).trim()
                    
                    env.BUILD_INFO = "${env.BUILD_NUMBER}-${env.GIT_COMMIT_SHORT}"
                    echo "Build info: ${env.BUILD_INFO}"
                }
            }
        }

        stage('Configure AWS') {
            steps {
                withCredentials([aws(credentialsId: 'aws-credentials', region: env.AWS_DEFAULT_REGION)]) {
                    script {
                        // Verify AWS credentials
                        sh 'aws sts get-caller-identity'
                        
                        // Login to ECR
                        sh '''
                            echo "Logging into Amazon ECR..."
                            aws ecr get-login-password --region $AWS_DEFAULT_REGION | docker login --username AWS --password-stdin $ECR_REGISTRY
                        '''
                        
                        // Get ALB DNS name for frontend build
                        env.ALB_DNS_NAME = sh(
                            script: """
                                aws elbv2 describe-load-balancers \\
                                    --names "${PROJECT_NAME}-alb" \\
                                    --query 'LoadBalancers[0].DNSName' \\
                                    --output text \\
                                    --region $AWS_DEFAULT_REGION 2>/dev/null || echo ''
                            """,
                            returnStdout: true
                        ).trim()
                        
                        if (env.ALB_DNS_NAME && env.ALB_DNS_NAME != 'None') {
                            env.REACT_APP_API_URL = "http://${env.ALB_DNS_NAME}"
                            echo "Using ALB DNS: ${env.REACT_APP_API_URL}"
                        } else {
                            env.REACT_APP_API_URL = "http://localhost"
                            echo "ALB not found, using fallback URL: ${env.REACT_APP_API_URL}"
                        }
                    }
                }
            }
        }

        stage('Build Images') {
            parallel {
                stage('Build Backend') {
                    steps {
                        dir('backend') {
                            script {
                                echo 'Building backend Docker image...'
                                sh """
                                    docker build \\
                                        --platform ${TARGET_PLATFORM} \\
                                        -t ${BACKEND_REPO}:${IMAGE_TAG} \\
                                        -t ${BACKEND_REPO}:${LATEST_TAG} \\
                                        .
                                """
                            }
                        }
                    }
                }
                
                stage('Build Frontend') {
                    steps {
                        dir('frontend') {
                            script {
                                echo 'Building frontend Docker image...'
                                sh """
                                    docker build \\
                                        --platform ${TARGET_PLATFORM} \\
                                        --build-arg REACT_APP_API_URL=${env.REACT_APP_API_URL} \\
                                        -t ${FRONTEND_REPO}:${IMAGE_TAG} \\
                                        -t ${FRONTEND_REPO}:${LATEST_TAG} \\
                                        .
                                """
                            }
                        }
                    }
                }
            }
        }

        stage('Push Images') {
            parallel {
                stage('Push Backend') {
                    steps {
                        script {
                            echo 'Pushing backend image to ECR...'
                            sh """
                                docker push ${BACKEND_REPO}:${IMAGE_TAG}
                                docker push ${BACKEND_REPO}:${LATEST_TAG}
                            """
                        }
                    }
                }
                
                stage('Push Frontend') {
                    steps {
                        script {
                            echo 'Pushing frontend image to ECR...'
                            sh """
                                docker push ${FRONTEND_REPO}:${IMAGE_TAG}
                                docker push ${FRONTEND_REPO}:${LATEST_TAG}
                            """
                        }
                    }
                }
            }
        }

        stage('Deploy Infrastructure') {
            steps {
                dir('terraform-ecs') {
                    withCredentials([aws(credentialsId: 'aws-credentials', region: env.AWS_DEFAULT_REGION)]) {
                        script {
                            echo 'Deploying infrastructure with Terraform...'
                            
                            // Initialize Terraform
                            sh 'terraform init'
                            
                            // Plan the deployment
                            sh '''
                                terraform plan \\
                                    -var="frontend_image_uri=${FRONTEND_REPO}:${LATEST_TAG}" \\
                                    -var="backend_image_uri=${BACKEND_REPO}:${LATEST_TAG}" \\
                                    -out=tfplan
                            '''
                            
                            // Apply the changes
                            sh 'terraform apply -auto-approve tfplan'
                            
                            // Get outputs
                            env.ALB_URL = sh(
                                script: 'terraform output -raw alb_url',
                                returnStdout: true
                            ).trim()
                        }
                    }
                }
            }
        }

        stage('Update ECS Services') {
            steps {
                withCredentials([aws(credentialsId: 'aws-credentials', region: env.AWS_DEFAULT_REGION)]) {
                    script {
                        echo 'Updating ECS services...'
                        
                        // Update backend service
                        sh """
                            aws ecs update-service \\
                                --cluster ${ECS_CLUSTER} \\
                                --service ${BACKEND_SERVICE} \\
                                --force-new-deployment \\
                                --region ${AWS_DEFAULT_REGION}
                        """
                        
                        // Update frontend service
                        sh """
                            aws ecs update-service \\
                                --cluster ${ECS_CLUSTER} \\
                                --service ${FRONTEND_SERVICE} \\
                                --force-new-deployment \\
                                --region ${AWS_DEFAULT_REGION}
                        """
                        
                        echo 'ECS services updated successfully!'
                    }
                }
            }
        }

        stage('Wait for Deployment') {
            steps {
                withCredentials([aws(credentialsId: 'aws-credentials', region: env.AWS_DEFAULT_REGION)]) {
                    script {
                        echo 'Waiting for services to become stable...'
                        
                        // Wait for backend service
                        sh """
                            echo "Waiting for backend service to stabilize..."
                            timeout 600 aws ecs wait services-stable \\
                                --cluster ${ECS_CLUSTER} \\
                                --services ${BACKEND_SERVICE} \\
                                --region ${AWS_DEFAULT_REGION}
                        """
                        
                        // Wait for frontend service
                        sh """
                            echo "Waiting for frontend service to stabilize..."
                            timeout 600 aws ecs wait services-stable \\
                                --cluster ${ECS_CLUSTER} \\
                                --services ${FRONTEND_SERVICE} \\
                                --region ${AWS_DEFAULT_REGION}
                        """
                        
                        echo 'All services are stable!'
                    }
                }
            }
        }

        stage('Health Check') {
            steps {
                script {
                    if (env.ALB_URL) {
                        echo "Running health checks against: ${env.ALB_URL}"
                        
                        // Health check for frontend
                        sh """
                            echo "Testing frontend..."
                            curl -f -s -o /dev/null -w "%{http_code}" ${env.ALB_URL} | grep -q "200" || exit 1
                        """
                        
                        // Health check for backend API
                        sh """
                            echo "Testing backend API..."
                            curl -f -s -o /dev/null -w "%{http_code}" ${env.ALB_URL}/api/up | grep -q "200" || exit 1
                        """
                        
                        echo 'Health checks passed!'
                    } else {
                        echo 'Skipping health checks - ALB URL not available'
                    }
                }
            }
        }
    }

    post {
        always {
            script {
                // Clean up Docker images to save space
                sh '''
                    echo "Cleaning up Docker images..."
                    docker image prune -f --filter "until=24h" || true
                '''
            }
        }
        
        success {
            script {
                echo "✅ Deployment successful!"
                if (env.ALB_URL) {
                    echo "🌐 Application URL: ${env.ALB_URL}"
                }
                echo "📦 Backend image: ${BACKEND_REPO}:${IMAGE_TAG}"
                echo "📦 Frontend image: ${FRONTEND_REPO}:${IMAGE_TAG}"
            }
        }
        
        failure {
            script {
                echo "❌ Deployment failed!"
                echo "Check the logs above for details."
                
                // Optional: Get recent ECS events for debugging
                sh '''
                    echo "Recent ECS service events:"
                    aws ecs describe-services \\
                        --cluster ${ECS_CLUSTER} \\
                        --services ${BACKEND_SERVICE} ${FRONTEND_SERVICE} \\
                        --query 'services[*].events[0:3].[createdAt,message]' \\
                        --output table \\
                        --region ${AWS_DEFAULT_REGION} || true
                '''
            }
        }
    }
}