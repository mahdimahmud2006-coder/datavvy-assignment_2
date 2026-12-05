# Assignment 2 submission — Stark VMS

Vehicle CRUD plus all ten listed Assignment 2 requirements:

1. Upload Registration, Insurance, Tax Token and Fitness Certificate documents (PDF/PNG/JPEG); license, photo and other categories are also available.
2. Track expiry with Valid, Expiring soon (today through 30 days) and Expired indicators and fleet filters.
3. Add/edit/delete maintenance records with type, service date, description, provider, cost, odometer and separate notes.
4. Review maintenance history per vehicle.
5. Use exactly `ACTIVE`, `INACTIVE` and `MAINTENANCE` vehicle statuses.
6. Search vehicle number, brand, model and assigned driver.
7. Combine server-side filters, configurable sorting in either direction and pagination.
8. Create, list, edit and delete drivers, with unique license validation.
9. Assign, transfer and unassign drivers; one driver per vehicle, with synchronized vehicle details.
10. Dashboard totals, Active/Inactive/Maintenance counts, driver assignments, expiry counts, service count, total/monthly service cost, monthly service count, vehicles serviced and records by maintenance type.

## Contents

- `stark-vms-backend/`: Java 21 / Spring Boot 4.1.2 / Gradle 9.8.2 backend and existing tests.
- `stark_vms/`: Flutter frontend, generated REST/JSON code, lockfile and tests.
- `database/setup.sql`: creates this assignment's MySQL database.
- `docker-compose.yml`: optional local MySQL server.
- `scripts/smoke_test.py`: live REST regression checks, with automatic test-data cleanup.

This folder is self-contained. The vehicle CRUD foundation is included; the separate Assignment 1 folder is not required.

## Prerequisites

Java 21, Flutter (tested with **3.50.1 / Dart 3.14.0**), Python 3 and MySQL 8+. Gradle and Flutter dependency downloads need internet access. The Dart constraint is `^3.13.4`.

## Start MySQL

With an existing local MySQL server:

```bash
mysql -u root -p < database/setup.sql
```

Or, with Docker installed:

```bash
docker compose up -d db
```

The Docker example creates `stark_vms_assignment2` with development user `stark` and password `stark_dev_password`, exposed only on `127.0.0.1:3306`. Wait for the database to become healthy. Run one submission's Docker database at a time on that port; both schemas can also be created on a single existing MySQL server.

## Start the backend

From this submission folder:

```bash
cd stark-vms-backend
DB_USER=stark DB_PASSWORD=stark_dev_password bash gradlew bootRun
```

For an existing MySQL server, supply its credentials instead. The default username is `root` with an empty password. Configuration supports:

- `DB_URL` (default `jdbc:mysql://localhost:3306/stark_vms_assignment2`)
- `DB_USER` and `DB_PASSWORD`
- `VMS_UPLOAD_DIR` (default `./vms-uploads`, resolved from the backend working directory)

Hibernate creates/updates tables, and the database seeder inserts sample vehicles only when the fleet is empty. The API runs at `http://localhost:9001/api`. Run the submissions separately on port 9001, or set `PORT` and the matching frontend API URL to run both simultaneously. The submissions use separate database names to keep their status models independent.

## Start Flutter Web

In another terminal, from this submission folder:

```bash
cd stark_vms
flutter pub get
flutter run -d chrome --dart-define=VMS_API_URL=http://localhost:9001/api
```

The default API URL is already `http://localhost:9001/api`. `VMS_API_URL` is a build-time setting; rebuild if changing it. For an Android emulator, use `http://10.0.2.2:9001/api`.

## Verify and build

With MySQL running and the same database environment variables set:

```bash
# In stark-vms-backend/
DB_USER=stark DB_PASSWORD=stark_dev_password bash gradlew test bootJar

# In stark_vms/
flutter analyze --no-fatal-infos
flutter test
flutter build web --release --no-web-resources-cdn

# From this submission folder, while the API is running
python3 scripts/smoke_test.py --url http://localhost:9001/api
```

