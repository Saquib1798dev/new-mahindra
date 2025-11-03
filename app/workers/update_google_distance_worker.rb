class UpdateGoogleDistanceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(company_id, origin_lat_long, desti_lat_long, facility_pair_id)
     Rails.logger.info "inside UpdateGoogleDistanceWorker #{facility_pair_id}"
    facility_pair = FacilityPair.find facility_pair_id
    binding.pry
    facility_pair.update_google_distance(company_id, origin_lat_long, desti_lat_long)
  rescue ActiveRecord::RecordNotFound => e    
    Rails.logger.error "UpdateGoogleDistanceWorker: Not found ID=#{facility_pair_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq
  end
end