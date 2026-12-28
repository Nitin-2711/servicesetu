import 'package:flutter/material.dart';

import '../../shared/domain/models.dart';

class Destination {
  const Destination(this.path, this.label, this.icon);
  final String path, label;
  final IconData icon;
}

List<Destination> destinations(DemoRole role) => switch (role) {
  DemoRole.owner => const [
    Destination('/overview', 'Overview', Icons.grid_view_rounded),
    Destination('/bookings', 'Bookings', Icons.calendar_month_outlined),
    Destination('/customers', 'Customers', Icons.people_outline),
    Destination('/team', 'Team', Icons.badge_outlined),
    Destination('/services', 'Services', Icons.home_repair_service_outlined),
    Destination('/reports', 'Reports', Icons.bar_chart_outlined),
    Destination('/settings', 'Settings', Icons.settings_outlined),
  ],
  DemoRole.technician => const [
    Destination('/jobs', 'My jobs', Icons.handyman_outlined),
    Destination('/settings', 'Settings', Icons.settings_outlined),
  ],
  DemoRole.customer => const [
    Destination('/my-bookings', 'My bookings', Icons.calendar_month_outlined),
    Destination('/services', 'Services', Icons.home_repair_service_outlined),
    Destination('/settings', 'Settings', Icons.settings_outlined),
  ],
  DemoRole.admin => const [
    Destination('/platform', 'Businesses', Icons.domain_outlined),
    Destination('/settings', 'Settings', Icons.settings_outlined),
  ],
};
