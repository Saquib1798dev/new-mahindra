# app/workers/migrate_permissions_worker.rb
class MigratePermissionsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(contract_id)
    contract = Contract.find_by(id: contract_id)
    return unless contract

    contract.migrate_permissions
  end
end
