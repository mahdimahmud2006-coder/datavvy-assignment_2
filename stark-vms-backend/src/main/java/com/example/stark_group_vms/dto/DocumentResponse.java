package com.example.stark_group_vms.dto;

import com.example.stark_group_vms.entity.VehicleDocument;
import com.example.stark_group_vms.enums.DocumentType;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record DocumentResponse(Long id, Long vehicleId, DocumentType type, String fileName,
                               String contentType, LocalDate expiresAt, LocalDateTime uploadedAt) {
    public static DocumentResponse from(VehicleDocument d) {
        return new DocumentResponse(d.getId(), d.getVehicle().getId(), d.getType(), d.getFileName(),
                d.getContentType(), d.getExpiresAt(), d.getUploadedAt());
    }
}
