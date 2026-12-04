#!/usr/bin/env python3
"""Prepare a probe, restart the backend yourself, then verify database persistence.
Example: python3 scripts/persistence_test.py prepare --state /tmp/vms-probe.json
         [restart Spring Boot with the same database and upload directory]
         python3 scripts/persistence_test.py verify --state /tmp/vms-probe.json
"""
import argparse
import json
from pathlib import Path
import uuid
from urllib import request
from datetime import date

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('phase', choices=['prepare', 'verify'])
parser.add_argument('--url', default='http://localhost:9001/api')
parser.add_argument('--state', required=True, type=Path)
parser.add_argument('--assignment', type=int, choices=[1, 2], default=2)
args = parser.parse_args()
base = args.url.rstrip('/')


def api(method, path, data=None, headers=None, binary=False):
    body = data if isinstance(data, bytes) else None if data is None else json.dumps(data).encode()
    hdr = {'Content-Type': 'application/json'}
    hdr.update(headers or {})
    with request.urlopen(request.Request(base + path, data=body, headers=hdr, method=method), timeout=20) as res:
        raw = res.read()
        return raw if binary else json.loads(raw) if raw else None


if args.phase == 'prepare':
    if args.state.exists():
        raise SystemExit('State file already exists; verify or clean up that probe first.')
    token = 'PERSIST-' + uuid.uuid4().hex[:12].upper()
    vehicle = api('POST', '/vehicles', dict(vehicleNumber=token, vehicleType='CAR', brand='Persistence',
        model='Restart probe', fuelType='PETROL', status='ACTIVE' if args.assignment == 2 else 'AVAILABLE'))
    state = {'vehicle': vehicle, 'assignment': args.assignment}
    args.state.write_text(json.dumps(state))
    if args.assignment == 2:
        driver = api('POST', '/drivers', dict(name=token, phone='01700000000', licenseNumber=token))
        state['driverId'] = driver['id']
        args.state.write_text(json.dumps(state))
        api('PUT', f'/drivers/{driver["id"]}/assign/{vehicle["id"]}')
        service = api('POST', f'/vehicles/{vehicle["id"]}/maintenance', dict(servicedAt=date.today().isoformat(),
            description='Restart service', maintenanceType='INSPECTION', notes='Must survive restart', cost=88.50))
        state['maintenanceId'] = service['id']
        boundary = 'PERSIST_BOUNDARY'
        multipart = (f'--{boundary}\r\nContent-Disposition: form-data; name="type"\r\n\r\nFITNESS_CERTIFICATE\r\n'
            f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="persist.pdf"\r\n'
            f'Content-Type: application/pdf\r\n\r\n%PDF-1.4\n% persistence probe\n\r\n--{boundary}--\r\n').encode()
        doc = api('POST', f'/vehicles/{vehicle["id"]}/documents', multipart,
                  {'Content-Type': f'multipart/form-data; boundary={boundary}'})
        state['documentId'] = doc['id']
    args.state.write_text(json.dumps(state))
    print(f'PREPARED: Assignment {args.assignment}; restart backend using the same MySQL database and upload directory.')
else:
    state = json.loads(args.state.read_text())
    vehicle = state['vehicle']
    loaded = api('GET', f'/vehicles/{vehicle["id"]}')
    assert loaded['vehicleNumber'] == vehicle['vehicleNumber']
    if state['assignment'] == 2:
        assert loaded['driverName'] == vehicle['vehicleNumber']
        driver = next(d for d in api('GET', '/drivers') if d['id'] == state['driverId'])
        assert driver['assignedVehicleId'] == vehicle['id']
        service = next(m for m in api('GET', f'/vehicles/{vehicle["id"]}/maintenance') if m['id'] == state['maintenanceId'])
        assert service['notes'] == 'Must survive restart' and service['cost'] == 88.5
        doc = next(d for d in api('GET', f'/vehicles/{vehicle["id"]}/documents') if d['id'] == state['documentId'])
        assert doc['type'] == 'FITNESS_CERTIFICATE'
        assert api('GET', f'/documents/{doc["id"]}/download', binary=True) == b'%PDF-1.4\n% persistence probe\n'
        api('DELETE', f'/drivers/{state["driverId"]}')
    api('DELETE', f'/vehicles/{vehicle["id"]}')
    args.state.unlink()
    print(f'PASS: Assignment {state["assignment"]} data persisted across backend restart; probe records cleaned up.')
