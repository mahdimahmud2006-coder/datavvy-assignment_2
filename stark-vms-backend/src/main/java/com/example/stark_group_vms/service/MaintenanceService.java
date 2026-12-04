package com.example.stark_group_vms.service;

import com.example.stark_group_vms.dto.*;
import com.example.stark_group_vms.entity.*;
import com.example.stark_group_vms.exception.ResourceNotFoundException;
import com.example.stark_group_vms.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class MaintenanceService {
    private final MaintenanceRepository records;
    private final VehicleRepository vehicles;
    public MaintenanceService(MaintenanceRepository records, VehicleRepository vehicles) {
        this.records = records; this.vehicles = vehicles;
    }
    @Transactional(readOnly = true)
    public List<MaintenanceResponse> list(Long vehicleId) {
        vehicle(vehicleId);
        return records.findByVehicleIdOrderByServicedAtDesc(vehicleId).stream().map(MaintenanceResponse::from).toList();
    }
    @Transactional
    public MaintenanceResponse create(Long vehicleId, MaintenanceRequest req) {
        MaintenanceRecord r = new MaintenanceRecord();
        r.setVehicle(vehicle(vehicleId)); apply(r, req);
        return MaintenanceResponse.from(records.save(r));
    }
    @Transactional
    public MaintenanceResponse update(Long recordId, MaintenanceRequest req) {
        MaintenanceRecord r = record(recordId); apply(r, req);
        return MaintenanceResponse.from(records.save(r));
    }
    @Transactional
    public void delete(Long id) { records.delete(record(id)); }
    private void apply(MaintenanceRecord r, MaintenanceRequest req) {
        r.setServicedAt(req.servicedAt()); r.setDescription(req.description().trim());
        r.setProvider(req.provider()); r.setCost(req.cost()); r.setOdometerKm(req.odometerKm());
        r.setMaintenanceType(req.maintenanceType());
        r.setNotes(req.notes() == null ? null : req.notes().trim());
    }
    private Vehicle vehicle(Long id) {
        return vehicles.findById(id).orElseThrow(() -> new ResourceNotFoundException("Vehicle not found: " + id));
    }
    private MaintenanceRecord record(Long id) {
        return records.findById(id).orElseThrow(() -> new ResourceNotFoundException("Maintenance record not found: " + id));
    }
}
