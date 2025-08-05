class PostDataFromProvisionHeaderWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(provision_header_id)
    provision_header = ProvisionHeader.find_by(id: provision_header_id)
    return unless provision_header

    provision_header.post_data
  end
end
