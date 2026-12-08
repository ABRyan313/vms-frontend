# Vehicle Management System (VMS) — Frontend

## Authentication
<img width="429" height="512" alt="login" src="https://github.com/user-attachments/assets/54896f22-d420-4d94-8c9a-be67046aeb18" />

## Dashboard
<img width="1358" height="642" alt="dashboard" src="https://github.com/user-attachments/assets/2a441742-4ada-44e9-a852-d18303c95855" />

## All Vehicles
<img width="1365" height="643" alt="vehicles" src="https://github.com/user-attachments/assets/918cd804-8a69-44c6-b6a4-42fd84df2ac8" />

## Overview of a vehicle
<img width="859" height="598" alt="vehicle detail" src="https://github.com/user-attachments/assets/e32f5cdb-faa2-4df8-a8da-26752f6032ac" />

## Uploading Vehicle related Documents
<img width="812" height="576" alt="upload" src="https://github.com/user-attachments/assets/b2cd9ee4-8cdd-447e-b33b-2154d27481ef" />

## Overview of a vehicle's documents
<img width="846" height="595" alt="docData" src="https://github.com/user-attachments/assets/fb4c1192-bc01-4992-8de9-7afc332829fa" />

## Maintenance update and history
<img width="880" height="602" alt="maintanace" src="https://github.com/user-attachments/assets/8c40e182-95a0-4164-94fd-5730f8e8e9fd" />

## All Drivers
<img width="1365" height="641" alt="driver" src="https://github.com/user-attachments/assets/4ed6fc64-b3a8-45ad-ac31-8d7662316473" />

## Overview of a driver
<img width="595" height="564" alt="driver assign" src="https://github.com/user-attachments/assets/2cc251d3-2e4e-428b-b972-6adc1a3b916d" />

#
It is a Flutter-based frontend application for the Vehicle Management System (VMS). The application provides a centralized interface for managing vehicles, drivers, vehicle documents, maintenance records and operational dashboard information.

The frontend communicates with a Spring Boot REST API backend and uses JWT-based authentication for secured operations.

## Overview

The Vehicle Management System is designed to simplify vehicle fleet operations through a centralized management platform.

The Flutter application provides a responsive, business-oriented interface with dashboard analytics, data management screens and reusable UI components.

### Key Features

- User authentication with email and password.
- JWT-based authentication and protected API communication.
- Dashboard with backend-generated summary statistics.
- Vehicle management with CRUD operations.
- Vehicle status management.
- Server-side pagination, sorting and filtering.
- Driver management.
- Driver and vehicle assignment.
- Vehicle document management with expiry tracking.
- Vehicle maintenance management and history.

*Feature availability depends on the current implementation and backend integration progress.*

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI framework |
| Dart | Programming language |
| Dio | HTTP client and API communication |
| REST API | Frontend-backend communication |
| JWT | Authentication and authorization |
| Material Design | UI components |
| Chrome | Web development and testing |
| Git & GitHub | Version control |

## Project Architecture

The project follows a feature-oriented, layered structure to maintain separation of concerns and improve maintainability.

