package com.example.stark_group_vms.dto;

import com.example.stark_group_vms.entity.MaintenanceRecord;
import com.example.stark_group_vms.enums.MaintenanceType;
import java.math.BigDecimal;
import java.time.LocalDate;

public record MaintenanceResponse(Long id, Long vehicleId, LocalDate servicedAt,
                                  String description, String provider, BigDecimal cost, Integer odometerKm,
                                  MaintenanceType maintenanceType, String notes) {
    public static MaintenanceResponse from(MaintenanceRecord m) {
        return new MaintenanceResponse(m.getId(), m.getVehicle().getId(), m.getServicedAt(),
                m.getDescription(), m.getProvider(), m.getCost(), m.getOdometerKm(),
                m.getMaintenanceType(), m.getNotes());
    }
}
