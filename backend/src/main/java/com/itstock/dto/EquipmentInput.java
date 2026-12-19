package com.itstock.dto;

// DTO de réception JSON : Integer permet de détecter les champs absents.
public class EquipmentInput {
    public String name;
    public String category;
    public Integer quantity;
    public Integer minStock;
    public String location;
    public String description;
}
