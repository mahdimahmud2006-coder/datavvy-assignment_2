package com.example.stark_group_vms.controller;

import com.example.stark_group_vms.dto.*;
import com.example.stark_group_vms.service.MaintenanceService;
import jakarta.validation.Valid;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController @CrossOrigin(origins = "*")
public class MaintenanceController {
    private final MaintenanceService service;
    public MaintenanceController(MaintenanceService service) { this.service = service; }
    @GetMapping("/api/vehicles/{vehicleId}/maintenance")
    public List<MaintenanceResponse> list(@PathVariable Long vehicleId) { return service.list(vehicleId); }
    @PostMapping("/api/vehicles/{vehicleId}/maintenance")
    public ResponseEntity<MaintenanceResponse> create(@PathVariable Long vehicleId, @Valid @RequestBody MaintenanceRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(vehicleId, req));
    }
    @PutMapping("/api/maintenance/{id}")
    public MaintenanceResponse update(@PathVariable Long id, @Valid @RequestBody MaintenanceRequest req) {
        return service.update(id, req);
    }
    @DeleteMapping("/api/maintenance/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) { service.delete(id); return ResponseEntity.noContent().build(); }
}
