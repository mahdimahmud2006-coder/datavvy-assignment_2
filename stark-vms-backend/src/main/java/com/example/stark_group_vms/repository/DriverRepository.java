package com.example.stark_group_vms.repository;

import com.example.stark_group_vms.entity.Driver;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface DriverRepository extends JpaRepository<Driver, Long> {
    boolean existsByLicenseNumberIgnoreCase(String number);
    boolean existsByLicenseNumberIgnoreCaseAndIdNot(String number, Long id);
    List<Driver> findAllByOrderByNameAsc();
    long countByAssignedVehicleIsNotNull();
    List<Driver> findByAssignedVehicleId(Long vehicleId);
}
