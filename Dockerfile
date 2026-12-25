FROM 10.2.18.151:8082/java-images/eclipse-temurin:21-jre

LABEL maintainer="DevOps Team" application="aml-common-service"

RUN groupadd -r -g 1001 appgroup && useradd -r -u 1001 -g appgroup appuser

WORKDIR /app

COPY --chown=appuser:appgroup target/*.jar app.jar
COPY --chown=appuser:appgroup k8s/opentelemetry/opentelemetry-javaagent.jar opentelemetry-javaagent.jar

USER appuser

EXPOSE 8084

ENTRYPOINT ["java","-jar","/app/app.jar"]
