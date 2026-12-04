package com.example.stark_group_vms.entity;

import com.example.stark_group_vms.enums.MaintenanceType;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import java.math.BigDecimal;
import java.time.LocalDate;

@Getter @Setter @NoArgsConstructor @Entity
@Table(name = "maintenance_records")
public class MaintenanceRecord {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "vehicle_id", nullable = false)
    private Vehicle vehicle;
    @Column(nullable = false)
    private LocalDate servicedAt;
    @Column(nullable = false, length = 1200)
    private String description;
    @Enumerated(EnumType.STRING)
    @Column(nullable = false, columnDefinition = "varchar(40) default 'OTHER'")
    private MaintenanceType maintenanceType = MaintenanceType.OTHER;
    @Column(length = 2000)
    private String notes;
    private String provider;
    @Column(precision = 12, scale = 2)
    private BigDecimal cost;
    private Integer odometerKm;
}
