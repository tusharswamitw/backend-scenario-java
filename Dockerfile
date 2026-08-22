# ── Stage 1: Build ────────────────────────────────────────────────────────────
# Uses Maven + JDK 17 to compile and package the fat JAR.
# The Maven cache layer is kept separate to maximise Docker layer cache hits.
FROM eclipse-temurin:17-jdk-alpine AS builder

WORKDIR /workspace

# Copy dependency descriptors first — this layer is invalidated only when
# pom.xml changes, so subsequent builds that only change source code skip
# the expensive dependency-download step.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
RUN ./mvnw dependency:go-offline -q

# Copy source and build the runnable JAR (tests are run separately in CI)
COPY src/ src/
RUN ./mvnw clean package -DskipTests -q

# ── Stage 2: Runtime ──────────────────────────────────────────────────────────
# Minimal JRE-only image — no build tools, no source code.
FROM eclipse-temurin:17-jre-alpine AS runtime

# Create a non-root user for least-privilege execution
RUN addgroup -S petclinic && adduser -S petclinic -G petclinic

WORKDIR /app

# Copy only the fat JAR from the builder stage
COPY --from=builder /workspace/target/spring-petclinic-rest-*.jar app.jar

# Health-check using the actuator endpoint (matches k8s liveness/readiness probes)
HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 
  CMD wget -qO- http://localhost:9966/petclinic/actuator/health || exit 1

USER petclinic

EXPOSE 9966

ENTRYPOINT ["java", 
  "-XX:+UseContainerSupport", 
  "-XX:MaxRAMPercentage=75.0", 
  "-Djava.security.egd=file:/dev/./urandom", 
  "-jar", "app.jar"]
