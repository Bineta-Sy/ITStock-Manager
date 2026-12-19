FROM maven:3.9.9-eclipse-temurin-17 AS build
WORKDIR /build
COPY pom.xml .
COPY src ./src
RUN mvn -B -ntp clean package && \
    mvn -B -ntp org.apache.maven.plugins:maven-dependency-plugin:3.8.1:copy \
    -Dartifact=org.postgresql:postgresql:42.7.5 -DoutputDirectory=/build/driver

FROM quay.io/wildfly/wildfly:34.0.1.Final-jdk17
COPY --chown=jboss:root --from=build /build/driver/postgresql-42.7.5.jar /opt/jboss/wildfly/modules/org/postgresql/main/
COPY --chown=jboss:root wildfly/module.xml /opt/jboss/wildfly/modules/org/postgresql/main/module.xml
COPY --chown=jboss:root wildfly/configure.cli /tmp/configure.cli
RUN /opt/jboss/wildfly/bin/jboss-cli.sh --file=/tmp/configure.cli && rm /tmp/configure.cli
COPY --chown=jboss:root --from=build /build/target/ROOT.war /opt/jboss/wildfly/standalone/deployments/ROOT.war
EXPOSE 8080
CMD ["/opt/jboss/wildfly/bin/standalone.sh", "-b", "0.0.0.0"]
