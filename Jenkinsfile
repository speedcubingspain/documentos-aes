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

          if (env.BRANCH in ['develop', 'main']) {
            slackSend(
              color: '#439FE0',
              message: "🚀 *Documentos AES — build iniciado*\n" +
                       "Rama: `${env.BRANCH}` | Commit: `${env.GIT_COMMIT?.take(7) ?: '?'}`\n" +
                       "<${env.BUILD_URL}|Ver build>"
            )
          }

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

          // Imagen propia: pandoc + WeasyPrint (ver Dockerfile). La fuente Montserrat
          // va en assets/fonts/ y se monta en runtime, no en la imagen.
          // Docker cachea las capas: solo se reconstruye si cambia el Dockerfile.
          // El contexto de build lo lee el CLI, así que usa la ruta del contenedor
          // Jenkins (ws), no la del host.
          // retry: absorbe timeouts transitorios al descargar la imagen base de Docker Hub.
          retry(3) {
            sh "docker build -t aes-docs-builder '${ws}'"
          }

          // build.sh genera los PDF con portada + cabecera + pie en ./output,
          // respetando la estructura de carpetas del repo.
          sh """
            docker run --rm \\
              -u \$(id -u):\$(id -g) \\
              -e HOME=/tmp -e XDG_CACHE_HOME=/tmp \\
              -v '${hostWS}:/data' \\
              -w /data \\
              aes-docs-builder \\
              bash bin/build.sh
          """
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
    success {
      script {
        if (env.BRANCH == 'main') {
          slackSend(
            color: 'good',
            message: "✅ *Documentos AES — publicado*\n" +
                     "Commit: `${env.GIT_COMMIT?.take(7) ?: '?'}` · " +
                     "<https://documentos.speedcubingspain.org|documentos.speedcubingspain.org>"
          )
        } else if (env.BRANCH == 'develop') {
          slackSend(
            color: 'good',
            message: "✅ *Documentos AES — backup actualizado*\n" +
                     "Commit: `${env.GIT_COMMIT?.take(7) ?: '?'}` · " +
                     "<https://backup.documentos.speedcubingspain.org|backup.documentos.speedcubingspain.org>"
          )
        }
      }
    }
    failure {
      script {
        if (env.BRANCH in ['develop', 'main']) {
          slackSend(
            color: 'danger',
            message: "❌ *Documentos AES — build fallido*\n" +
                     "Rama: `${env.BRANCH}` | Commit: `${env.GIT_COMMIT?.take(7) ?: '?'}`\n" +
                     "<${env.BUILD_URL}console|Ver logs>"
          )
        }
      }
    }
    always {
      sh "rm -rf '${env.WORKSPACE}/output' || true"

      // Limpieza acotada A ESTE proyecto mediante la label del Dockerfile
      // (org.speedcubingspain.project=documentos-aes). El daemon Docker es
      // compartido con otros pipelines, así que NO se usa prune global:
      //  - se borran los contenedores parados de este proyecto (los del
      //    pipeline usan --rm, esto solo pilla los de builds que petaron),
      //  - se borra la imagen anterior de aes-docs-builder cuando un build
      //    nuevo la deja sin tag (al cambiar el Dockerfile).
      sh '''
        L="label=org.speedcubingspain.project=documentos-aes"
        docker ps -aq --filter "$L" --filter "status=exited" | xargs -r docker rm -f || true
        docker image prune -f --filter "$L" || true
      '''
    }
  }
}
