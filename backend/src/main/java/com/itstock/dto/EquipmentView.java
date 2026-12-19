package com.itstock.dto;

import com.itstock.entity.Equipment;

public class EquipmentView {
    public Long id;
    public String name;
    public String category;
    public int quantity;
    public int minStock;
    public String location;
    public String description;
    public String createdAt;

    public EquipmentView() {}
    public EquipmentView(Equipment e) {
        id = e.getId();
        name = e.getName();
        category = e.getCategory();
        quantity = e.getQuantity();
        minStock = e.getMinStock();
        location = e.getLocation();
        description = e.getDescription();
        createdAt = e.getCreatedAt().toString();
    }
}
