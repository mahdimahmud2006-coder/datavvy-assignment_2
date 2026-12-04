package com.example.stark_group_vms.controller;

import com.example.stark_group_vms.dto.DocumentResponse;
import com.example.stark_group_vms.entity.VehicleDocument;
import com.example.stark_group_vms.enums.DocumentType;
import com.example.stark_group_vms.service.DocumentService;
import org.springframework.http.*;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.time.LocalDate;
import java.util.List;

@RestController @CrossOrigin(origins = "*")
public class DocumentController {
    private final DocumentService service;
    public DocumentController(DocumentService service) { this.service = service; }
    @GetMapping("/api/vehicles/{vehicleId}/documents")
    public List<DocumentResponse> list(@PathVariable Long vehicleId) { return service.list(vehicleId); }
    @PostMapping(path = "/api/vehicles/{vehicleId}/documents", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<DocumentResponse> upload(@PathVariable Long vehicleId,
            @RequestParam DocumentType type, @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate expiresAt,
            @RequestPart("file") MultipartFile file) throws IOException {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.upload(vehicleId, type, expiresAt, file));
    }
    @GetMapping("/api/documents/{id}/download")
    public ResponseEntity<byte[]> download(@PathVariable Long id) throws IOException {
        VehicleDocument doc = service.document(id);
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(doc.getContentType()))
                .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.attachment().filename(doc.getFileName()).build().toString())
                .body(service.download(id));
    }
    @DeleteMapping("/api/documents/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) throws IOException {
        service.delete(id); return ResponseEntity.noContent().build();
    }
}
