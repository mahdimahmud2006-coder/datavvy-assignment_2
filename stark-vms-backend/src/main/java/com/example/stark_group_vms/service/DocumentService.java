package com.example.stark_group_vms.service;

import com.example.stark_group_vms.dto.DocumentResponse;
import com.example.stark_group_vms.entity.*;
import com.example.stark_group_vms.enums.DocumentType;
import com.example.stark_group_vms.exception.ResourceNotFoundException;
import com.example.stark_group_vms.repository.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.nio.file.*;
import java.time.LocalDate;
import java.util.*;

@Service
public class DocumentService {
    private static final long MAX_FILE_BYTES = 10L * 1024 * 1024;
    private static final Set<String> ALLOWED_TYPES = Set.of("application/pdf", "image/png", "image/jpeg");
    private final VehicleDocumentRepository documents;
    private final VehicleRepository vehicles;
    private final Path uploadDirectory;
    public DocumentService(VehicleDocumentRepository documents, VehicleRepository vehicles,
                           @Value("${vms.upload-dir:./vms-uploads}") String uploadDir) {
        this.documents = documents; this.vehicles = vehicles;
        this.uploadDirectory = Paths.get(uploadDir).toAbsolutePath().normalize();
    }
    @Transactional(readOnly = true)
    public List<DocumentResponse> list(Long vehicleId) {
        vehicle(vehicleId);
        return documents.findByVehicleIdOrderByUploadedAtDesc(vehicleId).stream().map(DocumentResponse::from).toList();
    }
    @Transactional
    public DocumentResponse upload(Long vehicleId, DocumentType type, LocalDate expiresAt, MultipartFile file) throws IOException {
        Vehicle v = vehicle(vehicleId);
        if (file.isEmpty() || file.getSize() > MAX_FILE_BYTES) throw new IllegalArgumentException("Choose a file smaller than 10 MB");
        String mime = Optional.ofNullable(file.getContentType()).orElse("").toLowerCase(Locale.ROOT);
        if (!ALLOWED_TYPES.contains(mime)) throw new IllegalArgumentException("Only PDF, PNG and JPEG files are allowed");
        if (type == DocumentType.PHOTO && !mime.startsWith("image/"))
            throw new IllegalArgumentException("Vehicle photos must be PNG or JPEG");
        String name = Optional.ofNullable(file.getOriginalFilename()).orElse("document");
        name = name.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1).replaceAll("[^A-Za-z0-9._-]", "_");
        if (name.isBlank()) name = "document";
        if (name.length() > 150) name = name.substring(name.length() - 150);
        String storedName = UUID.randomUUID().toString();
        Files.createDirectories(uploadDirectory);
        Path target = uploadDirectory.resolve(storedName);
        try {
            Files.copy(file.getInputStream(), target, StandardCopyOption.REPLACE_EXISTING);
            VehicleDocument document = new VehicleDocument();
            document.setVehicle(v); document.setType(type); document.setExpiresAt(expiresAt);
            document.setFileName(name); document.setContentType(mime); document.setStoredName(storedName);
            return DocumentResponse.from(documents.save(document));
        } catch (IOException | RuntimeException e) {
            Files.deleteIfExists(target); throw e;
        }
    }
    @Transactional(readOnly = true)
    public VehicleDocument document(Long id) {
        return documents.findById(id).orElseThrow(() -> new ResourceNotFoundException("Document not found: " + id));
    }
    public byte[] download(Long id) throws IOException {
        VehicleDocument d = document(id);
        Path target = uploadDirectory.resolve(d.getStoredName()).normalize();
        if (!target.startsWith(uploadDirectory) || !Files.isRegularFile(target))
            throw new ResourceNotFoundException("File not found for document: " + id);
        return Files.readAllBytes(target);
    }
    @Transactional(rollbackFor = IOException.class)
    public void delete(Long id) throws IOException {
        VehicleDocument d = document(id);
        documents.delete(d);
        documents.flush();
        Files.deleteIfExists(uploadDirectory.resolve(d.getStoredName()));
    }
    private Vehicle vehicle(Long id) {
        return vehicles.findById(id).orElseThrow(() -> new ResourceNotFoundException("Vehicle not found: " + id));
    }
    public void removeAllFiles(Long vehicleId) throws IOException {
        for (VehicleDocument d : documents.findByVehicleIdOrderByUploadedAtDesc(vehicleId)) {
            Files.deleteIfExists(uploadDirectory.resolve(d.getStoredName()));
            documents.delete(d);
        }
    }
}