The executable backend JAR is generated in `stark-vms-backend/build/libs/`; the web release is generated in `stark_vms/build/web/`. Serve the web directory with a local HTTP server rather than opening `index.html` as a file.

`--no-fatal-infos` allows informational framework deprecation notices while retaining failures for errors and warnings. The original shadcn UI version uses Flutter's older Material imports, which remain functional in the tested SDK.

## Assignment 2 usage

Use Dashboard, Fleet, Drivers, Maintenance and Documents in the sidebar (or the menu on smaller screens). Fleet has search, status/expiry filters, a sort field selector and ascending/descending arrow. In Maintenance or Documents, click “Choose vehicle” to see available vehicles immediately. Type part of a plate, brand or model to filter automatically, or press Enter/the search icon. Select a result before adding entries.

The existing seeded `driverName`/`driverPhone` text is retained as legacy data. Add roster entries in Drivers to track assignments. Service costs are shown in BDT; blank costs contribute zero to totals. Monthly summaries use the backend's calendar month.

Use a fresh `stark_vms_assignment2` database for this version. To reuse a database from the older combined source, first back it up, convert `vehicles.status` to `VARCHAR(20)` and map `AVAILABLE`/`IN_USE` to `ACTIVE` before starting the new backend. The separate database configured here avoids modifying Assignment 1 data.

The source is an unauthenticated local assignment application. Login/roles were not part of the supplied required feature list.

## Repeat the browser and persistence checks

Optional browser regression scripts require Node.js 20+ and Playwright. Start the backend and serve the compiled web build on port 8000, then:

```bash
cd scripts
npm install
npx playwright install chromium
npm run test:browser
node browser_advanced_test.cjs

```

Set `VMS_WEB_URL` and `VMS_API_URL` when using different ports. To use an existing Chrome binary instead of downloading Chromium, set `CHROME_PATH` to its executable path.

To check database persistence, from this submission folder run:

```bash
python3 scripts/persistence_test.py prepare --state /tmp/vms-probe.json
# Stop and restart Spring Boot with the same MySQL database and upload directory.
python3 scripts/persistence_test.py verify --state /tmp/vms-probe.json
```

The verification removes the temporary probe records after confirming they survived restart.

## Separate hosted deployment

This repository is Assignment 2, including the Assignment 1 vehicle CRUD foundation. Deploy it with its own database, backend, document volume and frontend; do not reuse Assignment 1 resources.

### Railway backend and MySQL

1. Create a new Railway project with a MySQL service named `MySQL`.
2. Add this GitHub repository as a service and set its root directory to `/stark-vms-backend`. The Dockerfile builds the executable Java 21 application.
3. Set these service variables (Railway resolves the references):

```text
DB_URL=jdbc:mysql://${{MySQL.MYSQLHOST}}:${{MySQL.MYSQLPORT}}/${{MySQL.MYSQLDATABASE}}
DB_USER=${{MySQL.MYSQLUSER}}
DB_PASSWORD=${{MySQL.MYSQLPASSWORD}}
VMS_UPLOAD_DIR=/data/vms-uploads
```

4. Attach a persistent volume to the backend at `/data`. The entrypoint initializes the upload subdirectory and runs Java as UID 10001. Keep this volume attached across redeploys.
5. The container uses `Asia/Dhaka` for expiry and monthly dashboard dates, matching the assignment’s Bangladesh context. Generate a public domain. Railway provides `PORT`, which Spring Boot reads. The frontend API URL is `https://YOUR-BACKEND-DOMAIN/api`.

### Netlify frontend

Import this repository as a new Netlify project. The root `netlify.toml` selects `stark_vms` as the base directory and `build/web` as the publish directory. The build script installs the pinned Flutter SDK.

Set `VMS_API_URL` to the backend HTTPS URL ending in `/api`, then deploy. This URL is public frontend configuration, not a database password. Database credentials belong only in Railway. Rebuild the frontend whenever its API URL changes.

After deployment, run `python3 scripts/smoke_test.py --url https://YOUR-BACKEND-DOMAIN/api`. Verify document persistence with `scripts/persistence_test.py` before and after restarting the backend. Hosting trial credit can expire; keep services available for grading.
