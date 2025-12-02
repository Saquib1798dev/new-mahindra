class AsyncConfirmDraftLrsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, ids, params)
    begin
      params = params.with_indifferent_access
      manifest = Manifest.find(manifest_id)
      Rails.logger.info("Inside---AsyncConfirmDraftLrsWorker---")
      manifest.aysnc_confirm_draft_lrs(ids, params)
    rescue StandardError => e
      Rails.logger.error("Error in AsyncConfirmDraftLrsWorker: #{e.message}")
    end
  end 
end