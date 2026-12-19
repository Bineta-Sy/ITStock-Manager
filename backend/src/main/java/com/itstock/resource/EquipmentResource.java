package com.itstock.resource;

import com.itstock.dto.EquipmentInput;
import com.itstock.dto.EquipmentView;
import com.itstock.service.EquipmentService;
import jakarta.enterprise.context.RequestScoped;
import jakarta.inject.Inject;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.*;
import java.util.List;

@Path("/equipments")
@RequestScoped
@Consumes(MediaType.APPLICATION_JSON)
@Produces(MediaType.APPLICATION_JSON)
public class EquipmentResource {
    @Inject private EquipmentService service;
    @GET public List<EquipmentView> list() { return service.list(); }
    @GET @Path("/{id}") public EquipmentView get(@PathParam("id") long id) { return service.get(id); }
    @POST public Response create(EquipmentInput input, @Context UriInfo uri) {
        EquipmentView result = service.create(input);
        return Response.created(uri.getAbsolutePathBuilder().path(result.id.toString()).build()).entity(result).build();
    }
    @PUT @Path("/{id}") public EquipmentView update(@PathParam("id") long id, EquipmentInput input) {
        return service.update(id, input);
    }
    @DELETE @Path("/{id}") public Response delete(@PathParam("id") long id) {
        service.delete(id);
        return Response.noContent().build();
    }
}
