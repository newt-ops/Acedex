import { connectDatabase, disconnectDatabase } from '../config/database';
import { UserModel } from '../modules/users/user.model';
import { AuditService } from '../modules/audit/audit.service';
import { UserRole, UserRoleSchema, normalizeEthiopianPhone } from '@acedex/contracts';

async function main() {
  const args = process.argv.slice(2);

  if (args.length < 2) {
    console.log('Usage: npx tsx src/scripts/promote-user.ts <email-or-phone> <role>');
    console.log('Available roles: student, content_manager, admin, super_admin');
    process.exit(1);
  }

  const [identifier, rawRole] = args;
  const roleParse = UserRoleSchema.safeParse(rawRole);

  if (!roleParse.success) {
    console.error(`Invalid role: '${rawRole}'. Must be one of: ${UserRoleSchema.options.join(', ')}`);
    process.exit(1);
  }

  const targetRole = roleParse.data as UserRole;
  await connectDatabase();

  const isEmail = identifier.includes('@');
  const query = isEmail
    ? { email: identifier.toLowerCase().trim() }
    : { phone: normalizeEthiopianPhone(identifier) };

  const user = await UserModel.findOne(query);
  if (!user) {
    console.error(`User not found for '${identifier}'.`);
    await disconnectDatabase();
    process.exit(1);
  }

  const oldRole = user.role;
  user.role = targetRole;
  await user.save();

  await AuditService.record({
    userId: user._id.toString(),
    userEmail: user.email || user.phone,
    action: 'ROLE_PROMOTED_VIA_CLI',
    resource: 'users',
    resourceId: user._id.toString(),
    details: { oldRole, newRole: targetRole, identifier },
  });

  console.log(`Updated role for ${user.displayName} (${user.phone || user.email}): ${oldRole} -> ${targetRole}`);
  await disconnectDatabase();
  process.exit(0);
}

main().catch((err) => {
  console.error('Fatal script error:', err);
  process.exit(1);
});
