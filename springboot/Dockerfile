FROM eclipse-temurin:21-jdk-jammy
WORKDIR /app
COPY target/springboot-app.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java","-jar","app.jar"]
