# Build stage
FROM maven:3.9.9-eclipse-temurin-21-alpine as builder

WORKDIR /app

# Copy pom.xml and download dependencies
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source code and build
COPY src ./src
RUN mvn clean package -DskipTests

# Runtime stage
FROM eclipse-temurin:21-jre-alpine

WORKDIR /app

# Copy the built JAR from builder stage
COPY --from=builder /app/target/*.jar app.jar

# Expose port
EXPOSE 9966

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 
  CMD wget --no-verbose --tries=1 --spider http://localhost:9966/petclinic/actuator/health || exit 1

# Run the application
ENTRYPOINT ["java", "-jar", "app.jar"]
