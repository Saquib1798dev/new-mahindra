class CreateCoordinateIfRequiredWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(region_id, region_class)
    region = region_class.safe_constantize&.find_by(id: region_id)
    region&.create_coordinate_if_required
  end
end
