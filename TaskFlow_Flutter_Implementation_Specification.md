# TaskFlow — Flutter Application Implementation Specification

**Version:** 2.0  
**Last updated:** 30 November 2026  
**Purpose:** This document is the implementation contract for building the TaskFlow Flutter application against a Node.js + Express + MongoDB REST API. It defines the product scope, database relationships, API contracts, Flutter models, navigation, screen-by-screen data requirements, and user workflows.

> Build the Flutter client from this document. The backend is the source of truth for validation, permissions, task counts, and analytics. Do not hardcode server-owned data or infer permissions only from UI state.

---

## 1. Product overview

TaskFlow is a collaborative project and task management application. Users can create projects, add team members, create and assign tasks, track task progress, discuss work through comments, receive notifications, and review activity history.

### 1.1 User roles

- **User:** A registered account. A user can own projects and participate in other projects.
- **Project owner:** The user referenced by `Project.owner`. Has full control over the project and its membership.
- **Project admin:** A member with `role = admin`. Can manage project work and membership, subject to backend policy.
- **Project member:** A member with `role = member`. Can view project work and perform permitted task actions.
- **Global admin:** Optional system-level role (`User.role = admin`). Do not build admin screens for MVP unless required.

A user may have different project roles in different projects.

### 1.2 Release scope

**Release 1 — MVP**
1. Registration, login, logout, current-user session.
2. User profile view and edit.
3. Create, list, view, update, and archive projects.
4. Add and remove project members; show member roles.
5. Create, list, view, update, assign, update status, and archive tasks.
6. Dashboard summary and upcoming tasks.
7. Search, filter, sort, pagination.
8. Basic project/task permissions and error handling.

**Release 2 — Collaboration**
1. Task comments.
2. In-app notifications and unread count.
3. Activity timeline.
4. Kanban board with drag-and-drop status changes.
5. Dashboard analytics/trends.
6. Optional push notifications and attachments.

### 1.3 Core implementation principles

- MongoDB uses **collections/documents**, not relational SQL tables. References below describe logical relationships.
- Store dates in UTC; format dates in the device's local timezone.
- Never expose `passwordHash` or access tokens in logs or UI.
- The JWT identifies the acting user. Never trust client-supplied `owner`, `createdBy`, `recipient`, or comment author IDs.
- Every protected API must verify authentication and resource-level authorization.
- Use server pagination for long lists.
- Prefer archive/soft-delete for projects and tasks.
- All lists need loading, success, empty, error, and refresh states.
- Treat API responses as the source of truth. Update local state optimistically only where rollback is implemented.

---

## 2. Technology stack

### 2.1 Flutter dependencies

Required for the planned application:

| Package | Purpose |
|---|---|
| `flutter_bloc` | BLoC state management |
| `equatable` | Equality for events and states |
| `dio` | REST API client, interceptors, timeouts |
| `go_router` | Navigation and auth redirects |
| `get_it` | Dependency injection/service locator |
| `flutter_secure_storage` | Secure token storage |
| `shared_preferences` | Non-sensitive settings, such as theme |
| `intl` | Date and number formatting |
| `json_annotation` | JSON model annotations |
| `cached_network_image` | Cached profile images |
| `image_picker` | Profile image selection |
| `fl_chart` | Dashboard charts |

Development dependencies:

| Package | Purpose |
|---|---|
| `build_runner` | Code generation |
| `json_serializable` | JSON serialization generation |
| `flutter_lints` | Lint rules |
| `bloc_test` | BLoC unit tests |
| `mocktail` | Repository/dependency mocks |

Optional — add only when the relevant feature is implemented:

- `shimmer`: skeleton loading.
- `flutter_slidable`: swipe actions in lists.
- `table_calendar`: calendar-based task view.
- `firebase_core`, `firebase_messaging`: push notifications.
- `file_picker`: attachments.
- `connectivity_plus`: network connectivity awareness.

Example code-generation command:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 2.2 Backend technology reference

The Flutter app expects a REST API built with:

- Node.js and Express.js
- MongoDB and Mongoose
- `jsonwebtoken` for JWT access tokens
- `bcryptjs` for password hashing
- `express-validator` or Zod for request validation
- `helmet`, `cors`, `express-rate-limit`
- `morgan` for development request logs

---

## 3. Database collections and relationships

### 3.1 Collection relationship diagram

```mermaid
erDiagram
    USERS ||--o{ PROJECTS : owns
    USERS ||--o{ PROJECT_MEMBERSHIP : joins
    PROJECTS ||--o{ PROJECT_MEMBERSHIP : contains
    PROJECTS ||--o{ TASKS : contains
    USERS ||--o{ TASKS : creates
    USERS o|--o{ TASKS : assigned_to
    TASKS ||--o{ COMMENTS : has
    USERS ||--o{ COMMENTS : writes
    USERS ||--o{ NOTIFICATIONS : receives
    USERS o|--o{ NOTIFICATIONS : sends
    TASKS o|--o{ NOTIFICATIONS : referenced_by
    PROJECTS o|--o{ NOTIFICATIONS : referenced_by
    USERS ||--o{ ACTIVITY_LOGS : performs
    PROJECTS o|--o{ ACTIVITY_LOGS : related_to
    TASKS o|--o{ ACTIVITY_LOGS : related_to
```

`PROJECT_MEMBERSHIP` is a conceptual relationship. In the proposed MongoDB design it is embedded as `Project.members[]` rather than stored as a separate collection.

### 3.2 Relationship explanation

| Parent | Child | Relationship | Stored reference |
|---|---|---|---|
| User | Project | One user owns many projects | `Project.owner -> User._id` |
| User | Project | Many users can join many projects | `Project.members[].user -> User._id` |
| Project | Task | One project contains many tasks | `Task.project -> Project._id` |
| User | Task | One user creates many tasks | `Task.createdBy -> User._id` |
| User | Task | One user can be assigned many tasks | `Task.assignedTo -> User._id` or `null` |
| Task | Comment | One task has many comments | `Comment.task -> Task._id` |
| User | Comment | One user writes many comments | `Comment.user -> User._id` |
| User | Notification | One user receives many notifications | `Notification.recipient -> User._id` |
| User | ActivityLog | One user performs many activities | `ActivityLog.user -> User._id` |
| Project/Task | Notification/ActivityLog | Optional contextual reference | `project` and/or `task` ObjectId |

**Important:** `Project.members[]` is an embedded array of membership subdocuments. It is not a separate MongoDB collection. If membership grows substantially or requires independent querying/auditing, it can later be migrated to a dedicated `ProjectMembership` collection.

### 3.3 Users collection

