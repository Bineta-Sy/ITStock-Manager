package com.itstock.entity;

import jakarta.persistence.*;
import java.time.OffsetDateTime;

@Entity
@Table(name = "equipments")
public class Equipment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @Column(nullable = false, length = 120)
    private String name;
    @Column(nullable = false, length = 60)
    private String category;
    @Column(nullable = false)
    private int quantity;
    @Column(name = "min_stock", nullable = false)
    private int minStock;
    @Column(nullable = false, length = 120)
    private String location;
    @Column(nullable = false, length = 1000)
    private String description;
    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt;

    protected Equipment() {}
    public Equipment(String name, String category, int quantity, int minStock, String location, String description) {
        this.createdAt = OffsetDateTime.now();
        update(name, category, quantity, minStock, location, description);
    }
    public void update(String name, String category, int quantity, int minStock, String location, String description) {
        this.name = name;
        this.category = category;
        this.quantity = quantity;
        this.minStock = minStock;
        this.location = location;
        this.description = description;
    }
    public Long getId() { return id; }
    public String getName() { return name; }
    public String getCategory() { return category; }
    public int getQuantity() { return quantity; }
    public int getMinStock() { return minStock; }
    public String getLocation() { return location; }
    public String getDescription() { return description; }
    public OffsetDateTime getCreatedAt() { return createdAt; }
}
