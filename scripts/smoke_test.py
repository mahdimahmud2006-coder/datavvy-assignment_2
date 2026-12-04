#!/usr/bin/env python3
"""Live MySQL-backed REST checks. Creates unique records and removes them.
Run against a local test instance: python3 scripts/smoke_test.py --url http://localhost:9001/api
"""
import argparse
from datetime import date, timedelta
from decimal import Decimal
import json
import uuid
from urllib import request, error, parse


def run(base, advanced=True):
    checks = 0
    vehicles, drivers = [], []
    token = 'CHECK-' + uuid.uuid4().hex[:12].upper()

    def check(condition, message):
        nonlocal checks
        assert condition, message
        checks += 1

    def api(method, path, data=None, expected=200, headers=None, raw=False):
        payload = data if isinstance(data, bytes) else None if data is None else json.dumps(data).encode()
        hdr = {'Accept': 'application/json'}
        if payload is not None and not isinstance(data, bytes):
            hdr['Content-Type'] = 'application/json'
        hdr.update(headers or {})
        req = request.Request(base + path, data=payload, headers=hdr, method=method)
        try:
            res = request.urlopen(req, timeout=20)
        except error.HTTPError as exc:
            res = exc
        with res:
            body = res.read()
            check(res.code == expected, f'{method} {path}: expected {expected}, got {res.code}: {body[:800]!r}')
            return body if raw else json.loads(body) if body else None

    def query(**params):
        return api('GET', '/vehicles?' + parse.urlencode(params))

    def new_vehicle(suffix, status):
        body = dict(vehicleNumber=token + suffix, vehicleType='CAR', brand=token,
                    model='Runtime test', fuelType='PETROL', status=status, seatingCapacity=5)
        result = api('POST', '/vehicles', body, expected=201)
        vehicles.append(result['id'])
        return result

    def upload(vehicle_id, category, expiry=None, filebytes=b'%PDF-1.4\n% test document\n', mime='application/pdf'):
        boundary = 'VMS' + uuid.uuid4().hex
        fields = {'type': category}
        if expiry is not None:
            fields['expiresAt'] = expiry.isoformat()
        chunks = [f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
                  for key, value in fields.items()]
        chunks += [f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="test.pdf"\r\nContent-Type: {mime}\r\n\r\n'.encode(),
                   filebytes, f'\r\n--{boundary}--\r\n'.encode()]
        return api('POST', f'/vehicles/{vehicle_id}/documents', b''.join(chunks),
                   expected=201 if mime == 'application/pdf' and category != 'PHOTO' else 400,
                   headers={'Content-Type': f'multipart/form-data; boundary={boundary}'})

    try:
        initial = api('GET', '/dashboard') if advanced else query(page=0, size=10)
        status = 'ACTIVE' if advanced else 'AVAILABLE'
        first = new_vehicle('-A', status)
        second = new_vehicle('-B', 'INACTIVE')
        first_id, second_id = first['id'], second['id']
        check(api('GET', f'/vehicles/{first_id}')['vehicleNumber'] == first['vehicleNumber'], 'Read created vehicle')
        duplicate = dict(first, vehicleNumber='  ' + first['vehicleNumber'].lower() + '  ')
        api('POST', '/vehicles', duplicate, expected=409)
        api('PUT', f'/vehicles/{second_id}', dict(second, vehicleNumber=first['vehicleNumber']), expected=409)
        first = api('PUT', f'/vehicles/{first_id}', dict(first, color='Silver'))
        check(first['color'] == 'Silver', 'Vehicle update')
        api('POST', '/vehicles', dict(first, vehicleNumber=' '), expected=400)
        api('GET', '/vehicles/9223372036854775807', expected=404)
        api('GET', '/vehicles?page=-1', expected=400)
        page = query(page=0, size=1)
        check(len(page['content']) == 1 and page['hasNext'], 'Server-side pagination')
        check(query(page=1, size=1)['content'][0]['id'] != page['content'][0]['id'], 'Second page differs')
        check(query(page=0, size=10)['totalElements'] == initial['totalVehicles' if advanced else 'totalElements'] + 2,
              'Database-wide vehicle total')
        if advanced:
            asc = query(search=token, sortBy='vehicleNumber', direction='asc', size=1)
            desc = query(search=token, sortBy='vehicleNumber', direction='desc', size=1)
            check(asc['content'][0]['id'] == first_id and desc['content'][0]['id'] == second_id,
                  'Configurable sorting in both directions')
            check(asc['totalElements'] == 2 and asc['hasNext'], 'Filtered pagination total and next page')
            check(query(search=token, sortBy='vehicleNumber', direction='asc', size=1, page=1)['content'][0]['id'] == second_id,
                  'Stable sort across pages')
            check(query(search=token, status='ACTIVE')['totalElements'] == 1, 'Active status filter')
            for params in [{'sortBy': 'unknown'}, {'direction': 'sideways'}, {'size': 101}, {'status': 'AVAILABLE'}]:
                api('GET', '/vehicles?' + parse.urlencode(params), expected=400)
            api('POST', '/vehicles', dict(first, vehicleNumber=token + '-INVALID', status='IN_USE'), expected=400)
            first = api('PUT', f'/vehicles/{first_id}', dict(first, status='MAINTENANCE'))
            check(query(search=token, status='MAINTENANCE')['totalElements'] == 1, 'Maintenance status update')
            first = api('PUT', f'/vehicles/{first_id}', dict(first, status='ACTIVE'))
            for suffix in ('A', 'B'):
                d = api('POST', '/drivers', dict(name=token + suffix, phone='01700000000',
                        licenseNumber=token + '-LIC-' + suffix, licenseExpiresAt='2030-12-31'), expected=201)
                drivers.append(d['id'])
            driver_id, other_driver_id = drivers
            api('POST', '/drivers', dict(name='Duplicate', phone='01700000000',
                licenseNumber=token + '-LIC-A'), expected=409)
            check(any(d['id'] == driver_id for d in api('GET', '/drivers')), 'Driver list')
            api('PUT', f'/drivers/{driver_id}/assign/{first_id}')
            check(api('GET', f'/vehicles/{first_id}')['driverName'] == token + 'A', 'Driver assignment sync')
            updated_driver = dict(name=token + ' Updated', phone='01800000000', licenseNumber=token + '-LIC-A')
            api('PUT', f'/drivers/{driver_id}', updated_driver)
            check(api('GET', f'/vehicles/{first_id}')['driverPhone'] == '01800000000', 'Editing assigned driver syncs vehicle')
            check(query(search=token + ' Updated')['totalElements'] == 1, 'Search by driver name')
            api('PUT', f'/drivers/{driver_id}/assign/{second_id}')
            check(api('GET', f'/vehicles/{first_id}')['driverName'] is None, 'Driver transfer clears old vehicle')
            api('PUT', f'/drivers/{other_driver_id}/assign/{second_id}')
            roster = {d['id']: d for d in api('GET', '/drivers')}
            check(roster[driver_id]['assignedVehicleId'] is None and roster[other_driver_id]['assignedVehicleId'] == second_id,
                  'Only one driver per vehicle')
            api('PUT', f'/drivers/{other_driver_id}/unassign')
            check(api('GET', f'/vehicles/{second_id}')['driverName'] is None, 'Unassignment sync')

            today = date.today()
            service = dict(servicedAt=today.isoformat(), description='Oil and filter change', provider='Test Garage',
                           cost=500.50, odometerKm=10000, maintenanceType='OIL_CHANGE', notes='  Recheck next service  ')
            record = api('POST', f'/vehicles/{first_id}/maintenance', service, expected=201)
            check(record['maintenanceType'] == 'OIL_CHANGE' and record['notes'] == 'Recheck next service', 'Maintenance type and notes persisted')
            service.update(cost=650.75, maintenanceType='REPAIR', notes='Final inspection passed')
            updated = api('PUT', f'/maintenance/{record["id"]}', service)
            check(updated['maintenanceType'] == 'REPAIR' and updated['notes'] == service['notes'], 'Maintenance edit')
            history = api('GET', f'/vehicles/{first_id}/maintenance')
            check(len(history) == 1 and history[0]['id'] == record['id'], 'Vehicle maintenance history')
            api('POST', f'/vehicles/{first_id}/maintenance', dict(service, cost=-1), expected=400)
            api('POST', f'/vehicles/{first_id}/maintenance', dict(service, maintenanceType=None), expected=400)
            stats = api('GET', '/dashboard')
            summary, old = stats['maintenanceSummary'], initial['maintenanceSummary']
            check(Decimal(str(summary['totalCost'])) == Decimal(str(old['totalCost'])) + Decimal('650.75'), 'Dashboard maintenance cost')
            check(summary['currentMonthRecords'] == old['currentMonthRecords'] + 1, 'Current-month service count')
            check(Decimal(str(summary['currentMonthCost'])) == Decimal(str(old['currentMonthCost'])) + Decimal('650.75'), 'Current-month service cost')
            check(summary['servicedVehicles'] == old['servicedVehicles'] + 1, 'Distinct vehicles serviced')
            check(summary['recordsByType']['REPAIR'] == old['recordsByType']['REPAIR'] + 1, 'Summary by maintenance type')
            check(stats['active'] == initial['active'] + 1 and stats['inactive'] == initial['inactive'] + 1, 'Dashboard status counts')

            docs = [upload(first_id, 'REGISTRATION', today - timedelta(days=1)),
                    upload(first_id, 'INSURANCE', today),
                    upload(first_id, 'TAX_TOKEN', today + timedelta(days=30)),
                    upload(first_id, 'FITNESS_CERTIFICATE', today + timedelta(days=31))]
            check([d['type'] for d in docs] == ['REGISTRATION', 'INSURANCE', 'TAX_TOKEN', 'FITNESS_CERTIFICATE'], 'All required document categories')
            check(len(api('GET', f'/vehicles/{first_id}/documents')) == 4, 'Document list')
            content = api('GET', f'/documents/{docs[2]["id"]}/download', raw=True)
            check(content == b'%PDF-1.4\n% test document\n', 'Stored document download bytes')
            check(query(search=token, expiry='EXPIRED')['totalElements'] == 1, 'Expired document filter')
            check(query(search=token, expiry='EXPIRING_SOON')['totalElements'] == 1, 'Expiring document filter includes boundary')
            stats = api('GET', '/dashboard')
            check(stats['expiredDocuments'] == initial['expiredDocuments'] + 1, 'Expired document count')
            check(stats['expiringSoonDocuments'] == initial['expiringSoonDocuments'] + 2, 'Expiring count includes today and day 30 only')
            upload(first_id, 'OTHER', filebytes=b'bad', mime='text/plain')
            upload(first_id, 'PHOTO')
            api('DELETE', f'/documents/{docs[0]["id"]}', expected=204)
            api('GET', f'/documents/{docs[0]["id"]}/download', expected=404)
            api('DELETE', f'/maintenance/{record["id"]}', expected=204)
            check(api('GET', f'/vehicles/{first_id}/maintenance') == [], 'Maintenance deletion')
            # Leave a linked driver, service and documents to verify parent deletion cleanup.
            record = api('POST', f'/vehicles/{first_id}/maintenance', service, expected=201)
            api('PUT', f'/drivers/{driver_id}/assign/{first_id}')
            api('DELETE', f'/vehicles/{first_id}', expected=204)
            vehicles.remove(first_id)
            check(next(d for d in api('GET', '/drivers') if d['id'] == driver_id)['assignedVehicleId'] is None,
                  'Deleting vehicle unassigns driver')
            api('GET', f'/documents/{docs[1]["id"]}/download', expected=404)
            api('PUT', f'/maintenance/{record["id"]}', service, expected=404)
        else:
            api('DELETE', f'/vehicles/{first_id}', expected=204)
            vehicles.remove(first_id)
        api('GET', f'/vehicles/{first_id}', expected=404)
        print(f'PASS: {checks} live API checks for Assignment {2 if advanced else 1}')
    finally:
        for driver_id in drivers:
            api('DELETE', f'/drivers/{driver_id}', expected=204)
        for vehicle_id in vehicles:
            api('DELETE', f'/vehicles/{vehicle_id}', expected=204)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--url', default='http://localhost:9001/api')
    parser.add_argument('--assignment', type=int, choices=(1, 2), default=2)
    args = parser.parse_args()
    run(args.url.rstrip('/'), advanced=args.assignment == 2)