Collection: `users`  
Mongoose model: `User`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | User identifier |
| `name` | String | Yes | Trimmed full name, 2–80 chars |
| `email` | String | Yes | Lowercase, trimmed, unique |
| `passwordHash` | String | Yes | bcrypt hash; never returned to client |
| `profileImage` | String or null | No | Image URL |
| `role` | String enum | Yes | `user`, `admin`; default `user` |
| `isActive` | Boolean | Yes | Default `true` |
| `createdAt` | Date | Yes | Mongoose timestamp |
| `updatedAt` | Date | Yes | Mongoose timestamp |

Indexes:
- Unique index on `email`.

### 3.4 Projects collection

Collection: `projects`  
Mongoose model: `Project`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | Project identifier |
| `name` | String | Yes | 2–100 chars |
| `description` | String | No | Project description |
| `owner` | ObjectId → User | Yes | Project owner |
| `members` | Array of subdocuments | Yes | Project membership |
| `members[].user` | ObjectId → User | Yes | Member user reference |
| `members[].role` | String enum | Yes | `admin` or `member` |
| `members[].joinedAt` | Date | Yes | Membership date |
| `color` | String | No | Valid hex color, e.g. `#4F7DF3` |
| `status` | String enum | Yes | `active`, `archived`; default `active` |
| `createdAt` | Date | Yes | Creation date |
| `updatedAt` | Date | Yes | Last update |

Rules:
- Project owner is automatically included in project membership or is treated as an implicit member consistently by the backend. Recommended: include owner in `members` with role `admin`, while retaining `owner` as the authoritative owner reference.
- Prevent duplicate `members[].user`.
- Only owner/admin can add or remove members.
- Do not allow removing the owner through the member-removal endpoint.
- Only active projects are returned by default; archived projects require an explicit filter.

Indexes:
- `{ owner: 1, updatedAt: -1 }`
- `{ "members.user": 1 }`

### 3.5 Tasks collection

Collection: `tasks`  
Mongoose model: `Task`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | Task identifier |
| `title` | String | Yes | 2–160 chars |
| `description` | String | No | Task details |
| `project` | ObjectId → Project | Yes | Parent project |
| `createdBy` | ObjectId → User | Yes | Set from JWT |
| `assignedTo` | ObjectId → User or null | No | Must be a project member |
| `status` | String enum | Yes | `todo`, `inProgress`, `completed`; default `todo` |
| `priority` | String enum | Yes | `low`, `medium`, `high`; default `medium` |
| `dueDate` | Date or null | No | UTC due date |
| `completedAt` | Date or null | No | Set when completed |
| `tags` | String[] | No | Trimmed, deduplicated labels |
| `isArchived` | Boolean | Yes | Default `false` |
| `createdAt` | Date | Yes | Creation date |
| `updatedAt` | Date | Yes | Last update |

Rules:
- Verify that the current user is a member of the task's project.
- An assignee must be an active member of the same project.
- Set `completedAt` when status changes to `completed`.
- Clear `completedAt` when a completed task is reopened.
- Archived tasks are excluded from ordinary task lists.
- Task deletion in the MVP should set `isArchived = true`.

Indexes:
- `{ project: 1, isArchived: 1, status: 1 }`
- `{ assignedTo: 1, status: 1, dueDate: 1 }`
- `{ createdBy: 1, createdAt: -1 }`

### 3.6 Comments collection

Collection: `comments`  
Mongoose model: `Comment`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | Comment identifier |
| `task` | ObjectId → Task | Yes | Related task |
| `user` | ObjectId → User | Yes | Author from JWT |
| `message` | String | Yes | 1–2,000 chars |
| `isEdited` | Boolean | Yes | Default `false` |
| `createdAt` | Date | Yes | Creation date |
| `updatedAt` | Date | Yes | Last edit |

Rules:
- Only project members can view or comment on a task.
- Users can edit/delete their own comments.
- Project owner/admin may moderate comments if this permission is enabled.

Index:
- `{ task: 1, createdAt: 1 }`

### 3.7 Notifications collection

Collection: `notifications`  
Mongoose model: `Notification`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | Notification identifier |
| `recipient` | ObjectId → User | Yes | User receiving notification |
| `sender` | ObjectId → User or null | No | Actor; null for system events |
| `task` | ObjectId → Task or null | No | Related task |
| `project` | ObjectId → Project or null | No | Related project |
| `type` | String enum | Yes | `assigned`, `updated`, `completed`, `comment`, `projectInvite` |
| `message` | String | Yes | Display message |
| `isRead` | Boolean | Yes | Default `false` |
| `createdAt` | Date | Yes | Creation date |

Index:
- `{ recipient: 1, isRead: 1, createdAt: -1 }`

Users can only read/update their own notifications.

### 3.8 ActivityLogs collection

Collection: `activitylogs`  
Mongoose model: `ActivityLog`

| Field | Type | Required | Description |
|---|---|---:|---|
| `_id` | ObjectId | Yes | Log identifier |
| `user` | ObjectId → User | Yes | Actor |
| `project` | ObjectId → Project or null | No | Related project |
| `task` | ObjectId → Task or null | No | Related task |
| `action` | String enum | Yes | `created`, `updated`, `deleted`, `completed`, `assigned`, `commented`, `memberAdded`, `memberRemoved` |
| `description` | String | Yes | Human-readable activity |
| `metadata` | Object/Mixed | No | Minimal structured context |
| `createdAt` | Date | Yes | Event timestamp |

Activity logs are append-only for ordinary users.

Indexes:
- `{ project: 1, createdAt: -1 }`
- `{ task: 1, createdAt: -1 }`
- `{ user: 1, createdAt: -1 }`

---

## 4. API contract

### 4.1 Base URL and headers

Base URL (development example):

```text
http://localhost:5000/api
```

For a physical Android device, use the computer's LAN IP instead of `localhost`. Android emulator commonly uses `10.0.2.2` to reach the host machine.

Protected request header:

```http
Authorization: Bearer <accessToken>
Content-Type: application/json
```

### 4.2 Standard response format

Success:

```json
{
  "success": true,
  "message": "Tasks retrieved successfully",
  "data": [],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 0,
    "totalPages": 0
  }
}
```

For a single resource, `data` contains an object. For lists, `data` contains an array and `meta` contains pagination information.

Error:

```json
{
  "success": false,
  "message": "Validation failed",
  "errors": [
    {
      "field": "title",
      "message": "Title is required"
    }
  ]
}
```

Suggested HTTP status codes:

| Status | Meaning |
|---:|---|
| 200 | Read/update successful |
| 201 | Resource created |
| 204 | Delete/archive successful with no response body |
| 400 | Invalid request or malformed ID |
| 401 | Missing/invalid/expired token |
| 403 | Authenticated but not permitted |
| 404 | Resource not found |
| 409 | Duplicate email/member or conflicting state |
| 422 | Valid syntax but failed business validation, if adopted consistently |
| 429 | Rate limit exceeded |
| 500 | Unexpected server error |

