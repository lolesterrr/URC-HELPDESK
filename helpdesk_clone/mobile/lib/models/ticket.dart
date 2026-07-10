class TicketComment {
  final int id;
  final int? author;
  final String authorName;
  final String content;
  final bool isCustomerReply;
  final DateTime createdAt;

  TicketComment({
    required this.id,
    required this.author,
    required this.authorName,
    required this.content,
    required this.isCustomerReply,
    required this.createdAt,
  });

  factory TicketComment.fromJson(Map<String, dynamic> json) => TicketComment(
        id: json['id'],
        author: json['author'],
        authorName: json['author_name'] ?? 'Unknown',
        content: json['content'] ?? '',
        isCustomerReply: json['is_customer_reply'] ?? false,
        createdAt: DateTime.parse(json['created_at']),
      );
}

class TicketActivity {
  final int id;
  final String actorName;
  final String action;
  final DateTime createdAt;

  TicketActivity({
    required this.id,
    required this.actorName,
    required this.action,
    required this.createdAt,
  });

  factory TicketActivity.fromJson(Map<String, dynamic> json) => TicketActivity(
        id: json['id'],
        actorName: json['actor_name'] ?? 'System',
        action: json['action'] ?? '',
        createdAt: DateTime.parse(json['created_at']),
      );
}

/// Lightweight ticket used in list views.
class TicketSummary {
  final int id;
  final String subject;
  final int status;
  final String statusName;
  final String statusColor;
  final int priority;
  final String priorityName;
  final String priorityColor;
  final String? teamName;
  final String? assignedToName;
  final String raisedByName;
  final String raisedByEmail;
  final int commentCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedOn;

  TicketSummary({
    required this.id,
    required this.subject,
    required this.status,
    required this.statusName,
    required this.statusColor,
    required this.priority,
    required this.priorityName,
    required this.priorityColor,
    required this.teamName,
    required this.assignedToName,
    required this.raisedByName,
    required this.raisedByEmail,
    required this.commentCount,
    required this.createdAt,
    required this.updatedAt,
    required this.resolvedOn,
  });

  factory TicketSummary.fromJson(Map<String, dynamic> json) => TicketSummary(
        id: json['id'],
        subject: json['subject'] ?? '(no subject)',
        status: json['status'],
        statusName: json['status_name'] ?? '',
        statusColor: json['status_color'] ?? '#6B7280',
        priority: json['priority'],
        priorityName: json['priority_name'] ?? '',
        priorityColor: json['priority_color'] ?? '#6B7280',
        teamName: json['team_name'],
        assignedToName: json['assigned_to_name'],
        raisedByName: json['raised_by_name'] ?? '',
        raisedByEmail: json['raised_by_email'] ?? '',
        commentCount: json['comment_count'] ?? 0,
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
        resolvedOn: json['resolved_on'] != null ? DateTime.parse(json['resolved_on']) : null,
      );
}

/// Full ticket detail, including thread + activity.
class TicketDetail {
  final int id;
  final String subject;
  final String description;
  final String raisedByName;
  final String raisedByEmail;
  final int? customer;
  final int status;
  final int priority;
  final int? ticketType;
  final int? team;
  final int? createdBy;
  final String createdByName;
  final int? assignedTo;
  final String assignedToName;
  final int? feedbackRating;
  final String feedbackText;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TicketComment> comments;
  final List<TicketActivity> activities;

  TicketDetail({
    required this.id,
    required this.subject,
    required this.description,
    required this.raisedByName,
    required this.raisedByEmail,
    required this.customer,
    required this.status,
    required this.priority,
    required this.ticketType,
    required this.team,
    required this.createdBy,
    required this.createdByName,
    required this.assignedTo,
    required this.assignedToName,
    required this.feedbackRating,
    required this.feedbackText,
    required this.createdAt,
    required this.updatedAt,
    required this.comments,
    required this.activities,
  });

  factory TicketDetail.fromJson(Map<String, dynamic> json) => TicketDetail(
        id: json['id'],
        subject: json['subject'] ?? '',
        description: json['description'] ?? '',
        raisedByName: json['raised_by_name'] ?? '',
        raisedByEmail: json['raised_by_email'] ?? '',
        customer: json['customer'],
        status: json['status'],
        priority: json['priority'],
        ticketType: json['ticket_type'],
        team: json['team'],
        createdBy: json['created_by'],
        createdByName: json['created_by_name'] ?? '',
        assignedTo: json['assigned_to'],
        assignedToName: json['assigned_to_name'] ?? 'Unassigned',
        feedbackRating: json['feedback_rating'],
        feedbackText: json['feedback_text'] ?? '',
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
        comments: (json['comments'] as List? ?? [])
            .map((c) => TicketComment.fromJson(c))
            .toList(),
        activities: (json['activities'] as List? ?? [])
            .map((a) => TicketActivity.fromJson(a))
            .toList(),
      );
}
