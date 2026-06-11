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
        }
      }
    }

    stage('Convertir MD a PDF') {
      steps {
        script {
          def ws = env.WORKSPACE

          def found = sh(
            script: "find '${ws}' -name '*.md' ! -path '*/.git/*' ! -name 'README.md'",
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
                -v '${ws}:/data' \\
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

    stage('Publicar — master') {
      when { expression { env.BRANCH == 'master' || env.BRANCH == 'main' } }
      steps {
        script {
          def ws = env.WORKSPACE
          sh """
            docker run --rm \\
              -v '${ws}/output:/src' \\
              -v '/home/deploy/documentos/public:/dst' \\
              alpine sh -c 'cp -r /src/. /dst/ && echo Publicado OK'
          """
        }
      }
    }

    stage('Backup — develop') {
      when { expression { env.BRANCH == 'develop' } }
      steps {
        script {
          def ws = env.WORKSPACE
          sh """
            docker run --rm \\
              -v '${ws}/output:/src' \\
              -v '/home/deploy/documentos/backup:/dst' \\
              alpine sh -c 'cp -r /src/. /dst/ && echo Backup OK'
          """
        }
      }
    }
  }

  post {
    always {
      script {
        def ws = env.WORKSPACE
        sh "rm -rf '${ws}/output' || true"
      }
    }
  }
}