### 4.3 Authentication endpoints

| Method | Endpoint | Auth | Request body | Purpose |
|---|---|---:|---|---|
| POST | `/auth/register` | No | `{ "name", "email", "password" }` | Create account |
| POST | `/auth/login` | No | `{ "email", "password" }` | Login |
| GET | `/auth/me` | Yes | — | Get current user |
| POST | `/auth/logout` | Yes/optional | — | Logout/revoke session if server sessions exist |

Register example:

```json
{
  "name": "Alex Morgan",
  "email": "alex@example.com",
  "password": "StrongPassword123"
}
```

Login example:

```json
{
  "email": "alex@example.com",
  "password": "StrongPassword123"
}
```

Expected login/register response:

```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "accessToken": "<jwt>",
    "user": {
      "_id": "USER_OBJECT_ID",
      "name": "Alex Morgan",
      "email": "alex@example.com",
      "profileImage": null,
      "role": "user",
      "isActive": true,
      "createdAt": "2026-11-30T09:00:00.000Z",
      "updatedAt": "2026-11-30T09:00:00.000Z"
    }
  }
}
```

Do not return `passwordHash`. The MVP may use access-token-only authentication. If refresh tokens are later introduced, define rotation, revocation, expiry, and secure storage explicitly.

### 4.4 User and profile endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| GET | `/users/profile` | Yes | — | Get own profile |
| PUT | `/users/profile` | Yes | `{ "name", "profileImage" }` | Update own profile |
| PATCH | `/users/change-password` | Yes | `{ "currentPassword", "newPassword" }` | Change password |
| GET | `/users/search?query=alex` | Yes | `query` | Search users to add to a project |

User search must return only safe fields and must not become unrestricted user enumeration. Search results should be limited and should exclude the current user, inactive accounts, and users already in the project when project context is provided.

Profile response:

```json
{
  "success": true,
  "data": {
    "_id": "USER_OBJECT_ID",
    "name": "Alex Morgan",
    "email": "alex@example.com",
    "profileImage": null,
    "role": "user",
    "isActive": true,
    "createdAt": "2026-11-30T09:00:00.000Z"
  }
}
```

### 4.5 Project endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| POST | `/projects` | Yes | `{ "name", "description", "color" }` | Create project |
| GET | `/projects` | Yes | `page, limit, search, status, sort` | List projects current user can access |
| GET | `/projects/:id` | Yes | — | Project details |
| PUT | `/projects/:id` | Yes | `{ "name", "description", "color" }` | Update project |
| PATCH | `/projects/:id/archive` | Yes | — | Archive project |
| POST | `/projects/:id/members` | Yes | `{ "userId", "role" }` | Add member |
| PATCH | `/projects/:id/members/:userId` | Yes | `{ "role" }` | Change member role |
| DELETE | `/projects/:id/members/:userId` | Yes | — | Remove member |

Create project example:

```json
{
  "name": "Mobile App Revamp",
  "description": "Plan and deliver the next mobile application release.",
  "color": "#4F7DF3"
}
```

Add member example:

```json
{
  "userId": "USER_OBJECT_ID",
  "role": "member"
}
```

Project detail response should provide:
- Project fields.
- Owner safe summary.
- Member list with each member's safe user summary, role, and `joinedAt`.
- Optional computed `taskCount`, `completedTaskCount`, `progress`.
- Do not return password or internal authentication data.

### 4.6 Task endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| POST | `/tasks` | Yes | Task create payload | Create task |
| GET | `/tasks` | Yes | `page, limit, project, status, priority, assignedTo, dueBefore, dueAfter, search, sort` | List authorized tasks |
| GET | `/tasks/:id` | Yes | — | Task details |
| PUT | `/tasks/:id` | Yes | Editable task fields | Update task |
| DELETE | `/tasks/:id` | Yes | — | Archive task (`isArchived=true`) |
| PATCH | `/tasks/:id/status` | Yes | `{ "status" }` | Change status |
| PATCH | `/tasks/:id/assign` | Yes | `{ "assignedTo": "id" }` or `{ "assignedTo": null }` | Assign/unassign |

Create task example:

```json
{
  "title": "Create login screen",
  "description": "Implement the login form and validation.",
  "project": "PROJECT_OBJECT_ID",
  "assignedTo": "USER_OBJECT_ID",
  "priority": "high",
  "status": "todo",
  "dueDate": "2026-12-10T18:30:00.000Z",
  "tags": ["flutter", "authentication"]
}
```

Status update example:

```json
{
  "status": "inProgress"
}
```

Assignment example:

```json
{
  "assignedTo": "USER_OBJECT_ID"
}
```

Unassign example:

```json
{
  "assignedTo": null
}
```

Supported query values:
- `status`: `todo`, `inProgress`, `completed`
- `priority`: `low`, `medium`, `high`
- `sort`: allowlisted values such as `newest`, `oldest`, `dueDate`, `priority`
- `project`: Project ObjectId
- `assignedTo`: User ObjectId
- `dueBefore`, `dueAfter`: ISO date strings
- `search`: title/description search
- `page`: default 1
- `limit`: default 20, enforce a maximum such as 100

### 4.7 Comment endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| GET | `/tasks/:id/comments` | Yes | `page, limit` | List comments for task |
| POST | `/tasks/:id/comments` | Yes | `{ "message" }` | Add comment |
| PUT | `/comments/:id` | Yes | `{ "message" }` | Edit own comment |
| DELETE | `/comments/:id` | Yes | — | Delete own comment or permitted moderation |

Example:

```json
{
  "message": "The first version is ready for review."
}
```

### 4.8 Notification endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| GET | `/notifications` | Yes | `page, limit, isRead` | List own notifications |
| GET | `/notifications/unread-count` | Yes | — | Unread badge count |
| PATCH | `/notifications/:id/read` | Yes | — | Mark one as read |
| PATCH | `/notifications/read-all` | Yes | — | Mark all as read |

Notification type values:
- `assigned`
- `updated`
- `completed`
- `comment`
- `projectInvite`

### 4.9 Activity endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| GET | `/activity` | Yes | `page, limit, project, task, user, action` | List activity visible to current user |

Activity action values:
- `created`
- `updated`
- `deleted`
- `completed`
- `assigned`
- `commented`
- `memberAdded`
- `memberRemoved`

### 4.10 Dashboard endpoints

| Method | Endpoint | Auth | Request body/query | Purpose |
|---|---|---:|---|---|
| GET | `/dashboard/summary` | Yes | Optional `project` | Dashboard cards, distributions, previews |
| GET | `/dashboard/trends` | Yes | `period=week` or `period=month`, optional `project` | Completion trend chart |

Recommended summary response:

