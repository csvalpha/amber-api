# Kept so that alias deletions scheduled by the removed activity generate_alias
# endpoint still run. Can be removed once no such jobs are left in the queue.
class MailAliasDestroyJob < ApplicationJob
  queue_as :default

  def perform(alias_name, domain)
    @client ||= Improvmx::Client.new

    @client.delete_alias(alias_name, domain)
  end
end
