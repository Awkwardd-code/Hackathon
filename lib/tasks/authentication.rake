namespace :auth do
  desc "Provision the first administrator from a verified active account"
  task bootstrap_admin: :environment do
    result = Authentication::RoleAssignmentService.bootstrap_first_admin(email: ENV.fetch("ADMIN_EMAIL", ""))
    abort "Administrator bootstrap failed: #{result.code}" unless result.success?

    puts "Administrator role granted."
  end
end
