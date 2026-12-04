package com.example.stark_group_vms.repository;

import com.example.stark_group_vms.entity.VehicleDocument;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;

public interface VehicleDocumentRepository extends JpaRepository<VehicleDocument, Long> {
    List<VehicleDocument> findByVehicleIdOrderByUploadedAtDesc(Long vehicleId);
    long countByExpiresAtBefore(LocalDate today);
    long countByExpiresAtBetween(LocalDate start, LocalDate end);
}