```json
{
  "success": true,
  "data": {
    "totalTasks": 42,
    "todoTasks": 12,
    "inProgressTasks": 10,
    "completedTasks": 20,
    "overdueTasks": 3,
    "completionRate": 47.6,
    "statusDistribution": [
      { "label": "To do", "count": 12 },
      { "label": "In progress", "count": 10 },
      { "label": "Completed", "count": 20 }
    ],
    "priorityDistribution": [
      { "label": "Low", "count": 8 },
      { "label": "Medium", "count": 22 },
      { "label": "High", "count": 12 }
    ],
    "recentProjects": [],
    "upcomingTasks": [],
    "recentActivities": []
  }
}
```

Recommended trends response:

```json
{
  "success": true,
  "data": [
    {
      "date": "2026-11-24",
      "createdCount": 4,
      "completedCount": 2
    },
    {
      "date": "2026-11-25",
      "createdCount": 3,
      "completedCount": 5
    }
  ]
}
```

All chart values must be calculated by the backend from authorized records. Do not generate fake chart data in production UI.

### 4.11 Optional endpoints not required for MVP

Only add these when implementing the feature:
- `POST /auth/forgot-password`
- `POST /auth/reset-password`
- `POST /users/profile-image` or a signed-upload flow
- `GET /projects/:id/activity`
- `GET /projects/:id/tasks`
- `DELETE /users/account`
- Push-notification device registration endpoints.

---

## 5. Flutter application architecture

### 5.1 Architecture

Use a feature-first, pragmatic Clean Architecture.

1. **Presentation layer:** Pages, reusable widgets, BLoCs, events, states.
2. **Domain layer:** Entities, repository contracts, use cases where useful.
3. **Data layer:** API data sources, DTO/models, repository implementations.

Avoid adding unnecessary abstractions. Widgets should not call Dio directly. BLoCs should not know endpoint strings. Repositories should translate API responses into typed models/entities.

### 5.2 Suggested folder structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── dependency_injection.dart
├── core/
│   ├── constants/
│   │   ├── api_endpoints.dart
│   │   └── app_constants.dart
│   ├── errors/
│   │   ├── api_exception.dart
│   │   └── failure.dart
│   ├── network/
│   │   ├── dio_client.dart
│   │   └── auth_interceptor.dart
│   ├── storage/
│   │   ├── token_storage.dart
│   │   └── preferences_storage.dart
│   ├── theme/
│   ├── utils/
│   └── widgets/
│       ├── app_button.dart
│       ├── app_text_field.dart
│       ├── app_loader.dart
│       ├── error_view.dart
│       └── empty_view.dart
└── features/
    ├── auth/
    │   ├── data/{datasources,models,repositories}/
    │   ├── domain/{entities,repositories,usecases}/
    │   └── presentation/{bloc,pages,widgets}/
    ├── dashboard/
    ├── projects/
    ├── tasks/
    ├── comments/
    ├── notifications/
    ├── activity/
    ├── profile/
    └── settings/
