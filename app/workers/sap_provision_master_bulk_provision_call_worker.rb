class SapProvisionMasterBulkProvisionCallWorker
  include Sidekiq::Worker

  sidekiq_options queue: :addnl

  def perform(sap_id)
    SapProvisionMaster.find_by(sap_id: sap_id)&.bulk_provision_call
  end
end
