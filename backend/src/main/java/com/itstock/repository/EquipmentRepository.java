package com.itstock.repository;

import com.itstock.entity.Equipment;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import java.util.List;

@ApplicationScoped
public class EquipmentRepository {
    @PersistenceContext(unitName = "itstockPU")
    private EntityManager em;

    public List<Equipment> findAll() {
        return em.createQuery("SELECT e FROM Equipment e ORDER BY e.id DESC", Equipment.class).getResultList();
    }
    public Equipment findById(long id) { return em.find(Equipment.class, id); }
    public Equipment create(Equipment e) {
        em.persist(e);
        em.flush();
        return e;
    }
    public void delete(Equipment e) { em.remove(e); }
}
