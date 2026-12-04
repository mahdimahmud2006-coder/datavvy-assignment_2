package com.example.stark_group_vms.dto;

import com.example.stark_group_vms.enums.MaintenanceType;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.LocalDate;

public record MaintenanceRequest(
        @NotNull LocalDate servicedAt,
        @NotBlank @Size(max = 1200) String description,
        @Size(max = 255) String provider,
        @DecimalMin("0.00") @Digits(integer = 10, fraction = 2) BigDecimal cost,
        @PositiveOrZero Integer odometerKm,
        @NotNull MaintenanceType maintenanceType,
        @Size(max = 2000) String notes
) {}
