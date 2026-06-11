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
          sh """
            mkdir -p "${ws}/output"
            find "${ws}" -name "*.md" ! -path "*/.git/*" ! -name "README.md" | while IFS= read -r f; do
              rel="\${f#${ws}/}"
              dir="${ws}/output/\$(dirname "\$rel")"
              base="\$(basename "\$rel" .md)"
              mkdir -p "\$dir"
              docker run --rm \\
                -v "${ws}:/data" \\
                -w /data \\
                pandoc/extra \\
                "\$rel" \\
                -o "output/\$(dirname "\$rel")/\$base.pdf" \\
                --pdf-engine=xelatex \\
                -V geometry:margin=2.5cm \\
                -V fontsize=11pt
            done
          """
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
              -v "${ws}/output:/src" \\
              -v "/home/deploy/documentos/public:/dst" \\
              alpine sh -c "cp -r /src/. /dst/ && echo 'Publicado OK'"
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
              -v "${ws}/output:/src" \\
              -v "/home/deploy/documentos/backup:/dst" \\
              alpine sh -c "cp -r /src/. /dst/ && echo 'Backup OK'"
          """
        }
      }
    }
  }

  post {
    always {
      sh 'rm -rf output || true'
    }
  }
}
