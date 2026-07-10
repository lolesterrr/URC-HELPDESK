# URC Helpdesk — Django REST backend

A Django + Django REST Framework re-implementation of the core Frappe
Helpdesk data model: tickets, teams, priorities/statuses/types, comments
(internal notes + customer replies), attachments, customers, and a small
knowledge base — built to be consumed by the companion Flutter app in
`../mobile`.

## Setup

```bash
cd backend
python3 -m venv venv && source venv/bin/activate   # optional but recommended
pip install -r requirements.txt --break-system-packages   # drop the flag if using a venv
python manage.py migrate
python manage.py seed_demo_data      # creates demo users, teams, tickets
python manage.py runserver 0.0.0.0:8000
```

Demo accounts created by `seed_demo_data`:

| Username    | Password     | Role     |
|-------------|--------------|----------|
| admin       | admin123     | admin (also Django superuser) |
| agent1      | agent123     | agent    |
| customer1   | customer123  | customer |

Django admin is at `/admin/`. API root is `/api/`.

## API overview

Auth (JWT via SimpleJWT):
- `POST /api/auth/login/` — `{username, password}` → `{access, refresh}`
- `POST /api/auth/refresh/` — `{refresh}` → `{access}`
- `POST /api/auth/register/` — creates a `customer` by default
- `GET/PATCH /api/auth/me/` — current user profile

Core resources (all under `/api/`, all require `Authorization: Bearer <token>`):
- `tickets/` — list/create/retrieve/update. Customers only see their own;
  agents/admins see all. Supports `?status=`, `?priority=`, `?team=`,
  `?ticket_type=`, `?assigned_to=`, `?customer=`, `?search=`, `?ordering=`.
  - `POST tickets/{id}/comments/` — add a reply/internal note
  - `POST tickets/{id}/assign/` — `{assigned_to: <user id or null>}`
  - `POST tickets/{id}/feedback/` — `{feedback_rating, feedback_text}`
- `statuses/`, `priorities/`, `ticket-types/`, `teams/`, `customers/` —
  lookups, writable by agents/admins only
- `attachments/` — file uploads linked to a ticket/comment
- `article-categories/`, `articles/` — simple knowledge base
- `dashboard/` — agent/admin-only ticket counters and breakdowns

## Notes on scope

The original Frappe Helpdesk is a full production SaaS app (SLA policy
engine with business-hours calculations, email-based ticket creation,
telephony integrations, canned replies, assignment rules, multi-language
support, etc.) spread across thousands of files. This backend keeps the
same core entities and workflow — tickets, teams, statuses/priorities,
threaded replies vs internal notes, assignment, feedback, a small KB — as a
clean, extensible Django app rather than a byte-for-byte port.
