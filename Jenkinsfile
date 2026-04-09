pipeline {
    agent any

    tools {
        terraform '1.9'
    }

    environment {
        APP_NAME    = 'flask-api'
        APP_DIR     = 'app'
        TF_DIR      = 'terraform'
        ANSIBLE_DIR = 'ansible'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Pruebas') {
            steps {
                sh '''
                    pip install -r ${APP_DIR}/requirements.txt
                    pytest ${APP_DIR}/tests/ -v
                '''
            }
            post {
                failure {
                    error 'Fallaron los tests. Pipeline detenido.'
                }
                success {
                    echo 'Pruebas unitarias superadas correctamente.'
                }
            }
        }

        stage('Terraform') {
            steps {
                withCredentials([
                    [
                        $class: 'AmazonWebServicesCredentialsBinding',
                        credentialsId: 'aws-credentials',
                        accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                        secretKeyVariable: 'AWS_SECRET_ACCESS_KEY'
                    ],
                    file(credentialsId: 'pem-key', variable: 'PEM_KEY_PATH')
                ]) {
                    sh '''
                        cd ${TF_DIR}
                        terraform init
                        terraform validate
                        terraform plan -var="ruta_private_key=${PEM_KEY_PATH}"
                        terraform apply -auto-approve -var="ruta_private_key=${PEM_KEY_PATH}"
                    '''
                }
            }
        }

        stage('Deploy con Ansible') {
            steps {
                withCredentials([
                    file(credentialsId: 'pem-key', variable: 'PEM_KEY_PATH')
                ]) {
                    sh '''
                        cd ${ANSIBLE_DIR}
                        ansible-playbook -i inventory playbook.yml \
                            --private-key ${PEM_KEY_PATH}
                    '''
                }
            }
        }

        stage('Terraform Destroy') {
            steps {
                input message: '¿Confirmas la destrucción de la infraestructura?', ok: 'Destruir'
                withCredentials([
                    [
                        $class: 'AmazonWebServicesCredentialsBinding',
                        credentialsId: 'aws-credentials',
                        accessKeyVariable: 'AWS_ACCESS_KEY_ID',
                        secretKeyVariable: 'AWS_SECRET_ACCESS_KEY'
                    ],
                    file(credentialsId: 'pem-key', variable: 'PEM_KEY_PATH')
                ]) {
                    sh '''
                        cd ${TF_DIR}
                        terraform destroy -auto-approve -var="ruta_private_key=${PEM_KEY_PATH}"
                    '''
                }
            }
        }

    }

    post {
        success {
            echo 'Pipeline completado correctamente.'
        }
        failure {
            echo 'Error en el pipeline.'
        }
    }
}
