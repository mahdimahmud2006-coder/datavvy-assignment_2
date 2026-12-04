package com.example.stark_group_vms.repository;

import com.example.stark_group_vms.entity.MaintenanceRecord;
import com.example.stark_group_vms.enums.MaintenanceType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public interface MaintenanceRepository extends JpaRepository<MaintenanceRecord, Long> {
    List<MaintenanceRecord> findByVehicleIdOrderByServicedAtDesc(Long vehicleId);
    void deleteByVehicleId(Long vehicleId);
    long countByMaintenanceType(MaintenanceType type);
    long countByServicedAtBetween(LocalDate start, LocalDate end);
    @Query("select count(distinct m.vehicle.id) from MaintenanceRecord m")
    long countServicedVehicles();
    @Query("select coalesce(sum(m.cost), 0) from MaintenanceRecord m")
    BigDecimal totalCost();
    @Query("select coalesce(sum(m.cost), 0) from MaintenanceRecord m where m.servicedAt between :start and :end")
    BigDecimal costBetween(@Param("start") LocalDate start, @Param("end") LocalDate end);
}
