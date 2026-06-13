pipeline {
  agent any

  triggers {
    githubPush()
  }

  stages {

    stage('Checkout') {
      steps {
        checkout scm
        script {
          env.BRANCH = env.GIT_BRANCH?.replaceFirst('origin/', '') ?: env.BRANCH_NAME ?: 'unknown'

          // Traduce el path interno de Jenkins al path real en el host Docker
          def volumeSource = sh(
            script: '''docker inspect jenkins --format '{{range .Mounts}}{{if eq .Destination "/var/jenkins_home"}}{{.Source}}{{end}}{{end}}' ''',
            returnStdout: true
          ).trim()
          env.HOST_WS = env.WORKSPACE.replace('/var/jenkins_home', volumeSource)
        }
      }
    }

    stage('Convertir MD a PDF') {
      steps {
        script {
          def ws     = env.WORKSPACE
          def hostWS = env.HOST_WS

          def found = sh(
            script: "find '${ws}' -name '*.md' ! -path '*/.git/*' ! -path '*/docs/*' ! -name 'README.md'",
            returnStdout: true
          ).trim()

          if (!found) {
            echo 'No hay archivos .md que convertir.'
            return
          }

          found.split('\n').each { filePath ->
            def rel     = filePath.substring(ws.length() + 1)
            def dirName = rel.contains('/') ? rel.substring(0, rel.lastIndexOf('/')) : '.'
            def base    = rel.replaceAll('\\.md$', '')

            sh """
              mkdir -p '${ws}/output/${dirName}'
              docker run --rm \\
                -v '${hostWS}:/data' \\
                -w /data \\
                pandoc/extra \\
                '${rel}' \\
                -o 'output/${dirName}/${base}.pdf' \\
                --pdf-engine=xelatex \\
                -V geometry:margin=2.5cm \\
                -V fontsize=11pt
            """
          }
        }
      }
    }

    stage('Publicar — main') {
      when { expression { env.BRANCH == 'main' } }
      steps {
        script {
          def ws     = env.WORKSPACE
          def hostWS = env.HOST_WS
          sh """
            docker run --rm \\
              -v '${hostWS}/output:/src' \\
              -v '/home/deploy/documentos/public:/dst' \\
              alpine sh -c 'rm -rf /dst/* && cp -r /src/. /dst/ && echo Publicado OK'
          """
        }
      }
    }

    stage('Backup — develop') {
      when { expression { env.BRANCH == 'develop' } }
      steps {
        script {
          def ws     = env.WORKSPACE
          def hostWS = env.HOST_WS
          sh """
            docker run --rm \\
              -v '${hostWS}/output:/src' \\
              -v '/home/deploy/documentos/backup:/dst' \\
              alpine sh -c 'rm -rf /dst/* && cp -r /src/. /dst/ && echo Backup OK'
          """
        }
      }
    }
  }

  post {
    always {
      sh "rm -rf '${env.WORKSPACE}/output' || true"
    }
  }
}
