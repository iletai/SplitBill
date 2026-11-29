#!/usr/bin/env ruby
# Create the internal TestFlight group "Internal" (all builds auto-available) and add the owner as a tester.
# Usage: bundle exec ruby scripts/asc/testflight_group.rb <asc_app_id> [--dry-run]
# Run once per ASC record (Dev, Staging, Prod) right after the record exists; no build is needed. Idempotent.
# Needs ./.env: ASC_*. Tester = TESTFLIGHT_INTERNAL_EMAIL if set, else the Account Holder; must be an ASC user.
require "base64"
require "spaceship"

app_id = ARGV.find { |a| !a.start_with?("--") } or abort "usage: #{$PROGRAM_NAME} <asc_app_id> [--dry-run]"
dry = ARGV.include?("--dry-run")
root = File.expand_path("../..", __dir__)
env = File.read(File.join(root, ".env")).scan(/^([A-Z][A-Z0-9_]*)=(.*)$/).to_h.transform_values { |v| v.delete('"') }
Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.create(
  key_id: env.fetch("ASC_KEY_ID"), issuer_id: env.fetch("ASC_ISSUER_ID"),
  key: Base64.decode64(env.fetch("ASC_KEY_CONTENT_BASE64"))
)
GROUP = "Internal"
client = Spaceship::ConnectAPI

# Default tester = the team's Account Holder (always an ASC user); TESTFLIGHT_INTERNAL_EMAIL overrides.
email = env["TESTFLIGHT_INTERNAL_EMAIL"].to_s.strip
if email.empty?
  holder = client.get_users(limit: 200).to_models.find { |u| Array(u.roles).include?("ACCOUNT_HOLDER") }
  abort "set TESTFLIGHT_INTERNAL_EMAIL in .env (could not find the Account Holder)" unless holder
  email = holder.username
end

group = client.get_beta_groups(filter: { app: app_id }, limit: 200).to_models.find { |g| g.name == GROUP && g.is_internal_group }
if group
  puts "group '#{GROUP}': exists"
elsif dry
  puts "group '#{GROUP}': would create"
else
  group = client.create_beta_group(app_id: app_id, group_name: GROUP, is_internal_group: true, has_access_to_all_builds: true).to_models.first
  puts "group '#{GROUP}': created"
end

already = group && Spaceship::ConnectAPI::BetaTester.all(filter: { betaGroups: group.id, email: email }).any?
if already
  puts "tester #{email}: already in group"
elsif dry
  puts "tester #{email}: would add"
else
  # Fails with an entity error if the email is not an ASC user: internal testers must be team members.
  client.post_beta_tester_assignment(beta_group_ids: [group.id], attributes: { email: email })
  puts "tester #{email}: added"
end
