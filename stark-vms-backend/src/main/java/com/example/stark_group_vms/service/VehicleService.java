package com.example.stark_group_vms.service;

import com.example.stark_group_vms.dto.VehicleResponse;
import com.example.stark_group_vms.entity.Vehicle;
import com.example.stark_group_vms.enums.VehicleStatus;
import com.example.stark_group_vms.enums.ExpiryFilter;
import com.example.stark_group_vms.entity.VehicleDocument;
import com.example.stark_group_vms.repository.DriverRepository;
import com.example.stark_group_vms.repository.MaintenanceRepository;
import org.springframework.data.jpa.domain.Specification;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Subquery;
import jakarta.persistence.criteria.Root;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.io.IOException;
import com.example.stark_group_vms.exception.DuplicateResourceException;
import com.example.stark_group_vms.exception.ResourceNotFoundException;
import com.example.stark_group_vms.repository.VehicleRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class VehicleService {

    private final VehicleRepository vehicleRepository;

    private final DriverRepository drivers;
    private final MaintenanceRepository maintenance;
    private final DocumentService documents;

    public VehicleService(VehicleRepository vehicleRepository, DriverRepository drivers,
                          MaintenanceRepository maintenance, DocumentService documents) {
        this.vehicleRepository = vehicleRepository;
        this.drivers = drivers; this.maintenance = maintenance; this.documents = documents;
    }

    @Transactional(readOnly = true)
    public Page<VehicleResponse> getVehicles(int page, int size) {
        if (page < 0) {
            throw new IllegalArgumentException("Page index must not be less than zero");
        }
        if (size < 1) {
            throw new IllegalArgumentException("Page size must not be less than one");
        }
        return getVehicles(page, size, null, null, null);
    }

    @Transactional(readOnly = true)
    public Page<VehicleResponse> getVehicles(int page, int size, String search, VehicleStatus status, ExpiryFilter expiry) {
        return getVehicles(page, size, search, status, expiry, "id", "desc");
    }

    @Transactional(readOnly = true)
    public Page<VehicleResponse> getVehicles(int page, int size, String search, VehicleStatus status,
                                             ExpiryFilter expiry, String sortBy, String direction) {
        if (page < 0 || size < 1 || size > 100) throw new IllegalArgumentException("Page must be >= 0 and size must be 1..100");
        Set<String> sortable = Set.of("id", "vehicleNumber", "brand", "model", "manufacturingYear", "status", "createdAt", "driverName");
        if (!sortable.contains(sortBy)) throw new IllegalArgumentException("Unsupported sort field");
        Sort.Direction order = Sort.Direction.fromString(direction);
        Sort sort = Sort.by(order, sortBy);
        if (!sortBy.equals("id")) sort = sort.and(Sort.by(order, "id"));
        Pageable pageable = PageRequest.of(page, size, sort);
        Specification<Vehicle> filters = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (search != null && !search.isBlank()) {
                String like = "%" + search.trim().toLowerCase() + "%";
                predicates.add(cb.or(cb.like(cb.lower(root.get("vehicleNumber")), like),
                        cb.like(cb.lower(root.get("brand")), like),
                        cb.like(cb.lower(root.get("model")), like),
                        cb.like(cb.lower(root.get("driverName")), like)));
            }
            if (status != null) predicates.add(cb.equal(root.get("status"), status));
            if (expiry != null) {
                LocalDate today = LocalDate.now();
                Subquery<Long> sub = query.subquery(Long.class);
                Root<VehicleDocument> doc = sub.from(VehicleDocument.class);
                Predicate range = expiry == ExpiryFilter.EXPIRED
                        ? cb.lessThan(doc.get("expiresAt"), today)
                        : cb.between(doc.get("expiresAt"), today, today.plusDays(30));
                sub.select(doc.get("id")).where(cb.equal(doc.get("vehicle"), root), range);
                predicates.add(cb.exists(sub));
            }
            return cb.and(predicates.toArray(new Predicate[0]));
        };
        return vehicleRepository.findAll(filters, pageable).map(VehicleResponse::from);
    }

    @Transactional(readOnly = true)
    public VehicleResponse getVehicleById(Long id) {
        Vehicle vehicle = findEntityById(id);
        return VehicleResponse.from(vehicle);
    }

    @Transactional
    public VehicleResponse createVehicle(Vehicle vehicle) {
        String normalizedNumber = vehicle.getVehicleNumber().trim();
        if (vehicleRepository.existsByVehicleNumberIgnoreCase(normalizedNumber)) {
            throw new DuplicateResourceException("Vehicle with number '" + normalizedNumber + "' already exists");
        }
        vehicle.setId(null);
        vehicle.setVehicleNumber(normalizedNumber);
        if (vehicle.getStatus() == null) {
            vehicle.setStatus(VehicleStatus.ACTIVE);
        }
        Vehicle saved = vehicleRepository.save(vehicle);
        return VehicleResponse.from(saved);
    }

    @Transactional
    public VehicleResponse updateVehicle(Long id, Vehicle updatedDetails) {
        Vehicle existing = findEntityById(id);

        String normalizedNumber = updatedDetails.getVehicleNumber().trim();
        if (vehicleRepository.existsByVehicleNumberIgnoreCaseAndIdNot(normalizedNumber, id)) {
            throw new DuplicateResourceException("Vehicle with number '" + normalizedNumber + "' already exists");
        }

        existing.setVehicleNumber(normalizedNumber);
        existing.setVehicleType(updatedDetails.getVehicleType());
        existing.setBrand(updatedDetails.getBrand());
        existing.setModel(updatedDetails.getModel());
        existing.setManufacturingYear(updatedDetails.getManufacturingYear());
        existing.setColor(updatedDetails.getColor());
        existing.setFuelType(updatedDetails.getFuelType());
        existing.setSeatingCapacity(updatedDetails.getSeatingCapacity());
        var linkedDrivers = drivers.findByAssignedVehicleId(id);
        if (linkedDrivers.isEmpty()) {
            existing.setDriverName(updatedDetails.getDriverName());
            existing.setDriverPhone(updatedDetails.getDriverPhone());
        } else {
            existing.setDriverName(linkedDrivers.getFirst().getName());
            existing.setDriverPhone(linkedDrivers.getFirst().getPhone());
        }
        if (updatedDetails.getStatus() != null) {
            existing.setStatus(updatedDetails.getStatus());
        }

        Vehicle saved = vehicleRepository.save(existing);
        return VehicleResponse.from(saved);
    }

    @Transactional
    public void deleteVehicle(Long id) {
        Vehicle existing = findEntityById(id);
        for (var driver : drivers.findByAssignedVehicleId(id)) {
            driver.setAssignedVehicle(null);
            drivers.save(driver);
        }
        maintenance.deleteByVehicleId(id);
        try { documents.removeAllFiles(id); }
        catch (IOException ex) { throw new IllegalStateException("Unable to clean up vehicle documents", ex); }
        vehicleRepository.delete(existing);
    }

    private Vehicle findEntityById(Long id) {
        return vehicleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + id));
    }
}
