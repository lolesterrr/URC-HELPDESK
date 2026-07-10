from django.core.management.base import BaseCommand

from core.models import (
    Article,
    ArticleCategory,
    Customer,
    Team,
    Ticket,
    TicketPriority,
    TicketStatus,
    TicketType,
    User,
)


class Command(BaseCommand):
    help = "Seed the database with demo helpdesk data (users, teams, tickets, KB articles)."

    def handle(self, *args, **options):
        self.stdout.write("Seeding demo data...")

        admin, _ = User.objects.get_or_create(
            username="admin",
            defaults=dict(email="admin@urc.example", role=User.Role.ADMIN, is_staff=True, is_superuser=True),
        )
        admin.set_password("admin123")
        admin.save()

        agent, _ = User.objects.get_or_create(
            username="agent1",
            defaults=dict(email="agent1@urc.example", first_name="Grace", last_name="Nabakka", role=User.Role.AGENT),
        )
        agent.set_password("agent123")
        agent.save()

        customer_user, _ = User.objects.get_or_create(
            username="customer1",
            defaults=dict(email="customer1@example.com", first_name="Yoh", last_name="Mugisha", role=User.Role.CUSTOMER),
        )
        customer_user.set_password("customer123")
        customer_user.save()

        statuses = {}
        for i, (name, category) in enumerate([
            ("Open", TicketStatus.Category.OPEN),
            ("Replied", TicketStatus.Category.OPEN),
            ("On Hold", TicketStatus.Category.PAUSED),
            ("Resolved", TicketStatus.Category.RESOLVED),
            ("Closed", TicketStatus.Category.RESOLVED),
        ]):
            statuses[name], _ = TicketStatus.objects.get_or_create(
                name=name, defaults=dict(category=category, order=i)
            )

        priorities = {}
        for i, (name, color) in enumerate([
            ("Low", "#22C55E"),
            ("Medium", "#EAB308"),
            ("High", "#F97316"),
            ("Urgent", "#EF4444"),
        ]):
            priorities[name], _ = TicketPriority.objects.get_or_create(
                name=name, defaults=dict(rank=i, color=color)
            )

        for name in [
            "Hardware Fault",
            "Network / Connectivity",
            "Software / System Access",
            "Account & Password",
            "Signals & Telecoms Equipment",
            "Service Request",
        ]:
            TicketType.objects.get_or_create(name=name)

        it_team, _ = Team.objects.get_or_create(
            name="IT Support", defaults=dict(description="Frontline IT helpdesk - Headquarters")
        )
        it_team.members.add(agent)

        network_team, _ = Team.objects.get_or_create(
            name="Network & Systems",
            defaults=dict(description="Network infrastructure, servers, and core systems (ERP, payroll)"),
        )
        network_team.members.add(agent)

        signals_team, _ = Team.objects.get_or_create(
            name="Signals & Telecoms",
            defaults=dict(description="Station and line signalling/telecoms equipment support"),
        )

        customer, _ = Customer.objects.get_or_create(
            name="Uganda Railway Corporation", defaults=dict(domain="urc.co.ug")
        )

        hardware = TicketType.objects.get(name="Hardware Fault")
        network = TicketType.objects.get(name="Network / Connectivity")
        access = TicketType.objects.get(name="Account & Password")
        software = TicketType.objects.get(name="Software / System Access")

        demo_tickets = [
            ("VPN keeps disconnecting from HQ office",
             "My VPN connection drops every 10 minutes when working remotely from the regional office.",
             "Open", "High", network, network_team),
            ("Cannot access payroll/ERP system",
             "Getting a 403 error when logging into the payroll portal since this morning.",
             "Replied", "Urgent", software, network_team),
            ("Request replacement monitor - Admin block",
             "My monitor flickers constantly and I'd like a replacement.",
             "On Hold", "Low", hardware, it_team),
            ("Printer offline - 2nd floor Admin block",
             "The shared network printer on the 2nd floor shows offline for the whole department.",
             "Resolved", "Medium", hardware, it_team),
            ("Password reset - staff portal locked out",
             "Account locked after failed login attempts, need a password reset.",
             "Open", "Medium", access, it_team),
        ]
        for subject, description, status_name, priority_name, ticket_type, team in demo_tickets:
            ticket, created = Ticket.objects.get_or_create(
                subject=subject,
                defaults=dict(
                    description=description,
                    status=statuses[status_name],
                    priority=priorities[priority_name],
                    ticket_type=ticket_type,
                    team=team,
                    assigned_to=agent,
                    customer=customer,
                    created_by=customer_user,
                    raised_by_name=customer_user.get_full_name(),
                    raised_by_email=customer_user.email,
                ),
            )
            if created:
                ticket.comments.create(
                    author=customer_user, content=description, is_customer_reply=True
                )

        kb_category, _ = ArticleCategory.objects.get_or_create(name="Getting Started")
        Article.objects.get_or_create(
            title="How to reset your staff portal password",
            defaults=dict(
                content="Go to Settings > Security > Reset Password on the URC staff portal and follow the emailed link. Contact IT Support if you no longer have access to your registered email.",
                category=kb_category,
                author=agent,
            ),
        )
        Article.objects.get_or_create(
            title="Connecting to the URC VPN",
            defaults=dict(
                content="Install the VPN client from the IT Support share, use your staff username and network password, and select the 'HQ-Primary' gateway. Contact Network & Systems if the connection keeps dropping.",
                category=kb_category,
                author=agent,
            ),
        )

        self.stdout.write(self.style.SUCCESS(
            "Done. Login as admin/admin123, agent1/agent123, or customer1/customer123."
        ))
