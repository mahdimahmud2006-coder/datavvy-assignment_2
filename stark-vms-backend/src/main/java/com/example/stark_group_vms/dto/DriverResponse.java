package com.example.stark_group_vms.dto;

import com.example.stark_group_vms.entity.Driver;
import java.time.LocalDate;

public record DriverResponse(Long id, String name, String phone, String licenseNumber,
                             LocalDate licenseExpiresAt, Long assignedVehicleId, String assignedVehicleNumber) {
    public static DriverResponse from(Driver d) {
        return new DriverResponse(d.getId(), d.getName(), d.getPhone(), d.getLicenseNumber(),
                d.getLicenseExpiresAt(), d.getAssignedVehicle() == null ? null : d.getAssignedVehicle().getId(),
                d.getAssignedVehicle() == null ? null : d.getAssignedVehicle().getVehicleNumber());
    }
}
