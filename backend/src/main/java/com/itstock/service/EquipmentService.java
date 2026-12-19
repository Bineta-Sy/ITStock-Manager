package com.itstock.service;

import com.itstock.dto.EquipmentInput;
import com.itstock.dto.EquipmentView;
import com.itstock.entity.Equipment;
import com.itstock.exception.ApiException;
import com.itstock.repository.EquipmentRepository;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;
import jakarta.transaction.Transactional;
import java.util.List;

@ApplicationScoped
@Transactional
public class EquipmentService {
    @Inject private EquipmentRepository repository;

    public List<EquipmentView> list() {
        return repository.findAll().stream().map(EquipmentView::new).toList();
    }
    public EquipmentView get(long id) { return new EquipmentView(find(id)); }
    public EquipmentView create(EquipmentInput input) {
        validate(input);
        return new EquipmentView(repository.create(new Equipment(input.name, input.category,
                input.quantity, input.minStock, input.location, input.description)));
    }
    public EquipmentView update(long id, EquipmentInput input) {
        validate(input);
        Equipment e = find(id);
        e.update(input.name, input.category, input.quantity, input.minStock, input.location, input.description);
        return new EquipmentView(e);
    }
    public void delete(long id) { repository.delete(find(id)); }

    private Equipment find(long id) {
        Equipment e = repository.findById(id);
        if (e == null) throw new ApiException(404, "Équipement introuvable.");
        return e;
    }
    private static void validate(EquipmentInput i) {
        if (i == null) throw new ApiException(400, "Le corps JSON est obligatoire.");
        i.name = required(i.name, "Nom", 120);
        i.category = required(i.category, "Catégorie", 60);
        i.location = required(i.location, "Emplacement", 120);
        if (i.quantity == null || i.quantity < 0 || i.quantity > 1000000)
            throw new ApiException(400, "La quantité doit être comprise entre 0 et 1 000 000.");
        if (i.minStock == null || i.minStock < 0 || i.minStock > 1000000)
            throw new ApiException(400, "Le seuil doit être compris entre 0 et 1 000 000.");
        i.description = i.description == null ? "" : i.description.strip();
        if (i.description.length() > 1000) throw new ApiException(400, "Description limitée à 1 000 caractères.");
    }
    private static String required(String value, String label, int max) {
        if (value == null || value.isBlank()) throw new ApiException(400, label + " obligatoire.");
        String clean = value.strip();
        if (clean.length() > max) throw new ApiException(400, label + " : maximum " + max + " caractères.");
        return clean;
    }
}
