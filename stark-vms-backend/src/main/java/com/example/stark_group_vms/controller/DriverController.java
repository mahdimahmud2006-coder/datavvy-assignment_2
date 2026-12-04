package com.example.stark_group_vms.controller;

import com.example.stark_group_vms.dto.*;
import com.example.stark_group_vms.service.DriverService;
import jakarta.validation.Valid;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController @CrossOrigin(origins = "*") @RequestMapping("/api/drivers")
public class DriverController {
    private final DriverService service;
    public DriverController(DriverService service) { this.service = service; }
    @GetMapping public List<DriverResponse> list() { return service.list(); }
    @PostMapping public ResponseEntity<DriverResponse> create(@Valid @RequestBody DriverRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.create(req));
    }
    @PutMapping("/{id}") public DriverResponse update(@PathVariable Long id, @Valid @RequestBody DriverRequest req) {
        return service.update(id, req);
    }
    @PutMapping("/{id}/assign/{vehicleId}") public DriverResponse assign(@PathVariable Long id, @PathVariable Long vehicleId) {
        return service.assign(id, vehicleId);
    }
    @PutMapping("/{id}/unassign") public DriverResponse unassign(@PathVariable Long id) { return service.unassign(id); }
    @DeleteMapping("/{id}") public ResponseEntity<Void> delete(@PathVariable Long id) {
        service.delete(id); return ResponseEntity.noContent().build();
    }
}
