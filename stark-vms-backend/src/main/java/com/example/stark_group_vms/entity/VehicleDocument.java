package com.example.stark_group_vms.entity;

import com.example.stark_group_vms.enums.DocumentType;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Getter @Setter @NoArgsConstructor @Entity
@Table(name = "vehicle_documents")
public class VehicleDocument {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "vehicle_id", nullable = false)
    private Vehicle vehicle;
    @Enumerated(EnumType.STRING) @Column(nullable = false)
    private DocumentType type;
    @Column(nullable = false)
    private String fileName;
    @Column(nullable = false)
    private String contentType;
    @Column(nullable = false, unique = true)
    private String storedName;
    private LocalDate expiresAt;
    @CreationTimestamp
    private LocalDateTime uploadedAt;
}
