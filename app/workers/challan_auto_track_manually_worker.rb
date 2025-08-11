class ChallanAutoTrackManuallyWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    challan&.auto_track_manually
  end
end
