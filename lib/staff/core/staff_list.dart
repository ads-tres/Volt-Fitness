import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import 'desk_session.dart';
import 'paged_list.dart';

/// Someone on the gym's staff.
final class DeskStaffMember {
  const DeskStaffMember({required this.id, required this.name, required this.role, this.phone, this.branches});

  final int id;
  final String name;

  /// E.164.
  final String? phone;

  /// `owner`, `manager`, `receptionist`, `trainer` or `accountant`.
  final String role;

  /// Null when they work at every branch.
  final List<({int id, String name})>? branches;

  bool worksAt(int branchId) => branches?.any((branch) => branch.id == branchId) ?? true;
}

/// Everyone on the gym's staff (`GET /organizations/{gym}/staff`), every
/// page of them. Only owners and managers may list the staff.
Future<List<DeskStaffMember>> readStaff(ApiClient api, DeskSession session) async {
  final staff = <DeskStaffMember>[];
  for (var page = 1, more = true; more; page++) {
    final read = deskPageFromJson(
      await api.get(deskPath(session, '/staff'), query: {'page': page}),
      (json) => DeskStaffMember(
        id: json.field<int>('id'),
        name: json.field<String>('name'),
        role: json.optional<String>('role') ?? '',
        phone: json.optional<String>('phone'),
        branches: (json.optional<bool>('works_at_all_branches') ?? false)
            ? null
            : [
                for (final branch in json.objects('branches'))
                  (id: branch.field<int>('id'), name: branch.field<String>('name')),
              ],
      ),
    );
    staff.addAll(read.items);
    more = read.hasMore;
  }
  return staff;
}
