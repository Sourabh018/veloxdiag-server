FROM maven:3.9-eclipse-temurin-21 AS build

WORKDIR /app

# Mirror of Maven Central (avoids 429 rate limit) + retries
RUN mkdir -p /root/.m2 && printf '%s\n' \
'<settings>' \
'  <mirrors>' \
'    <mirror>' \
'      <id>google-central</id>' \
'      <mirrorOf>central</mirrorOf>' \
'      <url>https://maven-central.storage-download.googleapis.com/maven2/</url>' \
'    </mirror>' \
'  </mirrors>' \
'</settings>' > /root/.m2/settings.xml

ENV MAVEN_OPTS="-Dmaven.wagon.http.retryHandler.count=10"

COPY pom.xml .
COPY .mvn/ .mvn/
RUN for i in 1 2 3 4 5; do mvn dependency:go-offline -B && break || (echo "retry $i" && sleep 30); done

COPY . .
RUN for i in 1 2 3 4 5; do mvn clean package -DskipTests -B && break || (echo "retry $i" && sleep 30); done

FROM eclipse-temurin:21-jre

WORKDIR /app

COPY --from=build /app/target/*.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java","-XX:-OmitStackTraceInFastThrow","-jar","app.jar"]
