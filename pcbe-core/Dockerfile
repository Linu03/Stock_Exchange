FROM gradle:8.5-jdk17-alpine AS builder
WORKDIR /app

COPY build.gradle settings.gradle ./
COPY config ./config
COPY src ./src

RUN gradle build --no-daemon -x test

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN addgroup -S spring && adduser -S spring -G spring
USER spring:spring

COPY --from=builder /app/build/libs/*.jar app.jar

ENTRYPOINT ["java", "-jar", "app.jar"]
