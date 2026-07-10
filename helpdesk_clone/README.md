# URC Helpdesk (Flutter + Django)

A Flutter + Django recreation of the core of **Frappe Helpdesk** (the
uploaded `helpdesk-develop.zip`), rebuilt as a clean two-tier app:

- **`backend/`** — Django + Django REST Framework API (JWT auth, SQLite by
  default, easy to point at Postgres/MySQL later)
- **`mobile/`** — Flutter app (Provider for state, Dio for networking)

## Why not a byte-for-byte clone

The original is Frappe Helpdesk: a large production SaaS product (Frappe
Python backend + Vue frontend) spanning ~1,000+ files, including a full SLA
engine with business-hour calculations, email-based ticket ingestion,
Twilio/Exotel telephony, canned replies, assignment rules, multi-language
i18n, and more. Reproducing every one of those features exactly wasn't
realistic here, so this rebuild keeps the **same core model and workflow**:

- Tickets with subject/description, status, priority, type, team
- Agents, customers, teams
- Threaded conversation per ticket: customer replies vs internal agent notes
- Assignment, resolution tracking, customer feedback/rating
- A small knowledge base (categories + articles)
- Role-based access: customers see only their own tickets; agents/admins
  see everything and can manage lookups
- An agent dashboard with ticket counts by status/priority

This gives you a fully working, extensible foundation in the stack you
asked for, rather than a huge partially-working port of the entire Frappe
app.

## Quick start

```bash
# Backend
cd backend
pip install -r requirements.txt --break-system-packages
python manage.py migrate
python manage.py seed_demo_data
python manage.py runserver 0.0.0.0:8000

# Mobile (in a new terminal)
cd mobile
flutter create .        # generates android/ios/web platform folders
flutter pub get
# edit lib/services/api_client.dart if needed (see mobile/README.md)
flutter run
```

Demo logins: `admin/admin123`, `agent1/agent123`, `customer1/customer123`.

See `backend/README.md` and `mobile/README.md` for details.
