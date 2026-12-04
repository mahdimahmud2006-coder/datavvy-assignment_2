package com.example.stark_group_vms.dto;

import java.math.BigDecimal;
import java.util.Map;

public record MaintenanceSummary(BigDecimal totalCost, BigDecimal currentMonthCost,
                                 long currentMonthRecords, long servicedVehicles,
                                 Map<String, Long> recordsByType) {}
