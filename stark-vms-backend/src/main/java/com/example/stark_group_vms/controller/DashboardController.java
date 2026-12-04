package com.example.stark_group_vms.controller;

import com.example.stark_group_vms.dto.DashboardResponse;
import com.example.stark_group_vms.dto.MaintenanceSummary;
import com.example.stark_group_vms.enums.MaintenanceType;
import com.example.stark_group_vms.enums.VehicleStatus;
import com.example.stark_group_vms.repository.*;
import org.springframework.web.bind.annotation.*;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.transaction.annotation.Transactional;

@RestController @CrossOrigin(origins = "*") @RequestMapping("/api/dashboard")
public class DashboardController {
    private final VehicleRepository vehicles;
    private final DriverRepository drivers;
    private final MaintenanceRepository maintenance;
    private final VehicleDocumentRepository documents;
    public DashboardController(VehicleRepository vehicles, DriverRepository drivers,
                               MaintenanceRepository maintenance, VehicleDocumentRepository documents) {
        this.vehicles = vehicles; this.drivers = drivers; this.maintenance = maintenance; this.documents = documents;
    }
    @GetMapping @Transactional(readOnly = true)
    public DashboardResponse get() {
        LocalDate today = LocalDate.now();
        LocalDate monthStart = today.withDayOfMonth(1);
        LocalDate monthEnd = monthStart.plusMonths(1).minusDays(1);
        Map<String, Long> byType = new LinkedHashMap<>();
        for (MaintenanceType type : MaintenanceType.values()) {
            byType.put(type.name(), maintenance.countByMaintenanceType(type));
        }
        MaintenanceSummary summary = new MaintenanceSummary(maintenance.totalCost(),
                maintenance.costBetween(monthStart, monthEnd),
                maintenance.countByServicedAtBetween(monthStart, monthEnd),
                maintenance.countServicedVehicles(), byType);
        return new DashboardResponse(vehicles.count(), vehicles.countByStatus(VehicleStatus.ACTIVE),
                vehicles.countByStatus(VehicleStatus.MAINTENANCE),
                vehicles.countByStatus(VehicleStatus.INACTIVE), drivers.count(), drivers.countByAssignedVehicleIsNotNull(),
                maintenance.count(), documents.countByExpiresAtBefore(today),
                documents.countByExpiresAtBetween(today, today.plusDays(30)), summary);
    }
}
