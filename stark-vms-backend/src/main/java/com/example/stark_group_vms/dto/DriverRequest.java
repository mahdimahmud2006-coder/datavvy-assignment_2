package com.example.stark_group_vms.dto;

import jakarta.validation.constraints.NotBlank;
import java.time.LocalDate;

public record DriverRequest(
        @NotBlank String name,
        @NotBlank String phone,
        @NotBlank String licenseNumber,
        LocalDate licenseExpiresAt
) {}
