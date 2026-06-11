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
        sh '''
          mkdir -p output
          find . -name "*.md" ! -path "./.git/*" ! -name "README.md" | while IFS= read -r f; do
            rel="${f#./}"
            dir="output/$(dirname "$rel")"
            base="$(basename "$rel" .md)"
            mkdir -p "$dir"
            docker run --rm \
              -v "$(pwd):/data" \
              -w /data \
              pandoc/extra \
              "$rel" \
              -o "$dir/$base.pdf" \
              --pdf-engine=xelatex \
              -V geometry:margin=2.5cm \
              -V fontsize=11pt
          done
        '''
      }
    }

    stage('Publicar — master') {
      when { expression { env.BRANCH == 'master' || env.BRANCH == 'main' } }
      steps {
        sh '''
          docker run --rm \
            -v "$(pwd)/output:/src" \
            -v "/home/deploy/documentos/public:/dst" \
            alpine sh -c "cp -r /src/. /dst/ && echo 'Publicado en /home/deploy/documentos/public'"
        '''
      }
    }

    stage('Backup — develop') {
      when { expression { env.BRANCH == 'develop' } }
      steps {
        sh '''
          docker run --rm \
            -v "$(pwd)/output:/src" \
            -v "/home/deploy/documentos/backup:/dst" \
            alpine sh -c "cp -r /src/. /dst/ && echo 'Backup en /home/deploy/documentos/backup'"
        '''
      }
    }
  }

  post {
    always {
      sh 'rm -rf output || true'
    }
  }
}
