
def deployWithAnsible(String phase) {

    withCredentials([
        sshUserPrivateKey(
            credentialsId: 'ec2-ssh-key',
            keyFileVariable: 'SSH_KEY',
            usernameVariable: 'SSH_USER'
        )
    ]) {
        withEnv(["DEPLOY_PHASE=${phase}"]) {

            sh '''
                mkdir -p "$HOME/.ssh"
                chmod 700 "$HOME/.ssh"

                ansible-playbook \
                    -i "$APP_PRIVATE_IP," \
                    -u "$SSH_USER" \
                    --private-key "$SSH_KEY" \
                    --ssh-common-args="-o StrictHostKeyChecking=accept-new" \
                    --extra-vars "image_ref=$IMAGE_REF" \
                    --tags "$DEPLOY_PHASE" \
                    ansible/deploy-automation.yml
            '''
        }
    }
}


pipeline {

    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timeout(time: 45, unit: 'MINUTES')
        timestamps()
    }

    triggers {
        githubPush()
    }

    environment {
        IMAGE_NAME = 'criscanayon/motionfolio'

        TF_STATE_DIR = '/var/lib/jenkins/ensf519-final'

        ANSIBLE_HOST_KEY_CHECKING = 'True'

        CI = 'true'
    }

    stages {

        // STAGE 1 - GITHUB CHECKOUT

        stage('1 - GitHub Checkout') {

            steps {

                checkout scm

                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG =
                        "${env.GIT_SHA}-${env.BUILD_NUMBER}"

                    env.IMAGE_REF =
                        "${env.IMAGE_NAME}:${env.IMAGE_TAG}"
                }

                sh '''
                    echo "GitHub commit:"
                    git log -1 --oneline

                    echo "Docker image: $IMAGE_REF"
                '''
            }
        }


        // STAGE 2 - APPLICATION BUILD

        stage('2 - Build Application') {

            steps {

                sh '''
                    npm ci

                    npm run build

                    test -f build/index.html

                    ls -lah build/
                '''
            }
        }


        // STAGE 3 - SELENIUM TESTING

        stage('3 - Selenium Testing') {

            steps {

                sh '''
                    rm -rf reports

                    bash scripts/run-tests.sh
                '''
            }

            post {

                always {

                    junit(
                        testResults: 'reports/selenium-results.xml',
                        allowEmptyResults: true
                    )

                    archiveArtifacts(
                        artifacts: 'vite-preview.log',
                        allowEmptyArchive: true
                    )
                }
            }
        }


        // STAGE 4 - DOCKER BUILD AND PUSH

        stage('4 - Docker Build and Push') {

            steps {

                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {

                    sh '''
                        set -eu
                        set +x

                        export DOCKER_CONFIG
                        DOCKER_CONFIG=$(mktemp -d)

                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        docker build -t "$IMAGE_REF" .

                        printf '%s' "$DOCKER_TOKEN" |
                            docker login \
                                -u "$DOCKER_USER" \
                                --password-stdin

                        docker push "$IMAGE_REF"

                        docker logout

                        echo "Published image: $IMAGE_REF"
                    '''
                }
            }
        }


        // STAGE 5 - TERRAFORM DEPLOYMENT

        stage('5 - Terraform Server Deployment') {

            steps {

                sh '''
                    terraform -chdir=terraform init \
                        -input=false \
                        -reconfigure \
                        -backend-config="path=$TF_STATE_DIR/terraform.tfstate"

                    terraform -chdir=terraform validate

                    terraform -chdir=terraform plan \
                        -input=false \
                        -var-file="$TF_STATE_DIR/deployment.tfvars" \
                        -out=deployment.tfplan

                    terraform -chdir=terraform apply \
                        -input=false \
                        deployment.tfplan

                    terraform -chdir=terraform output
                '''

                script {

                    env.APP_PUBLIC_IP = sh(
                        script: '''
                            terraform -chdir=terraform \
                                output -raw public_ip
                        ''',
                        returnStdout: true
                    ).trim()

                    env.APP_PRIVATE_IP = sh(
                        script: '''
                            terraform -chdir=terraform \
                                output -raw private_ip
                        ''',
                        returnStdout: true
                    ).trim()
                }

                echo "Application public IP: ${env.APP_PUBLIC_IP}"
                echo "Application private IP: ${env.APP_PRIVATE_IP}"
            }
        }


        // STAGE 6 - ANSIBLE CONFIGURATION

        stage('6 - Ansible Server Configuration') {

            steps {

                sh '''
                    ansible-playbook \
                        -i localhost, \
                        ansible/deploy-automation.yml \
                        --syntax-check
                '''

                script {
                    deployWithAnsible('configure')
                }
            }
        }


        // STAGE 7 - DOCKER CONTAINER EXECUTION

        stage('7 - Docker Container Execution') {

            steps {

                script {
                    deployWithAnsible('container')
                }

                sh '''
                    curl -fsS \
                        --retry 10 \
                        --retry-all-errors \
                        --retry-delay 3 \
                        "http://$APP_PRIVATE_IP:8090/" \
                        > /dev/null

                    echo "Docker application is reachable"
                '''

                echo "Docker URL: http://${env.APP_PUBLIC_IP}:8090"
            }
        }


        // STAGE 8 - KUBERNETES ORCHESTRATION

        stage('8 - Kubernetes Orchestration') {

            steps {

                script {
                    deployWithAnsible('kubernetes')
                }

                sh '''
                    curl -fsS \
                        --retry 20 \
                        --retry-all-errors \
                        --retry-delay 3 \
                        "http://$APP_PRIVATE_IP:30080/" \
                        > /dev/null

                    echo "Kubernetes application is reachable"
                '''

                echo "Kubernetes URL: http://${env.APP_PUBLIC_IP}:30080"
            }
        }
    }


    post {

        success {

            echo "All eight pipeline stages succeeded."

            echo "Deployed image: ${env.IMAGE_REF}"

            echo "Docker: http://${env.APP_PUBLIC_IP}:8090"

            echo "Kubernetes: http://${env.APP_PUBLIC_IP}:30080"
        }

        failure {

            echo "Pipeline failed. Inspect the failed stage."
        }

        always {

            archiveArtifacts(
                artifacts: 'reports/*.xml',
                allowEmptyArchive: true
            )
        }
    }
}
