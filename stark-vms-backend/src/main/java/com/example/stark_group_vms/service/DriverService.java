package com.example.stark_group_vms.service;

import com.example.stark_group_vms.dto.*;
import com.example.stark_group_vms.entity.*;
import com.example.stark_group_vms.exception.*;
import com.example.stark_group_vms.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class DriverService {
    private final DriverRepository drivers;
    private final VehicleRepository vehicles;
    public DriverService(DriverRepository drivers, VehicleRepository vehicles) {
        this.drivers = drivers; this.vehicles = vehicles;
    }
    @Transactional(readOnly = true)
    public List<DriverResponse> list() {
        return drivers.findAllByOrderByNameAsc().stream().map(DriverResponse::from).toList();
    }
    @Transactional
    public DriverResponse create(DriverRequest req) {
        String license = req.licenseNumber().trim();
        if (drivers.existsByLicenseNumberIgnoreCase(license)) throw new DuplicateResourceException("License number already exists");
        Driver driver = new Driver(); apply(driver, req);
        return DriverResponse.from(drivers.save(driver));
    }
    @Transactional
    public DriverResponse update(Long id, DriverRequest req) {
        Driver d = find(id);
        if (drivers.existsByLicenseNumberIgnoreCaseAndIdNot(req.licenseNumber().trim(), id))
            throw new DuplicateResourceException("License number already exists");
        apply(d, req);
        if (d.getAssignedVehicle() != null) syncVehicle(d.getAssignedVehicle(), d);
        return DriverResponse.from(drivers.save(d));
    }
    @Transactional
    public DriverResponse assign(Long driverId, Long vehicleId) {
        Driver d = find(driverId);
        Vehicle vehicle = vehicles.findById(vehicleId).orElseThrow(() -> new ResourceNotFoundException("Vehicle not found: " + vehicleId));
        for (Driver other : drivers.findByAssignedVehicleId(vehicleId)) {
            if (!other.getId().equals(driverId)) {
                other.setAssignedVehicle(null);
                drivers.saveAndFlush(other);
            }
        }
        if (d.getAssignedVehicle() != null && !d.getAssignedVehicle().getId().equals(vehicleId)) {
            clearVehicle(d.getAssignedVehicle());
        }
        d.setAssignedVehicle(vehicle); syncVehicle(vehicle, d);
        return DriverResponse.from(drivers.save(d));
    }
    @Transactional
    public DriverResponse unassign(Long driverId) {
        Driver d = find(driverId);
        if (d.getAssignedVehicle() != null) clearVehicle(d.getAssignedVehicle());
        d.setAssignedVehicle(null);
        return DriverResponse.from(drivers.save(d));
    }
    @Transactional
    public void delete(Long id) {
        Driver d = find(id);
        if (d.getAssignedVehicle() != null) clearVehicle(d.getAssignedVehicle());
        drivers.delete(d);
    }
    private Driver find(Long id) {
        return drivers.findById(id).orElseThrow(() -> new ResourceNotFoundException("Driver not found: " + id));
    }
    private void apply(Driver d, DriverRequest req) {
        d.setName(req.name().trim()); d.setPhone(req.phone().trim());
        d.setLicenseNumber(req.licenseNumber().trim()); d.setLicenseExpiresAt(req.licenseExpiresAt());
    }
    private void clearVehicle(Vehicle v) {
        v.setDriverName(null); v.setDriverPhone(null); vehicles.save(v);
    }
    private void syncVehicle(Vehicle v, Driver d) {
        v.setDriverName(d.getName()); v.setDriverPhone(d.getPhone()); vehicles.save(v);
    }
}