```text
vms-frontend/
│
├── lib/
│   │
│   ├── core/
│   │   ├── constants/
│   │   ├── theme/
│   │   └── utils/
│   │
│   ├── data/
│   │   ├── mock/
│   │   └── repositories/
│   │
│   ├── models/
│   │
│   ├── routes/
│   │
│   ├── screens/
│   │   ├── auth/
│   │   ├── dashboard/
│   │   ├── shell/
│   │   └── vehicles/
│   │
│   ├── widgets/
│   │
│   └── main.dart
│
├── test/
│
├── web/
│
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

### Directory Responsibilities

| Directory | Responsibility |
|---|---|
| `core/constants` | Application constants and API configuration |
| `core/theme` | Application theme and styling |
| `core/utils` | Shared utilities and helper functions |
| `data/mock` | Mock data used where applicable |
| `data/repositories` | Data access and backend API integration |
| `models` | Application data models |
| `routes` | Application navigation and route definitions |
| `screens` | Feature-specific application screens |
| `widgets` | Reusable UI components |
| `test` | Automated tests |

The directory structure may evolve as additional modules are implemented.

## Application Modules

### 1. Authentication

- Login using email and password.
- JWT token handling.
- Authenticated API requests.
- Protected application access.

### 2. Dashboard

Provides an overview of fleet operations using summary information retrieved from the backend.

Dashboard information includes:

- Total vehicles.
- Active, inactive and maintenance vehicles.
- Vehicle document statistics.
- Expired and expiring-soon documents.
- Maintenance statistics.
- Current-month maintenance information.

The dashboard consumes the backend summary API rather than independently calculating operational statistics from separate frontend lists.

### 3. Vehicle Management

Provides vehicle information management.

Features:

- Create vehicles.
- View vehicle listings.
- Update vehicle information.
- Delete vehicles.
- Manage vehicle status.
- Server-side pagination.
- Sorting and filtering.

Vehicle status values:

- `ACTIVE`
- `INACTIVE`
- `MAINTENANCE`

### 4. Driver Management

Designed to manage driver information and vehicle assignments.

Planned functionality:

- Create, view, update and delete drivers.
- Manage driver status.
- View driver details.
- Assign vehicles to drivers.
- View and remove vehicle assignments.

### 5. Vehicle Document Management

Designed to manage important vehicle documents and their validity.

Supported document types:

- Registration
- Tax Token
- Insurance
- Fitness Certificate
- OTHER

Planned functionality:

- Upload vehicle documents.
- Replace existing documents.
- Maintain issue dates and expiry dates.
- Display document validity status.
- Identify expired and expiring-soon documents.

### 6. Vehicle Maintenance

Designed to maintain vehicle servicing and maintenance information.

Planned functionality:

- Create maintenance records.
- View maintenance records.
- Update and delete records where supported.
- Track maintenance dates and costs.
- View vehicle maintenance history.

## Backend Integration

The Flutter frontend communicates with the Spring Boot backend through REST APIs using Dio.

### Backend Repository

The backend is maintained in a separate repository.

**Repository:** [VMS Backend](https://github.com/ABRyan313/vms-backend)

**Technology:** Java, Spring Boot, Spring Security, JWT and MySQL.

### API Configuration

Configure the backend API base URL in the frontend API configuration.

For local development:

```text
http://localhost:8080
```

For Flutter Web running in Chrome, `localhost` refers to the same development machine.

Make sure the backend application is running and accessible before testing API-dependent functionality.

### API Communication

The application uses Dio for:

- HTTP requests.
- API response handling.
- JWT authorization headers.
- Request and response processing.
- Error handling.
- Multipart file uploads where required.

### Authentication

The backend uses JWT-based authentication.

The frontend should:

1. Submit login credentials to the authentication endpoint.
2. Receive the authentication response.
3. Store and manage the JWT token using the configured authentication mechanism.
4. Attach the token to protected API requests.
5. Handle unauthorized responses appropriately.

Protected endpoints require a valid authentication token.

## Prerequisites

Before running the project, install the following:

- Flutter SDK (Stable channel).
- Dart SDK (included with Flutter).
- Git.
- Chrome browser.
- A running VMS Spring Boot backend for API integration.

Verify your development environment:

```bash
flutter --version
dart --version
flutter doctor
```

## Installation and Setup

### 1. Clone the Repository

```bash
git clone https://github.com/ABRyan313/vms-frontend.git
```

### 2. Navigate to the Project

```bash
cd vms-frontend
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Configure Backend API URL

Update the API base URL in the existing frontend configuration to point to your running backend.

Example:

```dart
static const String baseUrl = 'http://localhost:8080';
```

Use the actual configuration class and property name defined in the project.

### 5. Run the Application

For Chrome:

```bash
flutter run -d chrome
```

For other supported platforms, use the appropriate Flutter device target.

## Development Commands

| Command | Description |
|---|---|
| `flutter pub get` | Install project dependencies |
| `flutter analyze` | Analyze Dart code |
| `flutter test` | Run automated tests |
| `flutter run -d chrome` | Run application in Chrome |
| `flutter build web` | Build the web application |
| `flutter clean` | Remove generated build files |

## Application Design

The application follows a clean, professional business dashboard design.

Design principles:

- Left sidebar navigation.
- Main workspace on the right.
- Light background.
- Corporate blue primary color.
- Green for active and success states.
- Red for destructive actions and errors.
- White cards with subtle borders.
- Consistent spacing and typography.
- Reusable components and form controls.
- Responsive layouts.

The goal is to maintain a consistent user experience across all management modules.

## Version Control

The frontend and backend are maintained as separate Git repositories.

### Frontend Repository

```text
https://github.com/ABRyan313/vms-frontend
```

### Backend Repository

```text
https://github.com/ABRyan313/vms-backend
```

### Git Workflow

Pull the latest changes:

```bash
git pull origin main
```

Check modified files:

```bash
git status
```

Stage changes:

```bash
git add .
```

Commit changes:

```bash
git commit -m "feat(frontend): describe your changes"
```

Push changes:

```bash
git push origin main
```

Use separate commits for individual feature modules to maintain a clear development history.

## Project Development Status

The frontend is being developed incrementally alongside the backend.

| Module | Development status |
|---|---|
| Authentication | Implemented |
| Dashboard | Backend integration completed |
| Vehicle Management | Backend integration completed |
| Driver Management | Pending integration |
| Vehicle Documents | Pending integration |
| Vehicle Maintenance | Pending integration |
| Final Integration & Testing | Pending |

Update this section as additional modules are completed.

## Future Improvements

Potential improvements include:

- Enhanced dashboard analytics and visualizations.
- Improved responsive layouts.
- Advanced search and filtering.
- Better document preview and download experience.
- Additional automated tests.
- Production deployment configuration.

## License

This project is developed as a Vehicle Management System application.

All rights reserved unless otherwise specified.