```

Each feature should contain its own data/domain/presentation folders as its complexity warrants. Do not create empty folders just to match the diagram.

### 5.3 BLoC ownership

| Feature | BLoC | Responsibility |
|---|---|---|
| Auth | `AuthBloc` | Login, registration, session restore, logout |
| Dashboard | `DashboardBloc` | Summary, previews, chart data, refresh |
| Projects | `ProjectsBloc` | Project list, search, filter, pagination, create/update/archive |
| Project detail | `ProjectDetailsBloc` | Project detail and task/member summary |
| Members | `ProjectMembersBloc` | Search/add/remove/change member role |
| Tasks | `TasksBloc` | Task list, search, filters, sorting, pagination |
| Task form | `TaskFormBloc` | Create/edit form submission and validation |
| Task detail | `TaskDetailsBloc` | Task detail and status/assignment actions |
| Comments | `CommentsBloc` | Fetch, create, edit, delete comments |
| Notifications | `NotificationsBloc` | List, unread count, mark read |
| Activity | `ActivityBloc` | Activity list and filters |
| Profile | `ProfileBloc` | Fetch/update profile |
| Settings | `SettingsBloc` | Theme and change-password actions |

Use a shared `AuthBloc`/session state to control route redirects. Do not create multiple independent sources of truth for the signed-in user.

### 5.4 Network layer behaviour

Configure Dio once:
- `baseUrl` from environment configuration.
- Connection and receive timeouts.
- JSON content type.
- Authorization interceptor reads token from secure storage.
- Do not attach a token to public auth endpoints unnecessarily.
- On `401`, clear invalid session and route to login. Avoid infinite refresh/retry loops.
- Parse the common `{success, message, data, errors}` response.
- Convert Dio exceptions into app-level failures.
- Do not print passwords, tokens, or private response payloads.

### 5.5 Token/session workflow

1. App starts.
2. `AuthBloc` checks secure storage for access token.
3. If no token exists, show login.
4. If token exists, call `GET /auth/me`.
5. If valid, store current user in auth state and open dashboard.
6. If invalid/expired, clear token and open login.
7. On logout, call logout endpoint if supported, clear secure storage, clear user-specific cached state, and navigate to login.

Store JWT in `flutter_secure_storage`, never in `shared_preferences`.

---

## 6. Complete screen inventory and navigation

The application contains **20 planned screens/routes**. Some are optional or Release 2. A filter sheet is an overlay, not a separate route.

### 6.1 Main navigation

Bottom navigation:
1. Dashboard
2. Projects
3. My Tasks
4. Notifications
5. Profile

Pushed routes:
- Project form
- Project details
- Project members
- Task form
- Task details
- Comments (may be a section within task details)
- Activity
- Analytics
- Settings
- Forgot password

### 6.2 Screen list

| # | Screen | Release | Entry point |
|---:|---|---|---|
| 1 | Login | MVP | App launch when unauthenticated |
| 2 | Register | MVP | Login |
| 3 | Forgot Password | Optional | Login |
| 4 | Profile Setup | Optional | First login/profile incomplete |
| 5 | Dashboard | MVP | Bottom navigation |
| 6 | Dashboard Analytics | Release 2 | Dashboard chart/analytics action |
| 7 | Projects | MVP | Bottom navigation |
| 8 | Project Form (create/edit) | MVP | Projects / Project details |
| 9 | Project Details | MVP | Project card |
| 10 | Project Members | MVP | Project details |
| 11 | My Tasks / Tasks | MVP | Bottom navigation |
| 12 | Task Form (create/edit) | MVP | Tasks / Project details |
| 13 | Task Details | MVP | Task card |
| 14 | Kanban Board | Release 2 | Project details / Tasks |
| 15 | Task Filter Sheet | MVP | Tasks toolbar |
| 16 | Task Comments | Release 2 | Task details |
| 17 | Notifications | MVP basic / R2 richer | Bottom navigation |
| 18 | Activity | Release 2 | Dashboard / Project details |
| 19 | Profile / Edit Profile | MVP | Bottom navigation |
| 20 | Settings | MVP basic / R2 expanded | Profile |

---

## 7. Screen-by-screen requirements and workflows

Every API-backed screen must support:
- Loading state.
- Success state.
- Empty state with a relevant action.
- Error state with retry.
- Pull-to-refresh where relevant.
- Pagination for long lists.
- Permission-aware actions.
- Form validation and disabled/loading submit state.

### 7.1 Login screen

**Purpose:** Authenticate an existing user.

**UI/data:**
- Email field.
- Password field.
- Show/hide password.
- Login button.
- Forgot password link.
- Create account link.

**Workflow:**
1. User enters email and password.
2. Validate required fields and email format.
3. Dispatch `LoginSubmitted`.
4. `AuthBloc` calls `POST /auth/login`.
5. On success, save `accessToken` securely and store safe user profile.
6. Navigate to Dashboard.
7. On failure, show backend message without exposing sensitive details.

**BLoC:** `AuthBloc`  
**API:** `POST /auth/login`  
**Model:** `AuthResponseModel`, `UserModel`

### 7.2 Registration screen

**Purpose:** Create a new account.

**UI/data:**
- Full name.
- Email.
- Password.
- Confirm password.
- Register button.
- Link to login.

**Workflow:**
1. Validate name length, email, password policy, and password match.
2. Dispatch `RegistrationSubmitted`.
3. Call `POST /auth/register`.
4. On success, either save token and authenticate or return to login according to the backend response contract.
5. Show duplicate-email/validation errors inline.

**BLoC:** `AuthBloc`  
**API:** `POST /auth/register`  
**Model:** `RegisterRequestModel`, `AuthResponseModel`

### 7.3 Forgot password screen (optional)

**Purpose:** Request a password reset.

**UI/data:** Email field and submit button.

**Workflow:** Validate email, call the forgot-password endpoint, show a generic confirmation message. Do not build this as a working flow until the backend supports secure reset tokens and email delivery.

**API:** Optional `POST /auth/forgot-password`.

### 7.4 Profile setup screen (optional)

**Purpose:** Collect missing profile information after registration.

**UI/data:** Name, optional profile image, save action.

**Workflow:** Load current profile, allow edits, upload image only if upload support exists, then call `PUT /users/profile`.

**BLoC:** `ProfileBloc`  
**API:** `GET /users/profile`, `PUT /users/profile`

### 7.5 Dashboard screen

**Purpose:** Give the user an overview of their work.

**UI/data:**
- Greeting and user avatar.
- Notification shortcut and unread badge.
- Summary cards: total, to-do, in-progress, completed, overdue.
- Completion rate.
- Status distribution chart (donut).
- Recent projects.
- Upcoming tasks.
- Recent activity preview (Release 2).

**Workflow:**
1. On page open, dispatch `DashboardRequested`.
2. Call `GET /dashboard/summary`.
3. Render cards and chart from API values.
4. Tap a project to open Project Details.
5. Tap a task to open Task Details.
6. Tap notification shortcut to open Notifications.
7. Pull-to-refresh reloads summary.
8. Empty dashboard offers Create Project or Create Task action where appropriate.

**BLoC:** `DashboardBloc`  
**API:** `GET /dashboard/summary`; optionally `GET /activity?limit=5` if summary excludes activity.  
**Models:** `DashboardSummaryModel`, `TaskDistributionModel`, `ProjectSummaryModel`, `TaskSummaryModel`, `ActivityLogModel`.

**Charts:**
- Donut: To do / In progress / Completed counts.
- Release 2 line chart: tasks completed over time.
- Use backend aggregation; display a no-data state if all values are zero.

### 7.6 Dashboard analytics screen (Release 2)

**Purpose:** Explore task/project performance.

**UI/data:**
- Period selector: week/month.
- Optional project filter.
- Status distribution donut.
- Priority distribution bar chart.
- Created vs completed trend line chart.
- Overdue task count.

**Workflow:** Load summary/trends on entry and whenever period/project filter changes. Render chart axes and labels using returned dates/counts. Handle no-data and API failure states.

**BLoC:** `DashboardBloc` or `AnalyticsBloc`  
**APIs:** `GET /dashboard/summary`, `GET /dashboard/trends?period=week|month`  
**Models:** `TaskTrendPointModel`, `TaskDistributionModel`

### 7.7 Projects screen

**Purpose:** Browse projects the current user owns or belongs to.

**UI/data:**
- Project cards with name, description preview, color, active/archived status.
- Member count.
- Task progress/completion.
- Search field.
- Status filter.
- Create project button.
- Pagination or lazy loading.

**Workflow:**
1. Dispatch `ProjectsRequested`.
2. Call `GET /projects?page=1&limit=20`.
3. Search changes call API with `search`.
4. Filter changes call API with `status`.
5. Tap card → Project Details.
6. Create button → Project Form.
7. Pull-to-refresh reloads first page.
8. Load next page near list end.

**BLoC:** `ProjectsBloc`  
**APIs:** `GET /projects`, `POST /projects`  
**Models:** `ProjectModel`, `PaginatedResponse<ProjectModel>`

### 7.8 Project form screen (create/edit)

**Purpose:** Create a project or update an existing one.

**UI/data:**
- Project name (required).
- Description.
- Color selector.
- Save button.
- In edit mode, prefill existing values.

**Workflow:**
1. Create mode starts empty; edit mode receives project ID and loads current data if not already available.
2. Validate project name.
3. Create: `POST /projects`.
4. Edit: `PUT /projects/:id`.
5. On success, return to Project Details and refresh Projects list.
6. Show validation errors next to relevant fields.

**BLoC:** `ProjectFormBloc` or `ProjectsBloc`  
**APIs:** `POST /projects`, `PUT /projects/:id`  
**Model:** `ProjectCreateRequest`, `ProjectUpdateRequest`

### 7.9 Project details screen

**Purpose:** Show one project's information and work.

**UI/data:**
- Project name, description, color, status.
- Owner and member avatars.
- Total/completed/open task counts.
- Progress indicator.
- Recent tasks.
- Tabs/sections: Overview, Tasks, Members, Activity.
- Edit/archive actions for owner/admin only.

**Workflow:**
1. Receive project ID from route.
2. Call `GET /projects/:id`.
3. Load project tasks via `GET /tasks?project=:id` if not embedded.
4. Render member and progress information.
5. Tap member section → Project Members.
6. Tap task → Task Details.
7. Create task → Task Form with project preselected.
8. Edit/archive actions appear only when permitted.
9. Refresh reloads project and task summary.

**BLoC:** `ProjectDetailsBloc`  
**APIs:** `GET /projects/:id`, `GET /tasks?project=:id`, `PATCH /projects/:id/archive`  
**Models:** `ProjectDetailsModel`, `ProjectModel`, `TaskModel`

### 7.10 Project members screen

**Purpose:** Manage project membership.

**UI/data:**
- Member avatar, name, email.
- Role (admin/member).
- Joined date.
- Search user field.
- Add member action.
- Change role and remove member actions where permitted.

**Workflow:**
1. Load project details/member list.
2. Search users with `GET /users/search?query=...`.
3. Select a user and role.
4. Add via `POST /projects/:id/members`.
5. Change role via `PATCH /projects/:id/members/:userId`.
6. Remove via `DELETE /projects/:id/members/:userId`.
7. Refresh member list and show success/error feedback.
8. Prevent removing the owner; backend must enforce this too.

**BLoC:** `ProjectMembersBloc`  
**APIs:** `GET /projects/:id`, `GET /users/search`, `POST /projects/:id/members`, `PATCH /projects/:id/members/:userId`, `DELETE /projects/:id/members/:userId`  
**Models:** `ProjectMemberModel`, `UserSummaryModel`

### 7.11 My Tasks / Tasks screen

**Purpose:** View tasks accessible to the user.

**UI/data:**
- Task title.
- Project name/color.
- Status and priority.
- Assignee avatar/name.
- Due date and overdue indicator.
- Tabs/chips: All, To do, In progress, Completed, Overdue.
- Search, filter, sort.
- Create task button.
- Pagination.

**Workflow:**
1. Dispatch `TasksRequested`.
2. Call `GET /tasks` with page/limit and current filters.
3. Search/filter/sort updates query parameters and reloads the list.
4. Tap task → Task Details.
5. Create button → Task Form.
6. Quick status action calls `PATCH /tasks/:id/status`.
7. Pull-to-refresh reloads current query from page 1.
8. Pagination appends next page without discarding current results.

**BLoC:** `TasksBloc`  
**API:** `GET /tasks`, `POST /tasks`, `PATCH /tasks/:id/status`  
**Models:** `TaskModel`, `PaginatedResponse<TaskModel>`

### 7.12 Task form screen (create/edit)

**Purpose:** Create or update a task.

**UI/data:**
- Title (required).
- Description.
- Project selector (required).
- Assignee selector (only members of selected project).
- Priority: low/medium/high.
- Status: todo/inProgress/completed.
- Due date.
- Tags.
- Save button.

**Workflow:**
1. In create mode, load projects; if opened from Project Details, preselect project.
2. When project changes, load its members and clear an invalid selected assignee.
3. In edit mode, prefill task values.
4. Validate title and project.
5. Create with `POST /tasks`; update with `PUT /tasks/:id`.
6. On success, return to previous screen and refresh affected lists/details.
7. Handle null assignee and null due date.
8. Backend verifies the selected assignee belongs to the selected project.

**BLoC:** `TaskFormBloc`  
**APIs:** `GET /projects`, `GET /projects/:id`, `POST /tasks`, `PUT /tasks/:id`  
**Models:** `TaskCreateRequest`, `TaskUpdateRequest`, `ProjectModel`, `ProjectMemberModel`

### 7.13 Task details screen

**Purpose:** Show full task information and actions.

**UI/data:**
- Title, description.
- Status and priority.
- Project.
- Creator.
- Assignee.
- Due date and completed date.
- Tags.
- Edit, change status, assign/unassign, archive actions.
- Comments section.
- Activity section (Release 2).

**Workflow:**
1. Receive task ID.
2. Call `GET /tasks/:id`.
3. Display task and safe related summaries.
4. Edit opens Task Form in edit mode.
5. Status action calls `PATCH /tasks/:id/status`.
6. Assignment action calls `PATCH /tasks/:id/assign`.
7. Archive calls `DELETE /tasks/:id` and returns to previous list.
8. Load comments when comments section is opened.
9. Refresh task detail after a successful mutation.

**BLoC:** `TaskDetailsBloc`  
**APIs:** `GET /tasks/:id`, `PUT /tasks/:id`, `PATCH /tasks/:id/status`, `PATCH /tasks/:id/assign`, `DELETE /tasks/:id`  
**Models:** `TaskDetailsModel`, `TaskModel`, `UserSummaryModel`, `ProjectSummaryModel`

### 7.14 Kanban board screen (Release 2)

**Purpose:** Visually move tasks through workflow stages.

**UI/data:**
- Three columns: To do, In progress, Completed.
- Task cards: title, priority, due date, assignee.
- Optional project selector.

**Workflow:**
1. Load `GET /tasks?project=:id`.
2. Group tasks by status.
3. Drag a card to another column.
4. Optimistically move the card in UI.
5. Call `PATCH /tasks/:id/status`.
6. If request fails, restore original column and show error.
7. Refresh/reconcile with server after successful update.

**BLoC:** `KanbanBloc` or shared `TasksBloc`  
**APIs:** `GET /tasks`, `PATCH /tasks/:id/status`  
**Models:** `TaskModel`

### 7.15 Task filter sheet

**Purpose:** Refine the task list without navigating to a new page.

**Filters:**
- Project.
- Status.
- Priority.
- Assignee.
- Due date range.
- Tags.
- Overdue only.

**Sorting:**
- Newest.
- Oldest.
- Due date.
- Priority.

**Workflow:** Open sheet with current filter values, allow changes, Apply updates `TasksBloc` and reloads `GET /tasks`; Reset clears filters. Keep filter state in `TasksBloc` so it survives opening/closing the sheet during the session.

### 7.16 Task comments screen/section (Release 2)

**Purpose:** Discuss a task.

**UI/data:**
- Comment author avatar/name.
- Message.
- Timestamp.
- Edited indicator.
- Message composer.
- Edit/delete actions for own comments.

**Workflow:**
1. Load `GET /tasks/:id/comments`.
2. Submit message via `POST /tasks/:id/comments`.
3. Edit own comment via `PUT /comments/:id`.
4. Delete own comment via `DELETE /comments/:id`.
5. Refresh or update comment list after mutation.
6. Backend verifies task membership and comment ownership.

**BLoC:** `CommentsBloc`  
**Models:** `CommentModel`, `UserSummaryModel`

### 7.17 Notifications screen

**Purpose:** Display events relevant to the signed-in user.

**UI/data:**
- Group by Today, Yesterday, Earlier.
- Notification icon/type.
- Message.
- Sender.
- Related project/task label.
- Timestamp.
- Read/unread styling.
- Mark all read action.

**Workflow:**
1. Load `GET /notifications`.
2. Load unread count from `GET /notifications/unread-count`.
3. Tap notification → mark it read via `PATCH /notifications/:id/read`, then navigate to related task/project if the referenced resource still exists.
4. Mark all read → `PATCH /notifications/read-all`.
5. Paginate older notifications.
6. Refresh list and unread count together.

**BLoC:** `NotificationsBloc`  
**Models:** `NotificationModel`

### 7.18 Activity screen (Release 2)

**Purpose:** Show a chronological history of project/task actions.

**UI/data:**
- Actor avatar/name.
- Action description.
- Related project/task.
- Timestamp.
- Optional filters: project, user, action.

**Workflow:**
1. Call `GET /activity?page=1&limit=20`.
2. Group entries by date.
3. Filters update query parameters.
4. Tap related task/project to open details.
5. Paginate older entries.
6. Activity is read-only for normal users.

**BLoC:** `ActivityBloc`  
**API:** `GET /activity`  
**Model:** `ActivityLogModel`

### 7.19 Profile and edit profile screen

**Purpose:** View and edit the signed-in user's profile.

**UI/data:**
- Profile image or initials.
- Name.
- Email.
- Account role.
- Joined date.
- Edit profile action.

**Workflow:**
1. Load `GET /users/profile` or use the current authenticated user cached in `AuthBloc`.
2. Edit name/profile image.
3. Call `PUT /users/profile`.
4. Update both ProfileBloc and AuthBloc user state after success.
5. Email is read-only unless a separate verified email-change flow is implemented.

**BLoC:** `ProfileBloc`  
**APIs:** `GET /users/profile`, `PUT /users/profile`  
**Model:** `UserModel`

### 7.20 Settings screen

**Purpose:** Manage app preferences and account actions.

**UI/data:**
- Theme: system/light/dark.
- Change password.
- Logout.
- Notification preferences only if a preference API is implemented.
- Delete account only in a later release with explicit confirmation.

**Workflow:**
1. Load local theme preference.
2. Save theme using `shared_preferences`.
3. Change password via `PATCH /users/change-password`.
4. Logout: call API if supported, clear secure token, clear cached user data, navigate to Login.
5. Do not show notification toggles as functional until backend/device support exists.

**BLoC:** `SettingsBloc`  
**API:** `PATCH /users/change-password`, optional `POST /auth/logout`

---

## 8. Flutter data models

Use `json_serializable` for API DTOs. The backend may return populated references as objects. Keep the API contract consistent: a reference field should not randomly alternate between an ObjectId string and a populated object. Recommended: return safe populated summaries for UI-facing endpoints.

### 8.1 UserModel

```dart
class UserModel {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
}
```

Never add `password` or `passwordHash` to Flutter models.

### 8.2 UserSummaryModel

```dart
class UserSummaryModel {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
}
```

Use this for owner, creator, assignee, comment author, activity actor, sender.

### 8.3 ProjectMemberModel

```dart
class ProjectMemberModel {
  final UserSummaryModel user;
  final String role; // admin | member
  final DateTime joinedAt;
}
```

### 8.4 ProjectModel

```dart
class ProjectModel {
  final String id;
  final String name;
  final String? description;
  final UserSummaryModel owner;
  final List<ProjectMemberModel> members;
  final String? color;
  final String status; // active | archived
  final int? taskCount;
  final int? completedTaskCount;
  final double? progress;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### 8.5 ProjectSummaryModel

```dart
class ProjectSummaryModel {
  final String id;
  final String name;
  final String? color;
  final String status;
}
```

### 8.6 TaskModel

```dart
class TaskModel {
  final String id;
  final String title;
  final String? description;
  final ProjectSummaryModel project;
  final UserSummaryModel createdBy;
  final UserSummaryModel? assignedTo;
  final String status; // todo | inProgress | completed
  final String priority; // low | medium | high
  final DateTime? dueDate;
  final DateTime? completedAt;
  final List<String> tags;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### 8.7 CommentModel

```dart
class CommentModel {
  final String id;
  final String taskId;
  final UserSummaryModel user;
  final String message;
  final bool isEdited;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### 8.8 NotificationModel

```dart
class NotificationModel {
  final String id;
  final UserSummaryModel? sender;
  final String? taskId;
  final String? projectId;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;
}
```

### 8.9 ActivityLogModel

```dart
class ActivityLogModel {
  final String id;
  final UserSummaryModel user;
  final String? projectId;
  final String? taskId;
  final String action;
  final String description;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
}
```

### 8.10 Dashboard models

```dart
class DashboardSummaryModel {
  final int totalTasks;
  final int todoTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final double completionRate;
  final List<TaskDistributionModel> statusDistribution;
  final List<TaskDistributionModel> priorityDistribution;
  final List<ProjectModel> recentProjects;
  final List<TaskModel> upcomingTasks;
  final List<ActivityLogModel> recentActivities;
}

class TaskDistributionModel {
  final String label;
  final int count;
}

class TaskTrendPointModel {
  final DateTime date;
  final int createdCount;
  final int completedCount;
}
```

### 8.11 Pagination model

```dart
class PaginationMeta {
  final int page;
  final int limit;
  final int total;
  final int totalPages;
}

class PaginatedResponse<T> {
  final List<T> items;
  final PaginationMeta meta;
}
```

### 8.12 Request DTOs

Create dedicated request DTOs rather than passing UI maps directly.

```dart
class RegisterRequestModel {
  final String name;
  final String email;
  final String password;
}

class LoginRequestModel {
  final String email;
  final String password;
}

class ProjectCreateRequest {
  final String name;
  final String? description;
  final String? color;
}

class ProjectUpdateRequest {
  final String name;
  final String? description;
  final String? color;
}

class AddProjectMemberRequest {
  final String userId;
  final String role;
}

class TaskCreateRequest {
  final String title;
  final String? description;
  final String projectId;
  final String? assignedTo;
  final String priority;
  final String status;
  final DateTime? dueDate;
  final List<String> tags;
}

class TaskUpdateRequest {
  final String title;
  final String? description;
  final String? assignedTo;
  final String priority;
  final String status;
  final DateTime? dueDate;
  final List<String> tags;
}

class UpdateTaskStatusRequest {
  final String status;
}

class AssignTaskRequest {
  final String? assignedTo;
}

class CreateCommentRequest {
  final String message;
}
```

Use `@JsonKey(name: '_id')` when mapping MongoDB `_id` to Dart `id`. Use explicit enum converters for status, priority, role, and notification type. Avoid silently mapping unknown enum values to a valid state; provide a safe unknown fallback or handle parsing errors.

---

## 9. Navigation and route contract

Suggested route paths:

| Route | Screen |
|---|---|
| `/login` | Login |
| `/register` | Register |
| `/forgot-password` | Forgot password |
| `/dashboard` | Dashboard |
| `/dashboard/analytics` | Analytics |
| `/projects` | Projects |
| `/projects/create` | Create project |
| `/projects/:projectId` | Project details |
| `/projects/:projectId/edit` | Edit project |
| `/projects/:projectId/members` | Project members |
| `/tasks` | My Tasks |
| `/tasks/create` | Create task |
| `/tasks/:taskId` | Task details |
| `/tasks/:taskId/edit` | Edit task |
| `/tasks/:taskId/board` | Kanban board (optional route) |
| `/notifications` | Notifications |
| `/activity` | Activity |
| `/profile` | Profile |
| `/settings` | Settings |

Pass IDs in route parameters, not entire mutable model objects. Detail screens should fetch by ID or use cached data followed by a refresh.

Auth redirect:
- Unauthenticated → `/login`.
- Authenticated user visiting login/register → `/dashboard`.
- While session check is in progress, show a splash/loading route rather than briefly displaying login.

---

## 10. UI and reusable component requirements

Recommended reusable widgets:
- `AppScaffold`
- `AppTextField`
- `PrimaryButton`
- `SecondaryButton`
- `AppLoader`
- `ErrorStateView`
- `EmptyStateView`
- `UserAvatar`
- `StatusChip`
- `PriorityChip`
- `ProjectCard`
- `TaskCard`
- `MemberTile`
- `SectionHeader`
- `SearchField`
- `FilterBottomSheet`
- `PaginationLoader`

Visual direction:
- Clean productivity interface.
- Light surfaces, blue/lavender accent, rounded cards.
- Clear hierarchy and readable typography.
- Status and priority must include text labels, not color alone.
- Use initials when profile image is unavailable.
- Project thumbnails are optional; use color swatches instead of requiring images.
- Use vector icons for controls.
- Responsive layout for small phones and larger screens.
- Provide accessible labels and adequate contrast.

---

## 11. Business rules and validation

### Authentication
- Email is trimmed and lowercased.
- Password is never stored or logged in plain text.
- Registration rejects duplicate email.
- Inactive users cannot perform authenticated actions.

### Projects
- Project name is required.
- Owner is derived from JWT at creation.
- Owner/admin manage membership.
- Owner cannot be removed from their own project.
- No duplicate members.
- Only active projects appear by default.

### Tasks
- Title and project are required.
- Task's project must be accessible to current user.
- Assignee must be a member of that project.
- `completedAt` is set/cleared when status changes.
- Archived tasks are excluded by default.
- Due date may be null.
- Task status and priority values must match enums.

### Comments
- Message cannot be empty and must respect max length.
- Only project members can comment.
- Only author or permitted moderator can edit/delete.

### Notifications and activity
- Users can only access their own notifications.
- Activity feed must be restricted to projects/tasks the user can access.
- Activity logs should not be editable by ordinary users.

### Client-side form validation
Mirror important validation for user experience, but always rely on backend validation for enforcement.

---

## 12. Loading, errors, and offline behaviour

For every API-backed feature, represent at least:
- Initial
- Loading
- Loaded
- Empty
- Failure
- Submitting (for forms/mutations)

Recommended behaviour:
- List refresh: show pull-to-refresh without blanking the whole page.
- Pagination: preserve already loaded items while next page loads.
- Form submission: disable submit while request is in progress.
- Network failure: show retry and preserve safe form input.
- `401`: clear invalid session and redirect to login.
- `403`: show permission message and hide unavailable actions.
- `404`: show resource-not-found state and provide back navigation.
- `409`: show conflict message, such as duplicate email/member.
- Do not implement offline writes in the first MVP unless conflict resolution is designed.

---

## 13. Implementation order

Build in this order to reduce dependencies and debugging effort:

1. Create Flutter project and install core dependencies.
2. Set up theme, constants, Dio client, secure storage, error handling.
3. Set up dependency injection and GoRouter.
4. Build `UserModel`, `AuthResponseModel`, token storage.
5. Implement Login, Register, session restore, Logout.
6. Implement Profile view/edit.
7. Implement Project models, repository, BLoC, list and form.
8. Implement Project Details and Members.
9. Implement Task models, repository, BLoC, list and filters.
10. Implement Task Form and Task Details.
11. Integrate Dashboard summary and charts.
12. Add Comments.
13. Add Notifications and unread badge.
14. Add Activity.
15. Add Analytics and Kanban.
16. Add tests, edge cases, responsive polish.

Do not start with all screens at once. Complete each feature's API integration, loading/error states, and tests before moving to the next.

---

## 14. Suggested Flutter tests

- Model JSON parsing/serialization tests.
- Auth repository success and failure tests.
- AuthBloc login/register/session restore/logout tests.
- Router auth redirect tests.
- Project repository and ProjectsBloc pagination/filter tests.
- Task repository and TasksBloc filter/status update tests.
- Task form validation tests.
- Permission-aware widget tests.
- Dashboard chart data mapping tests.
- Notification read/unread state tests.
- Widget tests for loading, empty, error, and success states.

---

## 15. API-to-screen quick reference

| Screen | Main APIs |
|---|---|
| Login | `POST /auth/login` |
| Register | `POST /auth/register` |
| Forgot password | Optional `POST /auth/forgot-password` |
| Profile setup | `PUT /users/profile` |
| Dashboard | `GET /dashboard/summary` |
| Analytics | `GET /dashboard/summary`, `GET /dashboard/trends` |
| Projects | `GET /projects`, `POST /projects` |
| Project form | `POST /projects`, `PUT /projects/:id` |
| Project details | `GET /projects/:id`, `GET /tasks?project=:id` |
| Project members | `GET /users/search`, `POST /projects/:id/members`, `PATCH /projects/:id/members/:userId`, `DELETE /projects/:id/members/:userId` |
| Tasks | `GET /tasks`, `PATCH /tasks/:id/status` |
| Task form | `GET /projects`, `GET /projects/:id`, `POST /tasks`, `PUT /tasks/:id` |
| Task details | `GET /tasks/:id`, `PUT /tasks/:id`, `PATCH /tasks/:id/status`, `PATCH /tasks/:id/assign`, `DELETE /tasks/:id` |
| Kanban | `GET /tasks`, `PATCH /tasks/:id/status` |
| Comments | `GET /tasks/:id/comments`, `POST /tasks/:id/comments`, `PUT /comments/:id`, `DELETE /comments/:id` |
| Notifications | `GET /notifications`, `GET /notifications/unread-count`, `PATCH /notifications/:id/read`, `PATCH /notifications/read-all` |
| Activity | `GET /activity` |
| Profile | `GET /users/profile`, `PUT /users/profile` |
| Settings | `PATCH /users/change-password`, optional `POST /auth/logout` |

---

## 16. Definition of done

A screen is complete when:
- It follows the route and navigation contract.
- It uses typed models and a repository, not direct HTTP calls in widgets.
- Its BLoC handles loading/success/empty/error states.
- It validates user input.
- It handles API errors and permissions.
- It refreshes related screens after successful mutations.
- It does not expose sensitive fields.
- It has at least basic unit/widget tests for its critical behaviour.

A feature is complete when its Flutter implementation matches the API contract and the backend enforces the same business rules.

---

**End of specification.**
