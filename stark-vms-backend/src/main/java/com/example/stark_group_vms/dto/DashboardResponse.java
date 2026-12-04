package com.example.stark_group_vms.dto;

public record DashboardResponse(long totalVehicles, long active, long maintenance,
                                long inactive, long totalDrivers, long assignedDrivers,
                                long totalMaintenanceRecords, long expiredDocuments, long expiringSoonDocuments,
                                MaintenanceSummary maintenanceSummary) {}
