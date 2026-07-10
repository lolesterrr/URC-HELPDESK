import uuid

from django.contrib.auth.models import AbstractUser
from django.db import models
from django.utils import timezone


class User(AbstractUser):
    """Custom user. Role decides whether someone is Helpdesk staff or an
    end-user (customer contact) raising tickets, mirroring HD Agent vs
    Contact/HD Customer Member in the original Frappe Helpdesk."""

    class Role(models.TextChoices):
        ADMIN = "admin", "Administrator"
        AGENT = "agent", "Agent"
        CUSTOMER = "customer", "Customer"

    role = models.CharField(max_length=20, choices=Role.choices, default=Role.CUSTOMER)
    phone = models.CharField(max_length=32, blank=True)
    avatar = models.ImageField(upload_to="avatars/", blank=True, null=True)
    is_active_agent = models.BooleanField(
        default=True, help_text="Agent availability toggle (like HD Agent Status)."
    )

    @property
    def is_agent(self):
        return self.role in (self.Role.AGENT, self.Role.ADMIN)

    def __str__(self):
        return self.get_full_name() or self.username


class Customer(models.Model):
    """HD Customer equivalent - the organisation a contact belongs to."""

    name = models.CharField(max_length=140, unique=True)
    domain = models.CharField(max_length=140, blank=True)
    image = models.ImageField(upload_to="customers/", blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return self.name


class Team(models.Model):
    """HD Team equivalent - a group of agents tickets can be assigned to."""

    name = models.CharField(max_length=140, unique=True)
    description = models.CharField(max_length=255, blank=True)
    members = models.ManyToManyField(
        User, related_name="teams", limit_choices_to={"role__in": ["agent", "admin"]}, blank=True
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return self.name


class TicketPriority(models.Model):
    """HD Ticket Priority equivalent."""

    name = models.CharField(max_length=50, unique=True)
    rank = models.PositiveSmallIntegerField(default=0, help_text="Lower = more urgent for sorting.")
    color = models.CharField(max_length=20, default="#6B7280")

    class Meta:
        ordering = ["rank"]
        verbose_name_plural = "Ticket priorities"

    def __str__(self):
        return self.name


class TicketStatus(models.Model):
    """HD Ticket Status equivalent."""

    class Category(models.TextChoices):
        OPEN = "open", "Open"
        PAUSED = "paused", "Paused"
        RESOLVED = "resolved", "Resolved"

    name = models.CharField(max_length=50, unique=True)
    category = models.CharField(max_length=20, choices=Category.choices, default=Category.OPEN)
    color = models.CharField(max_length=20, default="#6B7280")
    order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["order"]
        verbose_name_plural = "Ticket statuses"

    def __str__(self):
        return self.name


class TicketType(models.Model):
    """HD Ticket Type equivalent (Bug, Question, Incident, ...)."""

    name = models.CharField(max_length=50, unique=True)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return self.name


def ticket_attachment_path(instance, filename):
    return f"tickets/{instance.ticket_id}/{uuid.uuid4().hex}_{filename}"


class Ticket(models.Model):
    """HD Ticket equivalent - trimmed to the fields that matter for a
    working helpdesk: subject/description, classification, assignment,
    SLA due dates and resolution/feedback tracking."""

    subject = models.CharField(max_length=255)
    description = models.TextField(blank=True)

    raised_by_name = models.CharField(max_length=140, blank=True)
    raised_by_email = models.EmailField(blank=True)
    customer = models.ForeignKey(
        Customer, on_delete=models.SET_NULL, null=True, blank=True, related_name="tickets"
    )

    status = models.ForeignKey(TicketStatus, on_delete=models.PROTECT, related_name="tickets")
    priority = models.ForeignKey(TicketPriority, on_delete=models.PROTECT, related_name="tickets")
    ticket_type = models.ForeignKey(
        TicketType, on_delete=models.SET_NULL, null=True, blank=True, related_name="tickets"
    )
    team = models.ForeignKey(
        Team, on_delete=models.SET_NULL, null=True, blank=True, related_name="tickets"
    )

    created_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, related_name="tickets_created"
    )
    assigned_to = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True, related_name="tickets_assigned"
    )

    # SLA-style tracking (simplified vs the full HD Service Level Agreement engine)
    response_by = models.DateTimeField(null=True, blank=True)
    resolution_by = models.DateTimeField(null=True, blank=True)
    first_responded_on = models.DateTimeField(null=True, blank=True)
    resolved_on = models.DateTimeField(null=True, blank=True)

    feedback_rating = models.PositiveSmallIntegerField(null=True, blank=True)
    feedback_text = models.TextField(blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"#{self.pk} {self.subject}"

    def mark_first_response(self):
        if not self.first_responded_on:
            self.first_responded_on = timezone.now()
            self.save(update_fields=["first_responded_on"])

    def close(self):
        self.resolved_on = timezone.now()
        self.save(update_fields=["resolved_on"])


class TicketComment(models.Model):
    """HD Ticket Comment / Communication equivalent. `is_customer_reply`
    distinguishes a public reply (visible to the customer, like an email
    communication) from an internal agent-only note."""

    ticket = models.ForeignKey(Ticket, on_delete=models.CASCADE, related_name="comments")
    author = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, related_name="comments")
    content = models.TextField()
    is_customer_reply = models.BooleanField(
        default=False, help_text="False = internal note, True = reply visible to the customer."
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["created_at"]

    def __str__(self):
        return f"Comment on ticket #{self.ticket_id} by {self.author}"


class TicketAttachment(models.Model):
    ticket = models.ForeignKey(Ticket, on_delete=models.CASCADE, related_name="attachments")
    comment = models.ForeignKey(
        TicketComment, on_delete=models.CASCADE, null=True, blank=True, related_name="attachments"
    )
    file = models.FileField(upload_to=ticket_attachment_path)
    uploaded_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.file.name


class TicketActivity(models.Model):
    """HD Ticket Activity equivalent - lightweight audit trail."""

    ticket = models.ForeignKey(Ticket, on_delete=models.CASCADE, related_name="activities")
    actor = models.ForeignKey(User, on_delete=models.SET_NULL, null=True)
    action = models.CharField(max_length=255)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name_plural = "Ticket activities"

    def __str__(self):
        return self.action


class ArticleCategory(models.Model):
    """HD Article Category equivalent."""

    name = models.CharField(max_length=140, unique=True)

    class Meta:
        ordering = ["name"]
        verbose_name_plural = "Article categories"

    def __str__(self):
        return self.name


class Article(models.Model):
    """HD Article equivalent - a knowledge base article."""

    title = models.CharField(max_length=255)
    content = models.TextField()
    category = models.ForeignKey(
        ArticleCategory, on_delete=models.SET_NULL, null=True, blank=True, related_name="articles"
    )
    author = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, related_name="articles")
    is_published = models.BooleanField(default=True)
    views = models.PositiveIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-updated_at"]

    def __str__(self):
        return self.title
