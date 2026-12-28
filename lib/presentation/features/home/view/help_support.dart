import 'package:flutter/material.dart';
import 'package:oceanic/core/constants/app_info.dart';
import 'package:oceanic/presentation/widgets/app_actions.dart';

const _questions = <(String, String)>[
  (
    'Which hospitals can I use?',
    'Open "Find Healthcare Provider" in the menu. It only lists the hospitals and clinics your plan covers, and you can filter by tier, type and state. Take your member card with you. If you are not sure, call us before you travel.',
  ),
  (
    'How do I see what my plan covers?',
    'Open "My Policy & Benefits" in the menu. Each benefit shows its limit. Some benefits share one limit, so using one reduces what is left for the others.',
  ),
  (
    'How do I speak to a doctor online?',
    'Open "Telemedicine Consult", choose a doctor and pick a time. The doctor approves your request first, and we send you a notification. A consultation lasts up to 15 minutes, by video or audio.',
  ),
  (
    'Can I use telemedicine in an emergency?',
    'No. In an emergency, go to the nearest hospital straight away, or call us on $kSupportPhone at any time.',
  ),
  (
    'How do I claim money back?',
    'Open "Reimbursements" and enter your reimbursement code, bank details and treatment details. You can attach up to 5 receipts or prescriptions. If you do not have a code, call us.',
  ),
  (
    'How do I follow an authorization?',
    'Open "Authorizations" in the menu to see each request and its status. We also send you a notification when the status changes.',
  ),
  (
    'How do I add or remove a dependant?',
    'This cannot be done in the app yet. Email us or call us with your member ID. If your employer pays for your plan, speak to your HR team first.',
  ),
  (
    'My name, photo or phone number is wrong',
    'Email us with your member ID and the correct details, and we will update your record.',
  ),
  (
    'I forgot my password',
    'On the sign-in screen, tap "Forgot password". We will send a code to your registered phone number or email.',
  ),
  (
    'I am not getting notifications',
    'Open Settings in the app. If notifications are blocked on your phone, you will see a message there that takes you to the right place to turn them on.',
  ),
  (
    'How do I delete my account?',
    'Open Settings, then "Delete my account". This closes your app account. It does not cancel your health plan.',
  ),
];

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          const _Heading('Contact us'),
          _Card(
            children: [
              _ContactTile(
                icon: Icons.call_outlined,
                title: 'Call us, 24 hours a day',
                detail: kSupportPhone,
                onTap: () => callNumber(context, kSupportPhone),
              ),
              _ContactTile(
                icon: Icons.verified_user_outlined,
                title: 'Emergency approvals',
                detail: kApprovalsPhone,
                onTap: () => callNumber(context, kApprovalsPhone),
              ),
              _ContactTile(
                icon: Icons.email_outlined,
                title: 'Email us',
                detail: kSupportEmail,
                onTap: () =>
                    emailSupport(context, subject: 'Help with the app'),
              ),
              const _ContactTile(
                icon: Icons.location_on_outlined,
                title: 'Visit us',
                detail: kOfficeAddress,
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _Heading('Common questions'),
          _Card(
            children: [
              for (final (question, answer) in _questions)
                ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(
                    question,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      answer,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: scheme.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.title,
    required this.detail,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: scheme.primary),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(detail),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
    );
  }
}
