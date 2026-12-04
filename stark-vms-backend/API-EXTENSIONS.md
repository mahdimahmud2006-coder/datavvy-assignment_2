# Stark VMS — Assignment 2 API Extensions

**Base:** `http://localhost:9001/api`. Original vehicle CRUD is documented in [`API.md`](API.md).

## Fleet search and filters

`GET /vehicles?page=0&size=10&search=toyota&status=ACTIVE&expiry=EXPIRING_SOON&sortBy=vehicleNumber&direction=asc`

All filters are optional and combinable; `size` can be 1–100. `status` is one of `ACTIVE`, `INACTIVE`, `MAINTENANCE`. `expiry` is `EXPIRED` or `EXPIRING_SOON`, based on any document's `expiresAt` date. `EXPIRING_SOON` includes today through the next 30 days; `EXPIRED` is strictly before today. Result shape remains `{content, hasNext, totalElements}`.

`sortBy` accepts `id` (default), `vehicleNumber`, `brand`, `model`, `manufacturingYear`, `status`, `createdAt`, or `driverName`. `direction` accepts `asc` or `desc` (default). A vehicle ID tie-breaker keeps pagination stable when values are equal. Invalid sort fields/directions return HTTP 400.

## Driver roster

| Method | Endpoint | Description |
|---|---|---|
| GET | `/drivers` | List all drivers |
| POST | `/drivers` | Create driver |
| PUT | `/drivers/{id}` | Edit driver |
| PUT | `/drivers/{id}/assign/{vehicleId}` | Assign/transfer driver to a vehicle |
| PUT | `/drivers/{id}/unassign` | Unassign driver |
| DELETE | `/drivers/{id}` | Delete a driver |

Create/edit body:

```json
{"name":"Rahim","phone":"01710000000","licenseNumber":"D123456","licenseExpiresAt":"2027-01-01"}
```

`name`, `phone`, `licenseNumber` are required. License number is unique. An assigned driver is reflected in the vehicle's original `driverName` and `driverPhone` fields, keeping Assignment 1 compatible. A vehicle can have at most one roster driver. Existing seed data's driver text fields do not automatically create driver roster entries.

## Maintenance history

| Method | Endpoint | Description |
|---|---|---|
| GET | `/vehicles/{vehicleId}/maintenance` | Get vehicle's history, newest first |
| POST | `/vehicles/{vehicleId}/maintenance` | Add a service record |
| PUT | `/maintenance/{id}` | Edit a record |
| DELETE | `/maintenance/{id}` | Delete a record |

Example body:

```json
{"servicedAt":"2026-11-01","description":"Oil change and tire inspection","provider":"City Garage","cost":3500.00,"odometerKm":48000,"maintenanceType":"OIL_CHANGE","notes":"Replace filter at next service"}
```

`servicedAt`, `description` and `maintenanceType` are required. Type is `ROUTINE_SERVICE`, `OIL_CHANGE`, `REPAIR`, `TIRE_SERVICE`, `INSPECTION` or `OTHER`. Notes are optional (maximum 2000 characters); description is limited to 1200 characters. Cost must be nonnegative with at most two decimal places; odometer must be a nonnegative whole number. History is returned newest first.

## Documents and expiry

| Method | Endpoint | Description |
|---|---|---|
| GET | `/vehicles/{vehicleId}/documents` | List metadata for a vehicle |
| POST | `/vehicles/{vehicleId}/documents` | Upload multipart form |
| GET | `/documents/{id}/download` | Download file as attachment |
| DELETE | `/documents/{id}` | Delete file and metadata |

Multipart fields: `file` (PDF, PNG or JPEG; ≤10MB), `type` (`REGISTRATION`, `INSURANCE`, `TAX_TOKEN`, `FITNESS_CERTIFICATE`, `LICENSE`, `PHOTO`, `OTHER`), optional ISO `expiresAt` (`YYYY-MM-DD`). Files are stored with generated UUID names in `VMS_UPLOAD_DIR` / `vms-uploads`, not their untrusted original filename. Expiration status is derived at request time; it is not a fixed stored badge. Document media are intended for demo use; production use requires access controls and file-content validation.

## Dashboard

`GET /dashboard` returns:

```json
{
  "totalVehicles":20,
  "active":15,
  "maintenance":3,
  "inactive":2,
  "totalDrivers":1,
  "assignedDrivers":1,
  "totalMaintenanceRecords":2,
  "expiredDocuments":1,
  "expiringSoonDocuments":3,
  "maintenanceSummary": {
    "totalCost": 5500.00,
    "currentMonthCost": 3500.00,
    "currentMonthRecords": 1,
    "servicedVehicles": 2,
    "recordsByType": {
      "ROUTINE_SERVICE": 1,
      "OIL_CHANGE": 1,
      "REPAIR": 0,
      "TIRE_SERVICE": 0,
      "INSPECTION": 0,
      "OTHER": 0
    }
  }
}
```

Counts are live from MySQL. `expiredDocuments` and `expiringSoonDocuments` count **documents**, not distinct vehicles. Costs are in BDT. Monthly summaries use the backend calendar month and service dates. Records with no cost contribute zero. `servicedVehicles` counts distinct vehicles with at least one service record. The values above are illustrative only.

## Errors

`400`: invalid request, `404`: missing resource, `409`: duplicate vehicle number/license, `500`: file storage error. Error payload includes `timestamp`, `status`, `error`, `message` and, where available, a field `errors` map.
