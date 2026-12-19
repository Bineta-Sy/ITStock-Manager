package com.itstock.resource;

import jakarta.annotation.Resource;
import jakarta.enterprise.context.RequestScoped;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import javax.sql.DataSource;
import java.sql.SQLException;
import java.util.Map;

@Path("/health")
@RequestScoped
@Produces(MediaType.APPLICATION_JSON)
public class HealthResource {
    @Resource(lookup = "java:jboss/datasources/ITStockDS")
    private DataSource dataSource;

    @GET
    public Response health() {
        try (var connection = dataSource.getConnection();
             var statement = connection.createStatement()) {
            statement.setQueryTimeout(3);
            // Vérifie aussi que le schéma de l'inventaire existe.
            try (var result = statement.executeQuery("SELECT 1 FROM equipments LIMIT 1")) {
                return Response.ok(Map.of("status", "UP", "database", "UP")).build();
            }
        } catch (SQLException e) {
            return Response.status(503).entity(Map.of("status", "DOWN", "database", "DOWN")).build();
        }
    }
}
